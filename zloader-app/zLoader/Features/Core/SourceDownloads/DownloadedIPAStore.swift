import Foundation

/// Source downloads are retained independently of zLoader's signed output.
/// The label describes whether zLoader signed this library copy.
enum DownloadedIPAStore {
    static var directory: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DownloadedIPAs", isDirectory: true)
    }

    static func files(in directory: URL = DownloadedIPAStore.directory) -> [URL] {
        let keys: Set<URLResourceKey> = [.isRegularFileKey, .isSymbolicLinkKey]
        return ((try? FileManager.default.contentsOfDirectory(at: directory,
            includingPropertiesForKeys: Array(keys), options: [.skipsHiddenFiles])) ?? []).filter {
            guard $0.pathExtension.lowercased() == "ipa",
                  let values = try? $0.resourceValues(forKeys: keys) else { return false }
            return values.isRegularFile == true && values.isSymbolicLink != true
        }
    }

    static func save(_ file: URL, filename: String, in directory: URL = DownloadedIPAStore.directory, addedAt: Date = Date()) throws -> URL {
        try Task.checkCancellation()
        let fm = FileManager.default
        let values = try file.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        guard values.isRegularFile == true, values.isSymbolicLink != true else { throw CocoaError(.fileReadInvalidFileName) }
        try fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let stem = String(URL(fileURLWithPath: filename).deletingPathExtension().lastPathComponent.prefix(120))
        let name = (stem.isEmpty ? "App" : stem) + "-" + UUID().uuidString + ".ipa"
        let pending = directory.appendingPathComponent(".pending-" + UUID().uuidString)
        let target = directory.appendingPathComponent(name)
        defer { try? fm.removeItem(at: pending) }
        try fm.copyItem(at: file, to: pending)
        try Task.checkCancellation()
        try fm.setAttributes([.creationDate: addedAt, .modificationDate: addedAt], ofItemAtPath: pending.path)
        try fm.moveItem(at: pending, to: target)
        return target
    }
}
