import Foundation

@main struct DownloadedIPAStoreTests {
    static func main() async throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at: root) }
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        let input = root.appendingPathComponent("source.ipa")
        let bytes = Data([0x50, 0x4b, 0x03, 0x04]) + Data(repeating: 7, count: 4096)
        try bytes.write(to: input)
        let library = root.appendingPathComponent("library")
        let first = try DownloadedIPAStore.save(input, filename: "../../App.ipa", in: library, addedAt: Date(timeIntervalSince1970: 1_000_000))
        let second = try DownloadedIPAStore.save(input, filename: "../../App.ipa", in: library, addedAt: Date(timeIntervalSince1970: 2_000_000))
        precondition(first != second && first.deletingLastPathComponent().path == library.path)
        let saved = try Data(contentsOf: first)
        let original = try Data(contentsOf: input)
        precondition(saved == bytes && original == bytes)
        let date = try first.resourceValues(forKeys: [.creationDateKey]).creationDate!
        precondition(abs(date.timeIntervalSince1970 - 1_000_000) < 1)
        try bytes.write(to: library.appendingPathComponent(".incomplete.ipa"))
        try bytes.write(to: library.appendingPathComponent("other.txt"))
        try fm.createSymbolicLink(at: library.appendingPathComponent("linked.ipa"), withDestinationURL: input)
        try fm.createDirectory(at: library.appendingPathComponent("folder.ipa"), withIntermediateDirectories: true)
        precondition(Set(DownloadedIPAStore.files(in: library).map { $0.resolvingSymlinksInPath().path }) == Set([first, second].map { $0.resolvingSymlinksInPath().path }))
        do {
            _ = try DownloadedIPAStore.save(library.appendingPathComponent("linked.ipa"), filename: "Link.ipa", in: library)
            preconditionFailure("Symbolic links must not enter the library")
        } catch {}
        let cancelled = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try DownloadedIPAStore.save(input, filename: "Cancelled.ipa", in: library)
        }
        do { _ = try await cancelled.value; preconditionFailure("Cancelled imports must stop") } catch is CancellationError {}
        precondition(DownloadedIPAStore.files(in: library).count == 2)
        try fm.removeItem(at: first)
        precondition(DownloadedIPAStore.files(in: library).map { $0.resolvingSymlinksInPath().path } == [second.resolvingSymlinksInPath().path])
        print("PASS downloaded library: durable byte-preserving copies, unique names, added date, cancellation, traversal/link filtering and independent deletion")
    }
}
