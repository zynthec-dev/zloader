# zLoader 0.8.11

## Apple sign-in

If Apple returns the typed SideSign error −80045 while using on-device Anisette,
before a verification or account-repair prompt, the sign-in sheet offers the
external Mac Anisette (jkcoxson) server. Only explicit acceptance changes the
provider. zLoader discards the old Anisette provisioning, pins that server,
disables server rotation and retries the full sign-in once. Certificates,
imported signing identities and the entered credentials are preserved. The
remote mode remains selected for subsequent launches; no restart is required.

Declining preserves the original error and configuration. Incorrect credentials,
rate limits, transport failures, other Apple error codes and failures after
interactive authentication never trigger this recovery. The offer is bounded
to once per sign-in operation. This is a recovery for rejected on-device
authentication, not a claim that Apple's rejection of the local provider has
been repaired.

The user confirmed that manually selecting this remote server allowed sign-in
on their iPhone. The new assisted recovery is covered by isolated regression
tests, but has not been exercised against a real Apple account on a device.

## Settings and icons

Account & Signing contains the Apple account and the single Certificates entry.
A separate Settings group starts with User Customizations, then Appearance.
Advanced, Diagnostics and Credits remain separate navigation screens.

BlueIcon, SnowIcon and DarkIcon are now layered Icon Composer documents,
explicitly declared as alternate icons. Existing alternate-icon names remain
valid. The selector updates its checkmark from UIKit's actual result and blocks
overlapping requests. In-app icon views preserve transparent corners and no
longer add an artificial black/white backdrop or extra shadow.

Simulator checks verified both Home Screen switches (Frost and Original),
Settings group order in light/dark mode, transparent icon corners, submenu
navigation, Credits search and the persistent native switch. Screenshots and
xcresult bundles are retained in the ignored local validation output.

## Cellular refresh boundary

The current device readiness check probes the local device service without a
Wi-Fi-only guard. Refresh uses the externally managed local VPN tunnel and the
device pairing; multiple-app cellular refresh queues profile injection. Local
transport, profile and WireGuard configuration tests do not prove cellular radio
or iOS background execution behavior. Cellular-only refresh still needs a
physical-device check; this release does not claim new cellular validation.
