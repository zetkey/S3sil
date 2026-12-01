import Foundation

/// FTP/FTPS backend shelling out to `/usr/bin/curl`.
public struct FTPBackend: StorageBackend, Sendable {
    public let container: String = ""
    public let capabilities: StorageCapabilities = .none

    private let profile: ConnectionProfile
    private let credentials: S3Credentials
    private let origin: String   // ftp[s]://host:port
    private let basePath: String // "" or "/dir/" (unencoded)
    private let curlPath = "/usr/bin/curl"

    public init(profile: ConnectionProfile, credentials: S3Credentials) {
        self.profile = profile
        self.credentials = credentials

        let scheme = profile.useTLS ? "ftps" : "ftp"
        let port = profile.port ?? (profile.useTLS ? 990 : 21)
        var path = profile.basePath
        if !path.isEmpty && !path.hasPrefix("/") { path = "/" + path }
        if !path.isEmpty && !path.hasSuffix("/") { path += "/" }

        origin = "\(scheme)://\(profile.host):\(port)"
        basePath = path
    }

    // MARK: - URL and command paths

    /// Percent-encodes everything that is not URL-path safe. Curl decodes the
    /// path before sending it over FTP, so a literal `%` must become `%25` and a
    /// space `%20`; leaving them raw makes curl target a different file.
    static func encodePathComponent(_ component: String) -> String {
        component.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? component
    }

    private static func encodePath(_ path: String) -> String {
        path.split(separator: "/", omittingEmptySubsequences: false)
            .map { encodePathComponent(String($0)) }
            .joined(separator: "/")
    }

    private func urlPath(_ suffix: String) -> String {
        let base = basePath.hasSuffix("/") ? String(basePath.dropLast()) : basePath
        let cleanSuffix = suffix.hasPrefix("/") ? suffix : "/" + suffix
        return origin + Self.encodePath(base) + Self.encodePath(cleanSuffix)
    }

    private func absolutePath(_ suffix: String) -> String {
        if basePath.isEmpty { return suffix.trimmingCharacters(in: CharacterSet(charactersIn: "/")) }
        return "\(basePath)/\(suffix)".replacingOccurrences(of: "//", with: "/")
    }

    /// A path for an FTP command (`DELE`, `MKD`, `RMD`, `MLSD`). A line break in
    /// a name would start a second command on the control connection.
    private func commandPath(_ suffix: String) throws -> String {
        let path = absolutePath(suffix)
        guard !path.contains("\r"), !path.contains("\n") else {
            throw S3Error.validation("This name contains a line break and cannot be used over FTP.")
        }
        return path
    }

    // MARK: - List

    public func list(prefix: String, maxKeys: Int, continuationToken: String?) async throws -> ObjectListing {
        let dirPath = prefix.hasSuffix("/") ? prefix : prefix + "/"
        let absDir = try commandPath(dirPath)
        let transferURL = urlPath(dirPath)

        // Try MLSD first, then fall back to plain LIST.
        var listing: String
        do {
            var mlsdArgs = buildBaseArgs()
            mlsdArgs.append(contentsOf: ["--list-only", "-Q", "MLSD \(absDir)", transferURL])
            listing = try await runCurl(mlsdArgs)
            if listing.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw S3Error(message: "empty listing")
            }
        } catch {
            var listArgs = buildBaseArgs()
            listArgs.append(transferURL)
            listing = try await runCurl(listArgs)
        }

        let entries = RemoteListingParser.parse(listing: listing)
        let objects = entries.map { entry -> S3Object in
            let key = prefix.isEmpty ? entry.name : joinKeyPath(prefix, entry.name)
            let displayKey = entry.isDirectory && !key.hasSuffix("/") ? key + "/" : key
            let displayName = entry.isDirectory && !entry.name.hasSuffix("/") ? entry.name + "/" : entry.name
            return S3Object(
                key: displayKey,
                name: displayName,
                size: entry.size,
                lastModified: entry.lastModified,
                etag: "",
                kind: entry.isDirectory ? .folder : .file
            )
        }

