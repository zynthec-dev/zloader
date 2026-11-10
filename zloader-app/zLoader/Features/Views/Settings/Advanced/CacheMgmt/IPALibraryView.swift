import SwiftUI
import UniformTypeIdentifiers

struct IPALibraryView: View {
    var onInstall: ((URL) -> Void)? = nil
    /// The Apps + flow is a picker of unsigned inputs, not the signed output library.
    var onSelect: ((CacheItem) -> Void)? = nil
    @StateObject private var model = CacheViewModel()
    @State private var sort: SortOrder = .newest
    @State private var filter: StatusFilter = .all
    @State private var search = ""
    @State private var selected: CacheItem?
    @State private var signing: URL?
    @State private var installation: Installation?
    @State private var exporting: CacheItem?
    @State private var importing = false
    @State private var isImporting = false
    @State private var error: String?

    private struct Installation: Identifiable {
        let item: CacheItem
        let local: Bool
        var id: String { item.id + (local ? "-local" : "-remote") }
    }

    private enum SortOrder: String, CaseIterable {
        case newest = "Date Added (Newest First)", oldest = "Date Added (Oldest First)", name = "Name", size = "File Size"
    }
    private enum StatusFilter: String, CaseIterable { case all = "All IPAs", unsigned = "Unsigned", signed = "Signed" }

    private var items: [CacheItem] {
        let filtered = model.resignedApps.filter { item in
            let statusMatches = onSelect != nil ? !item.isSigned : filter == .all || (filter == .signed) == item.isSigned
            return statusMatches && (search.isEmpty || item.name.localizedStandardContains(search) || (item.bundleIdentifier?.localizedStandardContains(search) ?? false))
        }
        return filtered.sorted { left, right in
            switch sort {
            case .newest: return left.addedDate == right.addedDate ? left.id < right.id : left.addedDate > right.addedDate
            case .oldest: return left.addedDate == right.addedDate ? left.id < right.id : left.addedDate < right.addedDate
            case .name:
                let order = left.name.localizedStandardCompare(right.name)
                return order == .orderedSame ? left.id < right.id : order == .orderedAscending
            case .size: return left.sizeInBytes == right.sizeInBytes ? left.id < right.id : left.sizeInBytes > right.sizeInBytes
            }
        }
    }

    var body: some View {
        List {
            ForEach(items) { item in
                SwiftUI.Button {
                    if let onSelect { onSelect(item) } else { selected = item }
                } label: { LibraryRow(item: item) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("library-item-" + item.url.lastPathComponent)
                .contextMenu {
                    if onSelect == nil {
                        if item.isSigned {
                            SwiftUI.Button { installation = Installation(item: item, local: true) } label: { Label("Install", systemImage: "square.and.arrow.down") }
                            SwiftUI.Button { installation = Installation(item: item, local: false) } label: { Label("Install on Another Device", systemImage: "ipad.and.iphone") }
                        }
                        SwiftUI.Button { signing = item.url } label: { Label("Sign IPA", systemImage: "signature") }
                        if !item.isSigned, let onInstall {
                            SwiftUI.Button { onInstall(item.url) } label: { Label("Install IPA", systemImage: "square.and.arrow.down") }
                        }
                        SwiftUI.Button { selected = item } label: { Label("Details", systemImage: "info.circle") }
                    }
                    SwiftUI.Button { exporting = item } label: { Label("Save to Files", systemImage: "folder") }
                    SwiftUI.Button(role: .destructive) { model.deleteItem(item) } label: { Label("Delete IPA", systemImage: "trash") }
                }
            }
        }
        .overlay {
            if model.isLoading || isImporting { ProgressView() }
            else if items.isEmpty {
                ContentUnavailableView(search.isEmpty ? "No IPAs" : "No Matching IPAs", systemImage: "shippingbox",
                    description: Text(onSelect != nil ? "Choose an unsigned IPA from your library to install." : "Import an IPA or download one from a source."))
            }
        }
        .navigationTitle("Library")
        .zLoaderSettingsPage()
        .searchable(text: $search, prompt: "Search Library")
        .toolbar {
            if onSelect == nil {
                ToolbarItem(placement: .topBarLeading) {
                    SwiftUI.Button { signing = nil; showSigning = true } label: { Label("Sign IPA", systemImage: "signature") }
                        .labelStyle(.iconOnly)
                        .accessibilityIdentifier("library-sign")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    SwiftUI.Button { importing = true } label: { Label("Import IPA", systemImage: "plus") }
                        .accessibilityIdentifier("library-import")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sort By", selection: $sort) {
                        ForEach(SortOrder.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                    }
                    if onSelect == nil {
                        Picker("Filter", selection: $filter) {
                            ForEach(StatusFilter.allCases, id: \.self) { Text(LocalizedStringKey($0.rawValue)).tag($0) }
                        }
                    }
                } label: { Label("Sort and Filter", systemImage: "line.3.horizontal.decrease") }
                .accessibilityIdentifier("library-sort-filter")
            }
        }
        .navigationDestination(isPresented: $showSigning) { SignIPAView(onInstall: onInstall) }
        .navigationDestination(item: $signing) { url in SignIPAView(initialIPA: url, initialIPAName: model.resignedApps.first(where: { $0.url == url })?.name, onInstall: onInstall) }
        .task { await model.loadCacheItems(includeInternalApps: false) }
        .refreshable { await model.loadCacheItems(includeInternalApps: false) }
        .onDisappear { model.cancelLoading() }
        .sheet(item: $installation) { choice in
            NavigationStack {
                WirelessIPAInstallerView(initialIPA: choice.item, installOnThisDevice: choice.local)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { SwiftUI.Button("Done") { installation = nil } } }
            }
        }
        .sheet(item: $selected) { item in
            NavigationStack {
                SignedIPADetailView(url: item.url)
                    .toolbar { ToolbarItem(placement: .confirmationAction) { SwiftUI.Button("Done") { selected = nil } } }
            }
        }
        .sheet(item: $exporting) { item in
            #if !os(tvOS)
            IPAFilesExporter(url: item.url) { exporting = nil }
            #else
            ActivityViewController(activityItems: [item.url])
            #endif
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [UTType(filenameExtension: "ipa") ?? .data], allowsMultipleSelection: true) { result in
            Task { await importFiles(result) }
        }
        .alert("Error", isPresented: Binding(get: { error != nil || model.errorMessage != nil }, set: { if !$0 { error = nil; model.errorMessage = nil } })) {
            SwiftUI.Button("OK", role: .cancel) { error = nil; model.errorMessage = nil }
        } message: { Text(verbatim: error ?? model.errorMessage ?? "") }
    }

