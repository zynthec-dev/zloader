import SwiftUI

enum VerificationCodeAction {
    case submit(String), resend, otherOptions, chooseNumber, cancel
}

struct VerificationCodeView: View {
    let explanation: String
    let resendTitle: String?
    let canChooseNumber: Bool
    let respond: (VerificationCodeAction) -> Void
    @State private var code = ""
    @State private var finished = false
    @FocusState private var codeFocused: Bool

    var body: some View {
        Form {
            Section {
                TextField(String(localized: "6-digit code", table: "AuthenticationUI"), text: $code)
                    .textContentType(.oneTimeCode)
                    .font(.body.monospacedDigit())
                    .autocorrectionDisabled()
                    #if !os(tvOS)
                    .keyboardType(.numberPad)
                    .textInputAutocapitalization(.never)
                    #endif
                    .focused($codeFocused)
                    .accessibilityIdentifier("auth-verification-code")
                    .onChange(of: code) { _, value in
                        code = String(value.filter { $0.isASCII && $0.isNumber }.prefix(6))
                    }
            } footer: { Text(explanation) }
            Section {
                SwiftUI.Button { finish(.submit(code)) } label: {
                    Text("Continue", tableName: "AuthenticationUI").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .foregroundStyle(Color(uiColor: UIColor.defaultAltPrimary.contrastingText))
                .controlSize(.large)
                .disabled(code.count != 6)
                .accessibilityIdentifier("auth-verification-continue")
            }
            Section {
                if let resendTitle {
                    SwiftUI.Button(resendTitle) { finish(.resend) }
                        .accessibilityIdentifier("auth-verification-resend")
                }
                SwiftUI.Button(String(localized: "Other Options…", table: "AuthenticationUI")) { finish(.otherOptions) }
                if canChooseNumber {
                    SwiftUI.Button(String(localized: "Choose Different Number", table: "AuthenticationUI")) { finish(.chooseNumber) }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .disabled(finished)
        .navigationTitle(String(localized: "Verification Code", table: "AuthenticationUI"))
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                SwiftUI.Button(String(localized: "Cancel", table: "AuthenticationUI")) { finish(.cancel) }
                    .accessibilityIdentifier("auth-verification-cancel")
            }
        }
        .onAppear { codeFocused = true }
    }

    private func finish(_ action: VerificationCodeAction) {
        guard !finished else { return }
        finished = true
        codeFocused = false
        respond(action)
    }
}
