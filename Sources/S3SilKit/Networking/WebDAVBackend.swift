import Foundation
import UniformTypeIdentifiers

/// WebDAV backend implementing StorageBackend. Uses Basic auth, PROPFIND for listing,
/// MKCOL/PUT/GET/DELETE for operations. No buckets; container is always "".
public struct WebDAVBackend: StorageBackend, Sendable {
    public let container: String = ""
    public let capabilities: StorageCapabilities = .none

    private let profile: ConnectionProfile
    private let credentials: S3Credentials
    private let session: URLSession
    private let transferSession: TransferURLSession
    private let baseURL: URL

    public init(profile: ConnectionProfile, credentials: S3Credentials) throws {
        self.profile = profile
        self.credentials = credentials

        guard !profile.endpoint.isEmpty,
              let url = URL(string: profile.endpoint.hasSuffix("/")
                            ? String(profile.endpoint.dropLast())
                            : profile.endpoint) else {
            throw S3Error.validation("WebDAV endpoint URL is missing or invalid.")
        }
        self.baseURL = url

        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 600
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.urlCache = nil
        config.httpShouldSetCookies = false
        config.waitsForConnectivity = false
        self.session = URLSession(configuration: config)
        self.transferSession = TransferURLSession()
    }

    // MARK: - StorageBackend

    public func list(prefix: String, maxKeys: Int, continuationToken: String?) async throws -> ObjectListing {
        let url = urlForKey(prefix)
        var request = buildRequest(method: "PROPFIND", url: url)
        request.setValue("1", forHTTPHeaderField: "Depth")
        request.httpBody = propfindBody

        let (data, _) = try await execute(request)
        let entries = applyAmbiguousFolderHeuristic(try parsePropfind(data, relativeTo: url))
        // Depth 1 returns the whole directory; there is no second page to fetch.
        return ObjectListing(objects: entries, nextToken: nil, isTruncated: false)
    }

    public func createFolder(_ key: String) async throws {
        let folderKey = key.hasSuffix("/") ? key : key + "/"
        let url = urlForKey(folderKey)

        // MKCOL is the standard WebDAV way to create a collection.
        let (data, response, status) = try await executeRaw(buildRequest(method: "MKCOL", url: url))
        if (200..<300).contains(status) { return }

        // Koofr rejects MKCOL with 405; fall back to an empty PUT on the
        // trailing-slash path. Any other non-2xx status is a real error.
        guard status == 405 else {
            throw S3Error.from(data: data, statusCode: status, headers: headerDict(response))
        }

        var put = buildRequest(method: "PUT", url: url)
        put.httpBody = Data()
        let (putData, putResponse, putStatus) = try await executeRaw(put)
        guard (200..<300).contains(putStatus) else {
            throw S3Error.from(data: putData, statusCode: putStatus, headers: headerDict(putResponse))
        }
    }

    public func delete(_ keys: [String],
                       status: @escaping @Sendable (String) -> Void) async throws {
        guard !keys.isEmpty else { return }

        let fileKeys = keys.filter { !$0.hasSuffix("/") }
        let folderKeys = keys.filter { $0.hasSuffix("/") }

        if !fileKeys.isEmpty {
            status("Deleting \(fileKeys.count) item\(fileKeys.count == 1 ? "" : "s")…")
            for key in fileKeys {
                let url = urlForKey(key)
                let request = buildRequest(method: "DELETE", url: url)
                _ = try await executeWithStatus(request)
            }
        }

        for folder in folderKeys {
            status("Listing \(folder)…")
            let nested = try await allKeys(under: folder)
            let total = nested.count + 1
            status("Deleting \(total) item\(total == 1 ? "" : "s") in \(folder)…")
            // Delete files first (not folders), deepest first
            for key in nested.sorted().reversed() {
                let url = urlForKey(key)
                let request = buildRequest(method: "DELETE", url: url)
                _ = try await executeWithStatus(request)
            }
            // Delete the folder itself
            let url = urlForKey(folder)
            let request = buildRequest(method: "DELETE", url: url)
            _ = try await executeWithStatus(request)
        }
    }

