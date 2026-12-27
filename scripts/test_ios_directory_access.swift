import Foundation

@main
struct DirectoryAccessTests {
    static func main() throws {
        let url = FileManager.default.temporaryDirectory
        var starts = 0
        var stops = 0
        var reads = 0
        // An existing implicit grant can be readable even when start returns false.
        let implicit = try IosDirectoryAccess(url: url, start: { _ in starts += 1; return false },
                                             stop: { _ in stops += 1 }, verify: { _ in reads += 1 })
        implicit.close()
        assert(starts == 1 && reads == 1 && stops == 0)
        let explicit = try IosDirectoryAccess(url: url, start: { _ in true },
                                             stop: { _ in stops += 1 }, verify: { _ in })
        explicit.close()
        explicit.close()
        assert(stops == 1)
        // A failed read must still fail, and balance only an acquired scope.
        for started in [false, true] {
            do {
                _ = try IosDirectoryAccess(url: url, start: { _ in started },
                                           stop: { _ in stops += 1 }, verify: { _ in
                    throw NSError(domain: NSCocoaErrorDomain, code: NSFileReadNoPermissionError)
                })
                fatalError("Unreadable directory was accepted")
            } catch { }
        }
        assert(stops == 2)
        // Exercise the real coordinated read as well as the injected failures.
        let readable = try IosDirectoryAccess(url: url, start: { _ in false })
        readable.close()
        do {
            _ = try IosDirectoryAccess(url: url.appendingPathComponent(UUID().uuidString), start: { _ in false })
            fatalError("Missing directory was accepted")
        } catch { }
        print("iOS directory access lifecycle checks passed")
    }
}
