import Foundation
import Testing
@testable import S3SilKit

/// Regression tests for destructive path assembly and URL escaping.
struct BackendSafetyTests {

    // MARK: - SFTP recursive delete

    @Test("Recursive delete entries carry full remote paths")
    func recursiveDeletePaths() async throws {
        let tree: [String: [RemoteListingParser.ParsedEntry]] = [
            "folder": [
                .init(name: "a.txt", isDirectory: false, size: 1, lastModified: nil),
                .init(name: "sub", isDirectory: true, size: 0, lastModified: nil),
                .init(name: ".", isDirectory: true, size: 0, lastModified: nil),
            ],
            "folder/sub": [
                .init(name: "b.txt", isDirectory: false, size: 1, lastModified: nil),
            ],
        ]

        let items = try await SFTPBackend.collectRecursively(parent: "folder") { parent in
            tree[parent] ?? []
        }

        // A bare "b.txt" would make `rm` act in the session's home directory.
        #expect(items.map(\.path) == ["folder/a.txt", "folder/sub", "folder/sub/b.txt"])
        #expect(items.map(\.isDirectory) == [false, true, false])
    }

    // MARK: - FTP URL encoding

    @Test("FTP path encoding survives curl's percent-decoding")
    func ftpPathEncoding() {
        // Curl decodes the FTP path before sending it, so a literal space or %
        // must be encoded or it targets a different file.
        #expect(FTPBackend.encodePathComponent("hello world.txt") == "hello%20world.txt")
        #expect(FTPBackend.encodePathComponent("a#b.txt") == "a%23b.txt")
        #expect(FTPBackend.encodePathComponent("a?b.txt") == "a%3Fb.txt")
        #expect(FTPBackend.encodePathComponent("a%b.txt") == "a%25b.txt")
    }

    // MARK: - SFTP command safety

    @Test("SFTP rejects a command argument containing a line break")
    func sftpRejectsLineBreaks() {
        #expect(throws: S3Error.self) {
            try SFTPBackend.commandArgument("a\nrm important")
        }
        #expect(throws: S3Error.self) {
            try SFTPBackend.commandArgument("a\rb")
        }
    }

    @Test("SFTP keeps an apostrophe inside one quoted token")
    func sftpQuotesApostrophes() throws {
        #expect(try SFTPBackend.commandArgument("a'b") == "'a'\\''b'")
    }
}

// MARK: - Pagination forwarding

private actor TokenRecordingBackend: StorageBackend {
    nonisolated let container = ""
    nonisolated let capabilities = StorageCapabilities.none
    private(set) var tokens: [String?] = []

    func list(prefix: String, maxKeys: Int, continuationToken: String?) async throws -> ObjectListing {
        tokens.append(continuationToken)
        return ObjectListing(objects: [], nextToken: "next", isTruncated: true)
    }

    func createFolder(_ key: String) async throws {}
    func delete(_ keys: [String], status: @escaping @Sendable (String) -> Void) async throws {}
    func download(key: String, to destination: URL,
                  progress: @escaping @Sendable (Int64, Int64) -> Void) async throws {}
    func upload(fileURL: URL, key: String,
                progress: @escaping @Sendable (Int64, Int64) -> Void) async throws {}
}

struct PaginationTests {
    @Test("The two-argument list forwards no token; a token passes through")
    func listForwardsToken() async throws {
        let backend = TokenRecordingBackend()
        _ = try await backend.list(prefix: "", maxKeys: 10)
        _ = try await backend.list(prefix: "", maxKeys: 10, continuationToken: "abc")
        let tokens = await backend.tokens
        #expect(tokens.count == 2)
        #expect(tokens[0] == nil)
        #expect(tokens[1] == "abc")
    }
}