    public func download(key: String, to destination: URL,
                         progress: @escaping @Sendable (Int64, Int64) -> Void) async throws {
        let url = urlForKey(key)
        let request = buildRequest(method: "GET", url: url)
        let result: HTTPResult
        do {
            result = try await transferSession.download(request, to: destination, progress: progress)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw S3Error.network(error, host: profile.endpoint)
        }
        guard (200..<300).contains(result.statusCode) else {
            throw S3Error.from(data: result.body, statusCode: result.statusCode, headers: result.headers)
        }
    }

    public func upload(fileURL: URL, key: String,
                       progress: @escaping @Sendable (Int64, Int64) -> Void) async throws {
        let url = urlForKey(key)
        var request = buildRequest(method: "PUT", url: url)
        let mime = UTType(filenameExtension: fileURL.pathExtension)?.preferredMIMEType
            ?? "application/octet-stream"
        request.setValue(mime, forHTTPHeaderField: "Content-Type")

        let result: HTTPResult
        do {
            result = try await transferSession.upload(request, from: fileURL, progress: progress)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw S3Error.network(error, host: profile.endpoint)
        }
        guard (200..<300).contains(result.statusCode) else {
            throw S3Error.from(data: result.body, statusCode: result.statusCode, headers: result.headers)
        }
    }

    // MARK: - Private helpers

    private var propfindBody: Data {
        let xml = """
        <d:propfind xmlns:d="DAV:">\
        <d:prop>\
        <d:displayname/>\
        <d:getcontentlength/>\
        <d:getlastmodified/>\
        <d:getetag/>\
        <d:resourcetype/>\
        <d:getcontenttype/>\
        </d:prop>\
        </d:propfind>
        """
        return Data(xml.utf8)
    }

    func urlForKey(_ key: String) -> URL {
        guard !key.isEmpty else { return baseURL }
        // NOTE: Appending the encoded key to the base path (rather than resolving it
        // relative to baseURL) is required — `URL(string:relativeTo:)` drops the
        // base's own path components (e.g. /dav/Koofr) when the key is present.
        let encoded = key
            .split(separator: "/", omittingEmptySubsequences: true)
            .map { $0.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? String($0) }
            .joined(separator: "/")
        let baseString = baseURL.absoluteString.hasSuffix("/")
            ? baseURL.absoluteString
            : baseURL.absoluteString + "/"
        let trailing = key.hasSuffix("/") ? "/" : ""
        return URL(string: baseString + encoded + trailing) ?? baseURL
    }

    private func buildRequest(method: String, url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 60
        let auth = "\(credentials.accessKeyID):\(credentials.secretAccessKey)"
        let encoded = Data(auth.utf8).base64EncodedString()
        request.setValue("Basic \(encoded)", forHTTPHeaderField: "Authorization")
        return request
    }

    // MARK: - Execution