        // One LIST/MLSD returns the whole directory; there is no second page.
        return ObjectListing(objects: objects, nextToken: nil, isTruncated: false)
    }

    private func joinKeyPath(_ prefix: String, _ name: String) -> String {
        if prefix.hasSuffix("/") { return prefix + name }
        return prefix + "/" + name
    }

    // MARK: - Create folder

    public func createFolder(_ key: String) async throws {
        var cleanKey = key
        if cleanKey.hasSuffix("/") { cleanKey = String(cleanKey.dropLast()) }
        let absPath = try commandPath(cleanKey)

        var args = buildBaseArgs()
        args.append(contentsOf: ["-Q", "MKD \(absPath)", urlPath("")])
        _ = try await runCurl(args)
    }

    // MARK: - Delete

    public func delete(_ keys: [String], status: @escaping @Sendable (String) -> Void) async throws {
        guard !keys.isEmpty else { return }

        let fileKeys = keys.filter { !$0.hasSuffix("/") }
        let folderKeys = keys.filter { $0.hasSuffix("/") }

        if !fileKeys.isEmpty {
            status("Deleting \(fileKeys.count) file\(fileKeys.count == 1 ? "" : "s")…")
            try await deleteFilesOnOneConnection(fileKeys)
        }

        for folder in folderKeys {
            status("Deleting \(folder)…")
            try await deleteFolderContents(folder: folder, status: status)
        }
    }

    private func deleteFolderContents(folder: String, status: @escaping @Sendable (String) -> Void) async throws {
        let folderPath = folder.hasSuffix("/") ? folder : folder + "/"

        let listing = try await list(prefix: folderPath, maxKeys: 0)
        let objects = listing.objects

        let subfolders = objects.filter { $0.isFolder }
        let files = objects.filter { !$0.isFolder }

        for sub in subfolders {
            try await deleteFolderContents(folder: sub.key, status: status)
        }

        try await deleteFilesOnOneConnection(files.map(\.key))

        let cleanFolder = folder.hasSuffix("/") ? String(folder.dropLast()) : folder
        let absPath = try commandPath(cleanFolder)
        var args = buildBaseArgs()
        args.append(contentsOf: ["-Q", "RMD \(absPath)", urlPath("")])
        // A refused RMD leaves an empty folder behind; report it instead of
        // claiming the delete succeeded.
        _ = try await runCurl(args)
    }

    /// Sends many DELE commands over one login. Curl cannot report which single
    /// command failed, so leftovers surface through the final RMD (folder case)
    /// or the reload after delete (selection case).
    private func deleteFilesOnOneConnection(_ keys: [String]) async throws {
        let batchSize = 50
        var index = 0
        while index < keys.count {
            let batch = Array(keys[index..<min(index + batchSize, keys.count)])
            var args = buildBaseArgs()
            for key in batch {
                args.append(contentsOf: ["-Q", "DELE \(try commandPath(key))"])
            }
            args.append(urlPath(""))
            do {
                _ = try await runCurl(args)
            } catch {
                throw S3Error(message: "Failed to delete \(batch[0]): \(error.localizedDescription)")
            }
            index += batchSize
        }
    }

    // MARK: - Download

    public func download(key: String, to destination: URL,
                         progress: @escaping @Sendable (Int64, Int64) -> Void) async throws {
        let filePath = urlPath(key)

        var args = buildBaseArgs(maxTime: nil)
        args.append(contentsOf: ["-o", destination.path, filePath])

        let task = Process()
        task.executableURL = URL(fileURLWithPath: curlPath)
        task.arguments = args

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        let stdinPipe = Pipe()
        task.standardOutput = stdoutPipe
        task.standardError = stderrPipe
        task.standardInput = stdinPipe

        let pollingTask = Task.detached {
            var lastSize: Int64 = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                if let attrs = try? FileManager.default.attributesOfItem(atPath: destination.path),
                   let size = attrs[.size] as? Int64,
                   size > lastSize {
                    // total 0 makes the queue fall back to the size from the listing.
                    await MainActor.run { progress(size, 0) }
                    lastSize = size
                }
            }
        }

        do {
            try await withTaskCancellationHandler {
                try task.run()
                writeConfig(to: stdinPipe)
                task.waitUntilExit()
                pollingTask.cancel()

                if Task.isCancelled { throw CancellationError() }

                if task.terminationStatus != 0 {
                    let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
                    let errMsg = String(data: errData, encoding: .utf8) ?? "curl exited with status \(task.terminationStatus)"
                    throw S3Error(message: errMsg.trimmingCharacters(in: .whitespacesAndNewlines))
                }

                let finalSize: Int64 = {
                    if let attrs = try? FileManager.default.attributesOfItem(atPath: destination.path),
                       let s = attrs[.size] as? Int64 { return s }
                    return 0
                }()
                progress(finalSize, finalSize)
            } onCancel: {
                task.terminate()
                pollingTask.cancel()
            }
        } catch {
            pollingTask.cancel()
            throw error
        }
    }

    // MARK: - Upload

    public func upload(fileURL: URL, key: String,
                       progress: @escaping @Sendable (Int64, Int64) -> Void) async throws {
        let filePath = urlPath(key)

        let fileSize: Int64 = {
            if let attrs = try? FileManager.default.attributesOfItem(atPath: fileURL.path),
               let s = attrs[.size] as? Int64 { return s }
            return 0
        }()

        var args = buildBaseArgs(maxTime: nil)
        args.append(contentsOf: ["-T", fileURL.path, filePath])

        do {
            _ = try await runCurl(args)
            progress(fileSize, fileSize)
        } catch {
            throw S3Error(message: "Upload failed: \(error.localizedDescription)")
        }
    }

    // MARK: - Private: curl execution

    private func buildBaseArgs(maxTime: Int? = 300) -> [String] {
        var args = ["--connect-timeout", "30", "-sS"]
        if let maxTime { args.append(contentsOf: ["--max-time", "\(maxTime)"]) }
        if userConfig() != nil { args.append(contentsOf: ["-K", "-"]) }
        if profile.useTLS, profile.endpoint.contains("insecure") {
            args.append("--insecure")
        }
        return args
    }

    /// Credentials travel through curl's stdin config (`-K -`), never argv:
    /// every local process can read another process's arguments with `ps`.
    private func userConfig() -> String? {
        guard !credentials.accessKeyID.isEmpty else { return nil }
        let user = credentials.accessKeyID
        let password = credentials.secretAccessKey
        guard !user.contains(where: { $0.isNewline }),
              !password.contains(where: { $0.isNewline }) else { return nil }
        func escape(_ value: String) -> String {
            value
                .replacingOccurrences(of: "\\", with: "\\\\")
                .replacingOccurrences(of: "\"", with: "\\\"")
        }
        return "user = \"\(escape(user)):\(escape(password))\"\n"
    }

    private func writeConfig(to pipe: Pipe) {
        let handle = pipe.fileHandleForWriting
        if let config = userConfig() {
            handle.write(Data(config.utf8))
        }
        handle.closeFile()
    }

    private func runCurl(_ args: [String]) async throws -> String {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: curlPath)
        task.arguments = args

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        let stdinPipe = Pipe()
        task.standardOutput = stdoutPipe
        task.standardError = stderrPipe
        task.standardInput = stdinPipe

        return try await withTaskCancellationHandler {
            try task.run()
            writeConfig(to: stdinPipe)
            // Read while curl runs: waiting for exit first deadlocks when a
            // listing fills the 64 KiB pipe buffer.
            let outData = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
            let errData = stderrPipe.fileHandleForReading.readDataToEndOfFile()
            task.waitUntilExit()

            if Task.isCancelled { throw CancellationError() }

            let stdout = String(data: outData, encoding: .utf8) ?? ""
            let stderr = String(data: errData, encoding: .utf8) ?? ""

            if task.terminationStatus != 0 {
                let msg = stderr.trimmingCharacters(in: .whitespacesAndNewlines)
                if msg.isEmpty {
                    throw S3Error(message: "curl exited with status \(task.terminationStatus)")
                }
                throw S3Error(message: msg)
            }

            return stdout
        } onCancel: {
            task.terminate()
        }
    }
}
