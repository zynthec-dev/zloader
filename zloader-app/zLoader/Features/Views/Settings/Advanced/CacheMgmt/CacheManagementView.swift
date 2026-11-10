// Native refresh-cache management; IPA files live in IPALibraryView.
import SwiftUI

struct CacheManagementView: View {
    @StateObject private var viewModel = CacheViewModel()

    var body: some View {
        List {
            if viewModel.internalApps.isEmpty && !viewModel.isLoading {
                Text("No cached internal apps.").foregroundStyle(.secondary)
            }
            ForEach(viewModel.internalApps) { item in
                HStack {
                    if let image = item.image {
                        Image(uiImage: image).resizable().scaledToFit().frame(width: 44, height: 44)
                    } else { Image(systemName: "shippingbox").foregroundStyle(.secondary) }
                    VStack(alignment: .leading) {
                        Text(verbatim: item.name)
                        if let id = item.bundleIdentifier { Text(verbatim: id).font(.caption).foregroundStyle(.secondary) }
                    }
                    Spacer()
                    Text(verbatim: item.sizeString).foregroundStyle(.secondary)
                }
                .contextMenu {
                    SwiftUI.Button(role: .destructive) { viewModel.itemToDelete = item } label: { Label("Delete Cache", systemImage: "trash") }
                }
            }
            .onDelete { indices in
                if let first = indices.first { viewModel.itemToDelete = viewModel.internalApps[first] }
            }
        }
        .overlay { if viewModel.isLoading { ProgressView() } }
        .navigationTitle("Refresh Cache")
        .zLoaderSettingsPage()
        .refreshable { await viewModel.loadCacheItems() }
        .task { await viewModel.loadCacheItems() }
        .onDisappear { viewModel.cancelLoading() }
        .alert("Error", isPresented: $viewModel.showErrorAlert) {
            SwiftUI.Button("OK", role: .cancel) {}
        } message: { Text(verbatim: viewModel.errorMessage ?? "") }
        .alert("Delete Cached App?", isPresented: $viewModel.showDeleteAlert) {
            SwiftUI.Button("Delete", role: .destructive) {
                if let item = viewModel.itemToDelete { viewModel.deleteItem(item) }
            }
            SwiftUI.Button("Cancel", role: .cancel) { viewModel.itemToDelete = nil }
        } message: {
            Text("The original IPA may be needed for the next refresh.")
        }
    }
}

struct SignedIPADetailView: View {
    let url: URL
    @State private var inspection: SignedIPAInspection?
    @State private var error: String?
    var body: some View {
        List {
            if let inspection {
                Section("App") {
                    LabeledContent("Name", value: inspection.name)
                    LabeledContent("Bundle Identifier", value: inspection.bundleID)
                    LabeledContent("Signed Components", value: String(inspection.components.count))
                }.zLoaderSettingsRows()
                ForEach(inspection.components) { component in
                    Section {
                        LabeledContent("Signing Type") { Text(LocalizedStringKey(component.kind)) }
                        LabeledContent("Team", value: component.team)
                        LabeledContent("Provisioning Profile", value: component.profile)
                        if let expires = component.expires { LabeledContent("Expires") { Text(expires, style: .date) } }
                        DisclosureGroup("Authorized Devices (\(component.devices.count))") {
                            ForEach(component.devices, id: \.self) { Text(verbatim: $0).font(.caption).textSelection(.enabled) }
                        }
                        DisclosureGroup("Authorized Certificates") {
                            ForEach(component.certificates, id: \.self) { Text(verbatim: $0).font(.caption).textSelection(.enabled) }
                        }
                        DisclosureGroup("Signed Entitlements") {
                            ForEach(component.entitlements, id: \.0) { key, value in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(verbatim: key).font(.caption)
                                    Text(verbatim: value).font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                                }
                            }
                        }
                    } header: { Text(verbatim: component.name + " · " + component.id) }
                    .zLoaderSettingsRows()
                }
                Section { Text("These values are read from the saved IPA. A profile authorizes its listed devices and certificates; this view does not verify installation on another device.").font(.footnote).foregroundStyle(.secondary) }.zLoaderSettingsRows()
            } else if let error { Text(verbatim: error).foregroundStyle(.red) }
            else { ProgressView() }
        }.navigationTitle("Signing Details")
        .zLoaderSettingsPage()
        .task {
            do { inspection = try await Task.detached { try SignedIPAInspection.read(url) }.value }
            catch { self.error = error.localizedDescription }
        }
    }
}
