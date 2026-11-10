import Foundation
import SideSign

private actor Calls {
    var events: [String] = []
    func add(_ event: String) { events.append(event) }
}

@main
struct OnDeviceAnisetteRecoveryTests {
    static let rejected = ServerError.underlyingError(code: -80045, message: "Rejected")

    static func main() async throws {
        let recovery = OnDeviceAnisetteRecovery()
        let calls = Calls()
        let value: Int = try await recovery.recover(from: rejected, usingOnDevice: true,
            confirm: { await calls.add("consent"); return true },
            retry: { await calls.add("remote retry"); return 42 })
        precondition(value == 42)
        let events = await calls.events
        precondition(events == ["consent", "remote retry"])
        // No second offer/retry even if the caller subsequently submits credentials again.
        await expectUnchangedError(recovery, error: rejected)

        for error: any Error in [
            ServerError.underlyingError(code: -80046, message: "Other rejection"),
            DeveloperPortalError.incorrectCredentials(),
            DeveloperPortalError.tooManyAttempts(cause: "Rate limited"),
            URLError(.timedOut),
            NSError(domain: "Unrelated", code: -80045)
        ] {
            await expectUnchangedError(OnDeviceAnisetteRecovery(), error: error)
        }
        await expectUnchangedError(OnDeviceAnisetteRecovery(), error: rejected, onDevice: false)
        let twoFactor = OnDeviceAnisetteRecovery()
        await twoFactor.markInteractiveAuthenticationStarted()
        await expectUnchangedError(twoFactor, error: rejected)

        let declined = OnDeviceAnisetteRecovery()
        do {
            let _: Int = try await declined.recover(from: rejected, usingOnDevice: true,
                confirm: { false }, retry: { preconditionFailure("Declined switch mutated provider") })
            preconditionFailure("Declined recovery succeeded")
        } catch { precondition(String(describing: error) == String(describing: rejected)) }
        await expectUnchangedError(declined, error: rejected)

        let failedRetry = OnDeviceAnisetteRecovery()
        do {
            let _: Int = try await failedRetry.recover(from: rejected, usingOnDevice: true,
                confirm: { true }, retry: { throw URLError(.notConnectedToInternet) })
            preconditionFailure("Failed retry swallowed")
        } catch let error as URLError { precondition(error.code == .notConnectedToInternet) }
        await expectUnchangedError(failedRetry, error: rejected)

        let cancelled = Task {
            let _: Int = try await OnDeviceAnisetteRecovery().recover(from: rejected, usingOnDevice: true,
                confirm: { withUnsafeCurrentTask { $0?.cancel() }; return true },
                retry: { preconditionFailure("Cancelled recovery mutated provider") })
        }
        do { try await cancelled.value; preconditionFailure("Cancellation swallowed") } catch is CancellationError {}
        print("PASS exact typed -80045 before interactive auth: explicit consent, one retry, decline preserves failure, no fallback for credentials/rate limits/transport/remote/2FA, cancellation and retry failure propagation")
    }

    static func expectUnchangedError(_ recovery: OnDeviceAnisetteRecovery, error: any Error, onDevice: Bool = true) async {
        do {
            let _: Int = try await recovery.recover(from: error, usingOnDevice: onDevice,
                confirm: { preconditionFailure("Unexpected consent prompt") },
                retry: { preconditionFailure("Unexpected retry") })
            preconditionFailure("Original error swallowed")
        } catch let caught { precondition(String(describing: caught) == String(describing: error)) }
    }
}
