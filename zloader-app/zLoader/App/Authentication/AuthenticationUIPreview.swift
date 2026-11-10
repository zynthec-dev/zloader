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
#endif