    @State private var showSigning = false

    @MainActor private func importFiles(_ result: Result<[URL], Error>) async {
        isImporting = true
        defer { isImporting = false }
        do {
            let urls = try result.get()
            let worker = Task.detached {
                for url in urls {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    _ = try SignedIPASummary.read(url)
                    _ = try DownloadedIPAStore.save(url, filename: url.lastPathComponent)
                }
            }
            try await withTaskCancellationHandler { try await worker.value } onCancel: { worker.cancel() }
        } catch is CancellationError { }
        catch let error as CocoaError where error.code == .userCancelled { }
        catch { self.error = error.localizedDescription }
        await model.loadCacheItems(includeInternalApps: false)
    }
}

private struct LibraryRow: View {
    let item: CacheItem
    var body: some View {
        HStack {
            if let image = item.image {
                Image(uiImage: image).resizable().scaledToFit().frame(width: 44, height: 44)
            } else {
                Image(systemName: "shippingbox").font(.title2).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading) {
                Text(verbatim: item.name).font(.body)
                Text(LocalizedStringKey(item.isSigned ? "Signed" : "Unsigned")).font(.subheadline).foregroundStyle(.secondary)
                Text(item.addedDate, style: .date).font(.caption).foregroundStyle(.secondary)
                Text(verbatim: item.sizeString).font(.caption).foregroundStyle(.secondary)
            }

        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#if !os(tvOS)
private struct IPAFilesExporter: UIViewControllerRepresentable {
    let url: URL
    let onFinish: () -> Void
    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forExporting: [url], asCopy: true)
        picker.delegate = context.coordinator
        return picker
    }
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onFinish: () -> Void
        init(onFinish: @escaping () -> Void) { self.onFinish = onFinish }
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) { onFinish() }
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) { onFinish() }
    }
    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}
}
#endif

/// A read-only input picker avoids creating another signing/library navigation loop.
struct UnsignedIPALibraryPicker: View {
    let select: (CacheItem) -> Void
    @StateObject private var model = CacheViewModel()
    @State private var search = ""
    private var items: [CacheItem] {
        model.resignedApps.filter { !$0.isSigned && (search.isEmpty || $0.name.localizedStandardContains(search)) }
            .sorted { $0.addedDate > $1.addedDate }
    }
    var body: some View {
        List(items) { item in
            SwiftUI.Button { select(item) } label: { LibraryRow(item: item) }
                .buttonStyle(.plain)
                .accessibilityIdentifier("signing-library-item-" + item.url.lastPathComponent)
        }
        .navigationTitle("Library")
        .searchable(text: $search, prompt: "Search Library")
        .overlay {
            if model.isLoading { ProgressView() }
            else if items.isEmpty { ContentUnavailableView("No IPAs", systemImage: "shippingbox") }
        }
        .task { await model.loadCacheItems(includeInternalApps: false) }
        .onDisappear { model.cancelLoading() }
        .zLoaderSettingsPage()
    }
}
