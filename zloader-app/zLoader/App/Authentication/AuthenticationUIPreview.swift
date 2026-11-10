#if targetEnvironment(simulator)
import UIKit
import SwiftUI

/// Simulator-only presentation fixtures. Never contacts Apple or stores credentials.
@MainActor enum AuthenticationUIPreview {
    static func makeController() -> UIViewController? {
        guard let mode = ProcessInfo.processInfo.environment["ZLOADER_UI_PREVIEW"] else { return nil }
        let navigation = UINavigationController()
        navigation.navigationBar.prefersLargeTitles = true
        func showResult(_ text: String) {
            let result = ZLoaderHostingController(rootView: Text(text).font(.title).accessibilityIdentifier("auth-preview-result"), usesGlass: false)
            navigation.setViewControllers([result], animated: false)
        }
        switch mode {
        case "alert":
            navigation.setViewControllers([AdaptiveAlertPreview { showResult("AlertSelection") }], animated: false)
        case "installation":
            navigation.setNavigationBarHidden(true, animated: false)
            navigation.setViewControllers([ZLoaderHostingController(rootView: IPAInstallDestinationView(filename: "Example.ipa", checkDeviceAvailability: { false }, installOnDevice: { showResult("Device") }, installInContainer: { showResult("Container") }, cancel: { showResult("Cancelled") }), usesGlass: false)], animated: false)
        case "code":
            let screen = VerificationCodeView(
                explanation: String(localized: "Please enter the 6-digit verification code that was sent to your Apple devices."),
                resendTitle: String(localized: "Resend SMS", table: "AuthenticationUI"), canChooseNumber: true) { action in
                switch action {
                case .submit: showResult("Submitted")
                case .cancel: showResult("Cancelled")
                case .resend: showResult("Resent")
                case .otherOptions, .chooseNumber: showResult("Options")
                }
            }
            navigation.setViewControllers([ZLoaderHostingController(rootView: screen, usesGlass: false)], animated: false)
        case "instructions":
            let controller = InstructionsViewController()
            controller.showsBottomButton = true
            controller.completionHandler = { showResult("Done") }
            navigation.setViewControllers([controller], animated: false)
        case "login":
            let controller = AuthenticationViewController()
            controller.completionHandler = { _ in showResult("Cancelled") }
            controller.authenticationHandler = { _, _, finish in
                finish(.failure(NSError(domain: "Preview", code: 1, userInfo: [NSLocalizedDescriptionKey: "Test error"])))
            }
            navigation.setViewControllers([controller], animated: false)
        case "onboarding": return ZLoaderHostingController(rootView: OnboardingView { showResult("Done") }, usesGlass: false)
        case "splash": return ZLoaderHostingController(rootView: SplashView(viewModel: SplashViewModel()), usesGlass: false)
        default: return nil
        }
        return navigation
    }
}
private final class AdaptiveAlertPreview: UIViewController {
    let selected: () -> Void
    init(selected: @escaping () -> Void) { self.selected = selected; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { fatalError("Use init(selected:)") }
    override func viewDidLoad() {
        super.viewDidLoad()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        for index in 0..<3 {
            let button = UIButton(type: .system, primaryAction: UIAction { [weak self] _ in self?.selected() })
            button.setImage(UIImage(systemName: "square"), for: .normal)
            button.accessibilityIdentifier = "alert-choice-\(index)"
            button.widthAnchor.constraint(equalToConstant: 44).isActive = true
            button.heightAnchor.constraint(equalToConstant: 44).isActive = true
            let label = UILabel()
            label.text = "Längere Bezeichnung für eine Auswahl im Dialog \(index + 1)"
            label.font = .systemFont(ofSize: 14)
            let row = UIStackView(arrangedSubviews: [button, label])
            row.alignment = .center
            row.spacing = 8
            stack.addArrangedSubview(row)
        }
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 4),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -4),
            stack.centerXAnchor.constraint(equalTo: view.centerXAnchor)
        ])
        useAdaptiveAlertContent(preferredWidth: 270)
    }
}
#endif
