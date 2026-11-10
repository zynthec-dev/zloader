// Original authentication flow: Riley Testut, 2019; native form adaptation: zLoader.
import UIKit
import SwiftUI
import SideSign

@MainActor
final class AppleSignInFormState: ObservableObject {
    @Published var isSubmitting = false
    @Published var error: String?
}

final class AuthenticationViewController: UIViewController {
    var authenticationHandler: ((String, String, @escaping (Result<(ALTAccount, ALTAppleAPISession), Error>) -> Void) -> Void)?
    var completionHandler: (((ALTAccount, ALTAppleAPISession, String)?) -> Void)?
    private let state = AppleSignInFormState()

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.leftBarButtonItem = UIBarButtonItem(systemItem: .close, primaryAction: UIAction { [weak self] _ in
            self?.completionHandler?(nil)
        })
        navigationItem.leftBarButtonItem?.accessibilityIdentifier = "auth-close"
        let host = ZLoaderHostingController(rootView: AppleSignInForm(state: state) { [weak self] email, password in
            guard let self, let authenticate = self.authenticationHandler else { return }
            self.navigationItem.leftBarButtonItem?.isEnabled = false
            self.state.isSubmitting = true
            self.state.error = nil
            authenticate(email, password) { [weak self] result in
                Task { @MainActor in
                    guard let self else { return }
                    self.navigationItem.leftBarButtonItem?.isEnabled = true
                    self.state.isSubmitting = false
                    switch result {
                    case .failure(let error): self.state.error = error.localizedDescription
                    case .success(let (account, session)): self.completionHandler?((account, session, password))
                    }
                }
            }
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

private struct AppleSignInForm: View {
    @ObservedObject var state: AppleSignInFormState
    let submit: (String, String) -> Void
    @State private var email = ""
    @State private var password = ""

    var body: some View {
        Form {
            Section {
                Text("Welcome to zLoader.", tableName: "AuthenticationUI").font(.largeTitle.bold())
                Text("Sign in with your Apple Account to get started.", tableName: "AuthenticationUI").foregroundStyle(.secondary)
            }
            Section {
                TextField(String(localized: "Apple Account", table: "AuthenticationUI"), text: $email)
                    .textContentType(.username)
                    .autocorrectionDisabled()
                    #if !os(tvOS)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.emailAddress)
                    #endif
                    .accessibilityIdentifier("auth-email")
                SecureField(String(localized: "Password", table: "AuthenticationUI"), text: $password)
                    .textContentType(.password)
                    .accessibilityIdentifier("auth-password")
            }
            if let error = state.error {
                Section {
                    Label(error, systemImage: "exclamationmark.circle")
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("auth-error")
                }
            }
            Section {
                SwiftUI.Button {
                    submit(email.trimmingCharacters(in: .whitespacesAndNewlines), password)
                } label: {
                    HStack {
                        if state.isSubmitting { ProgressView() }
                        Text("Sign In", tableName: "AuthenticationUI")
                    }.frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Color(uiColor: UIColor.defaultAltPrimary.contrastingText))
                .controlSize(.large)
                .disabled(state.isSubmitting || email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                .accessibilityIdentifier("auth-sign-in")
            }
            Section {
                Text("Your credentials are stored in this device’s Keychain and sent only to Apple for authentication.", tableName: "AuthenticationUI")
                    .foregroundStyle(.secondary)
            } header: { Text("Why do we need this?", tableName: "AuthenticationUI") }
        }
        .navigationTitle(String(localized: "Apple Account", table: "AuthenticationUI"))
        .disabled(state.isSubmitting)
    }
}
