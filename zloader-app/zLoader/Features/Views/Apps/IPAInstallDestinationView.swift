import SwiftUI

struct IPAInstallDestinationView: View {
    let filename: String
    let checkDeviceAvailability: () async -> Bool
    @State private var checkingAppIDs = true
    @State private var appIDLimitReached = false
    let installOnDevice: () -> Void
    let installInContainer: () -> Void
    let cancel: () -> Void
    @ScaledMetric(relativeTo: .body) private var spacing = 16

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                List {
                    Section { Text(verbatim: filename).font(.headline).textSelection(.enabled) }
                    Section {
                        SwiftUI.Button(action: installOnDevice) {
                            option("On This Device", icon: "iphone", explanation:
                                "Install as a separate app with its own Home Screen icon. Requires a valid signing identity and matching profiles.")
                                .frame(minHeight: geometry.size.height / 3, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .disabled(checkingAppIDs || appIDLimitReached)
                        .accessibilityIdentifier("install-destination-device")
                        if checkingAppIDs { ProgressView("Checking App IDs…") }
                        else if appIDLimitReached {
                            Text("No free App IDs remain. You can still install this IPA in an App Container.")
                                .font(.subheadline).foregroundStyle(.secondary)
                                .accessibilityIdentifier("install-destination-app-id-limit")
                        }
                    }
                    Section {
                        SwiftUI.Button(action: installInContainer) {
                            option("App Container", icon: "shippingbox", explanation:
                                "Run inside zLoader with separate app data. Uses zLoader’s permissions and requires compatible signing or supported JIT.")
                                .frame(minHeight: geometry.size.height / 3, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("install-destination-container")
                    }
                }
            }
            .task {
                appIDLimitReached = await checkDeviceAvailability()
                checkingAppIDs = false
            }
            .navigationTitle("Choose Installation")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { SwiftUI.Button("Cancel", action: cancel) } }
        }
    }

    private func option(_ title: LocalizedStringKey, icon: String, explanation: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Label { Text(title).foregroundStyle(.primary) } icon: { Image(systemName: icon).foregroundStyle(Color.accentColor) }.font(.headline)
            Text(explanation).font(.subheadline).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical)
    }
}
