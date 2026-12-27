import Foundation

/// Own the URL returned by the bookmark resolver, including its access balance.
final class IosDirectoryAccess {
    let url: URL
    private var release: (() -> Void)?

    init(
        url: URL,
        start: (URL) -> Bool = { $0.startAccessingSecurityScopedResource() },
        stop: @escaping (URL) -> Void = { $0.stopAccessingSecurityScopedResource() },
        verify: (URL) throws -> Void = IosDirectoryAccess.verifyReadableDirectory
    ) throws {
        self.url = url
        let started = start(url)
        do {
            // False can mean access is already available. Test the actual read.
            try verify(url)
        } catch {
            if started { stop(url) }
            throw error
        }
        if started { release = { stop(url) } }
    }

    func close() {
        let action = release
        release = nil
        action?()
    }

    deinit { close() }

    static func verifyReadableDirectory(_ url: URL) throws {
        var coordinationError: NSError?
        var readError: Error?
        NSFileCoordinator().coordinate(readingItemAt: url, options: .withoutChanges, error: &coordinationError) { readableURL in
            do {
                guard try readableURL.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true else {
                    throw NSError(domain: "Mornye", code: -1,
                                  userInfo: [NSLocalizedDescriptionKey: "Selected resource is not a directory"])
                }
                _ = try FileManager.default.contentsOfDirectory(at: readableURL, includingPropertiesForKeys: nil)
            } catch { readError = error }
        }
        if let error = coordinationError ?? (readError as NSError?) { throw error }
    }
}
