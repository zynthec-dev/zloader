import Foundation
import SideSign

/// One consented provider change per sign-in operation, before interactive auth.
/// Error messages are not used for classification: unrelated failures must survive.
actor OnDeviceAnisetteRecovery {
    private var offered = false
    private var interactiveAuthenticationStarted = false

    func markInteractiveAuthenticationStarted() {
        interactiveAuthenticationStarted = true
    }

    func recover<Value: Sendable>(
        from error: any Error,
        usingOnDevice: Bool,
        confirm: @Sendable () async throws -> Bool,
        retry: @Sendable () async throws -> Value
    ) async throws -> Value {
        guard usingOnDevice, !offered, !interactiveAuthenticationStarted,
              case .underlyingError(code: -80045, message: _) = error as? ServerError else {
            throw error
        }
        offered = true
        guard try await confirm() else { throw error }
        try Task.checkCancellation()
        return try await retry()
    }
}
