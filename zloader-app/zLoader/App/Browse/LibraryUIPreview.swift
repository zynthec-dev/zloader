#if targetEnvironment(simulator)
import Foundation
import SideSign

/// Synthetic archive fixtures for UI navigation. No app is signed or installed.
enum LibraryUIPreview {
    static func prepareIfNeeded() throws {
        guard ProcessInfo.processInfo.environment["ZLOADER_LIBRARY_FIXTURES"] == "1" else { return }
        let fm = FileManager.default
        let signed = CacheManager.shared.resignedAppsDirectory
        if DownloadedIPAStore.files().contains(where: { $0.lastPathComponent.hasPrefix("Library-QA-") }) { return }
        let scratch = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: scratch, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: scratch) }
        for (index, name) in ["Older Download", "New Download", "Signed Fixture"].enumerated() {
            let app = scratch.appendingPathComponent("Fixture\(index).app")
            try fm.createDirectory(at: app, withIntermediateDirectories: true)
            let info: [String: Any] = ["CFBundleName": name, "CFBundleDisplayName": name,
                "CFBundleIdentifier": "de.zloader.library.fixture\(index)", "CFBundleExecutable": "Fixture",
                "CFBundleVersion": "1", "CFBundleShortVersionString": "1.0", "CFBundlePackageType": "APPL", "MinimumOSVersion": "26.5"]
            try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0).write(to: app.appendingPathComponent("Info.plist"))
            try Data(repeating: UInt8(index + 1), count: 100 + index * 100).write(to: app.appendingPathComponent("Fixture"))
            let ipa = try fm.zipAppBundle(at: app)
            let date = Date().addingTimeInterval(Double(index - 3) * 1000)
            if index < 2 { _ = try DownloadedIPAStore.save(ipa, filename: "Library-QA-\(index).ipa", addedAt: date) }
            else {
                try fm.createDirectory(at: signed, withIntermediateDirectories: true)
                let target = signed.appendingPathComponent("Library-QA-Signed.ipa")
                try? fm.removeItem(at: target)
                try fm.copyItem(at: ipa, to: target)
                try fm.setAttributes([.creationDate: date], ofItemAtPath: target.path)
            }
        }
    }
}
#endif
