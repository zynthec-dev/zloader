// Original completion flow: Riley Testut, 2019; native content adaptation: zLoader.
import UIKit
import SwiftUI

final class InstructionsViewController: UIViewController {
    var completionHandler: (() -> Void)?
    var showsBottomButton = false

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "How it works", table: "AuthenticationUI")
        navigationItem.hidesBackButton = showsBottomButton
        let host = ZLoaderHostingController(rootView: InstructionsContent(showsDone: showsBottomButton) { [weak self] in
            self?.completionHandler?()
        }, usesGlass: false)
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        host.didMove(toParent: self)
    }
}

private struct InstructionsContent: View {
    let showsDone: Bool
    let done: () -> Void
    var body: some View {
        List {
            instruction("Apps", "square.grid.2x2", "Browse sources or import an IPA to install an app.")
            instruction("Local VPN Tunnel", "network", "Keep your external local VPN tunnel enabled for installation and refresh.")
            instruction("Device Pairing", "iphone.and.arrow.forward", "A valid pairing file connects zLoader to your device services.")
            instruction("Background Refresh", "arrow.clockwise", "iOS decides when background tasks run. Open zLoader regularly to check app validity.")
        }
        .safeAreaInset(edge: .bottom) {
            if showsDone {
                SwiftUI.Button(action: done) {
                    Text("Got it", tableName: "AuthenticationUI").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Color(uiColor: UIColor.defaultAltPrimary.contrastingText))
                .controlSize(.large)
                .accessibilityIdentifier("auth-instructions-done")
                .padding()
                .background(.bar)
            }
        }
    }
    private func instruction(_ title: String, _ image: String, _ detail: String) -> some View {
        Section {
            Label(String(localized: String.LocalizationValue(title), table: "AuthenticationUI"), systemImage: image)
                .font(.headline)
            Text(String(localized: String.LocalizationValue(detail), table: "AuthenticationUI"))
                .foregroundStyle(.secondary)
        }
    }
}
