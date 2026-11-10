@preconcurrency import UIKit
import CoreData

@MainActor final class SourceIPAExporter {
    static let shared = SourceIPAExporter()
    private var isBusy = false
    private struct Busy: LocalizedError {
        var errorDescription: String? { NSLocalizedString("Wait for the current IPA download to finish.", comment: "") }
    }

    func downloadToLibrary(_ app: StoreApp) async throws {
        guard !isBusy else { throw Busy() }
        guard let version = app.latestAvailableVersion ?? app.versions.first else { return }
        let request = SourceIPADownloadRequest(url: version.downloadURL, name: app.name,
                                               version: version.version, sha256: version.sha256)
        isBusy = true
        defer { isBusy = false }
        let file = try await SourceIPAFile.download(request)
        defer { try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        let worker = Task.detached {
            // Validate actual app metadata before making a file visible in the library.
            _ = try SignedIPASummary.read(file)
            return try DownloadedIPAStore.save(file, filename: request.filename)
        }
        _ = try await withTaskCancellationHandler { try await worker.value } onCancel: { worker.cancel() }
    }
}

@MainActor enum SourceAppAccess {
    static func canInstall(_ app: StoreApp) -> Bool {
        guard let identifier = app.source?.identifier else { return false }
        let context = DatabaseManager.shared.persistentContainer.newBackgroundContext()
        return context.performAndWait {
            let request = Source.fetchRequest()
            request.predicate = NSPredicate(format: "%K == %@", #keyPath(Source.identifier), identifier)
            return ((try? context.count(for: request)) ?? 0) > 0
        }
    }

    static func requireSource(_ app: StoreApp, from presenter: UIViewController?) -> Bool {
        guard !canInstall(app) else { return true }
        let alert = UIAlertController(title: NSLocalizedString("Add Source First", comment: ""),
            message: NSLocalizedString("Add this source to install its apps. You can download the IPA without adding the source.", comment: ""), preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default))
        presenter?.present(alert, animated: true)
        return false
    }
}