    private func execute(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response, _) = try await executeWithStatus(request)
        return (data, response)
    }

    /// Send a request and return the raw status code without throwing on non-2xx.
    /// Only network / cancellation / non-HTTP failures throw. Callers that must
    /// inspect the status (createFolder's 405 fallback) use this directly.
    private func executeRaw(_ request: URLRequest) async throws -> (Data, HTTPURLResponse, Int) {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw S3Error(message: "The server returned an invalid response.")
            }
            return (data, http, http.statusCode)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as S3Error {
            throw error
        } catch {
            if Task.isCancelled || (error as? URLError)?.code == .cancelled {
                throw CancellationError()
            }
            throw S3Error.network(error, host: profile.endpoint)
        }
    }

    @discardableResult
    private func executeWithStatus(_ request: URLRequest) async throws -> (Data, HTTPURLResponse, Int) {
        let result = try await executeRaw(request)
        guard (200..<300).contains(result.2) else {
            throw S3Error.from(data: result.0, statusCode: result.2, headers: headerDict(result.1))
        }
        return result
    }

    private func headerDict(_ response: HTTPURLResponse) -> [String: String] {
        var result: [String: String] = [:]
        for (key, value) in response.allHeaderFields {
            if let k = key as? String, let v = value as? String {
                result[k.lowercased()] = v
            }
        }
        return result
    }

    // MARK: - Recursive listing for delete

    private func allKeys(under folderPrefix: String) async throws -> [String] {
        var keys: [String] = []
        var stack: [String] = [folderPrefix]
        while let prefix = stack.popLast() {
            let url = urlForKey(prefix)
            var request = buildRequest(method: "PROPFIND", url: url)
            request.setValue("1", forHTTPHeaderField: "Depth")
            request.httpBody = propfindBody
            let (data, _) = try await execute(request)
            let entries = applyAmbiguousFolderHeuristic(try parsePropfind(data, relativeTo: url))
            for entry in entries {
                keys.append(entry.key)
                if entry.isFolder, entry.key != prefix {
                    stack.append(entry.key)
                }
            }
        }
        return keys
    }

    // MARK: - PROPFIND parsing

    func parsePropfind(_ data: Data, relativeTo requestURL: URL) throws -> [S3Object] {
        let parser = XMLParser(data: data)
        let delegate = PropfindDelegate(baseURL: baseURL, requestURL: requestURL)
        parser.delegate = delegate
        guard parser.parse() else {
            if let error = parser.parserError {
                throw S3Error(message: "Failed to parse WebDAV response: \(error.localizedDescription)")
            }
            throw S3Error(message: "Failed to parse WebDAV response.")
        }
        return delegate.entries
    }

    /// Classify entries that no standard WebDAV folder signal resolved. Servers
    /// like Koofr report folders as 0-byte, collection-less resources with no
    /// trailing slash — indistinguishable from empty files except that files
    /// virtually always carry a name extension. The filename heuristic only fires
    /// when the listing contained NO explicitly-signalled folder at all, so servers
    /// that do emit `<collection/>`/trailing slashes keep genuine 0-byte
    /// extension-less files classified as files.
    func applyAmbiguousFolderHeuristic(_ entries: [S3Object]) -> [S3Object] {
        guard !entries.contains(where: \.isFolder) else { return entries }
        return entries.map { entry in
            var e = entry
            if e.kind == .file, e.size == 0, (e.name as NSString).pathExtension.isEmpty {
                e.kind = .folder
                if !e.key.hasSuffix("/") { e.key += "/" }
            }
            return e
        }
    }
}

// MARK: - XMLParser delegate for PROPFIND multistatus

private final class PropfindDelegate: NSObject, XMLParserDelegate {
    private let baseURL: URL
    private let requestURL: URL
    var entries: [S3Object] = []

    private var currentPath: [String] = []
    private var currentText: String = ""

    /// Properties are collected per `propstat` and merged into the response only
    /// when that `propstat` is 2xx. Servers that answer one block with 200 and
    /// another with 404 must not lose the values the 200 block reported.
    private struct Props {
        var displayName: String?
        var contentLength: Int64?
        var lastModified: Date?
        var etag: String?
        var isCollection: Bool?
        var contentType: String?

        mutating func merge(_ other: Props) {
            if let value = other.displayName { displayName = value }
            if let value = other.contentLength { contentLength = value }
            if let value = other.lastModified { lastModified = value }
            if let value = other.etag { etag = value }
            if let value = other.isCollection { isCollection = value }
            if let value = other.contentType { contentType = value }
        }
    }

    private var currentHref: String?
    private var responseProps = Props()
    private var propstatProps = Props()
    private var currentPropstatStatus: Int?

    private var insideResponse = false
    private var insidePropstat = false

    init(baseURL: URL, requestURL: URL) {
        self.baseURL = baseURL
        self.requestURL = requestURL
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        let localName = stripNamespace(qName ?? elementName)
        currentPath.append(localName)
        currentText = ""

        if localName == "response" {
            insideResponse = true
            resetResponseState()
        } else if localName == "propstat" {
            insidePropstat = true
            propstatProps = Props()
            currentPropstatStatus = nil
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        let localName = stripNamespace(qName ?? elementName)
        let text = currentText.trimmingCharacters(in: .whitespacesAndNewlines)

        if insideResponse {
            if insidePropstat {
                switch localName {
                case "status":
                    currentPropstatStatus = parseStatus(text)
                case "getcontentlength":
                    propstatProps.contentLength = Int64(text)
                case "getlastmodified":
                    propstatProps.lastModified = Self.parseDate(text)
                case "getetag":
                    propstatProps.etag = text.trimmingCharacters(in: CharacterSet(charactersIn: "\""))
                case "displayname":
                    propstatProps.displayName = text.isEmpty ? nil : text
                case "collection":
                    propstatProps.isCollection = true
                case "getcontenttype":
                    propstatProps.contentType = text.isEmpty ? nil : text
                case "propstat":
                    if let status = currentPropstatStatus, (200..<300).contains(status) {
                        responseProps.merge(propstatProps)
                    }
                    propstatProps = Props()
                    insidePropstat = false
                default:
                    break
                }
            } else {
                switch localName {
                case "href":
                    currentHref = text
                case "response":
                    insideResponse = false
                    commitEntry()
                default:
                    break
                }
            }
        }

        currentPath.removeLast()
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    // MARK: - Private

    private func stripNamespace(_ name: String) -> String {
        if let idx = name.lastIndex(of: ":") {
            return String(name[name.index(after: idx)...])
        }
        return name
    }

    private func resetResponseState() {
        currentHref = nil
        responseProps = Props()
        propstatProps = Props()
        currentPropstatStatus = nil
    }

    private func parseStatus(_ text: String) -> Int? {
        // "HTTP/1.1 200 OK" → 200
        let parts = text.split(separator: " ")
        guard parts.count >= 2 else { return nil }
        return Int(parts[1])
    }

    private func commitEntry() {
        guard let href = currentHref, !href.isEmpty else { return }

        // Decode percent-encoded href
        let decoded = href.removingPercentEncoding ?? href

        // Normalize: make it relative to baseURL
        let key = normalizeKey(from: decoded)

        // Skip self-referencing entry
        let requestPath = requestURL.path.hasSuffix("/") ? requestURL.path : requestURL.path + "/"
        let requestKey = String(requestPath.dropFirst(baseURL.path.count))
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let entryKey = key.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if requestKey == entryKey, !key.isEmpty { return }
        if key.isEmpty { return }

        // Determine kind
        let isFolder: Bool = (responseProps.isCollection ?? false)
            || key.hasSuffix("/")
            || (responseProps.contentType?.lowercased().contains("directory") == true)
        let kind: S3Object.Kind = isFolder ? .folder : .file

        let name = responseProps.displayName
            ?? key.split(separator: "/").last.map(String.init)
            ?? key

        let entry = S3Object(
            key: key,
            name: name,
            size: responseProps.contentLength ?? 0,
            lastModified: responseProps.lastModified,
            etag: responseProps.etag ?? "",
            storageClass: nil,
            kind: kind
        )
        entries.append(entry)
    }

    /// Convert an absolute or relative href to a key relative to baseURL root.
    private func normalizeKey(from href: String) -> String {
        // If href is a full URL, strip scheme and host
        let path: String
        if href.hasPrefix("http://") || href.hasPrefix("https://") {
            guard let url = URL(string: href) else { return href }
            path = url.path
        } else {
            path = href.hasPrefix("/") ? href : "/" + href
        }

        // Strip baseURL path prefix
        let basePath = baseURL.path.hasSuffix("/") ? baseURL.path : baseURL.path + "/"
        var relative = path
        if path.hasPrefix(basePath) {
            relative = String(path.dropFirst(basePath.count))
        } else if path.hasPrefix("/") {
            relative = String(path.dropFirst(1))
        }

        // Remove leading slash
        if relative.hasPrefix("/") {
            relative = String(relative.dropFirst(1))
        }

        return relative
    }

    private static let dateFormatters: [DateFormatter] = {
        let formats = [
            "EEE, dd MMM yyyy HH:mm:ss zzz",  // RFC 1123
            "yyyy-MM-dd'T'HH:mm:ssZ",          // ISO 8601
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
        ]
        return formats.map { fmt in
            let df = DateFormatter()
            df.locale = Locale(identifier: "en_US_POSIX")
            df.timeZone = TimeZone(secondsFromGMT: 0)
            df.dateFormat = fmt
            return df
        }
    }()

    static func parseDate(_ value: String) -> Date? {
        for formatter in dateFormatters {
            if let date = formatter.date(from: value) { return date }
        }
        // Try ISO8601DateFormatter as fallback
        if #available(macOS 10.12, *) {
            return ISO8601DateFormatter().date(from: value)
        }
        return nil
    }
}