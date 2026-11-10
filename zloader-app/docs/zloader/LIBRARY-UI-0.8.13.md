# Library, installation and adaptive UI · 0.8.13 (0813)

User requests, 10 November 2026: four tabs ordered Home/Startseite, Sources, Apps,
Settings; no News tab; preserve the Settings gear. Library as a text action on
Home, signing at the library's upper left, import without installation, source
downloads retained as unsigned, date-added ordering and filters. The Apps + library
picker contains only unsigned inputs and opens the existing device/container
installation flow. Signed IPA context menus begin with Install and Install on
Another Device. Remove the empty container-help action. Support iPhone/iPad
screen sizes, system font sizing and zoom through native adaptive layouts.

## Implementation

- Source downloads keep validated, checksum-checked original bytes in
  Documents/DownloadedIPAs, with unique filenames and explicit added dates.
  Imports use the same durable copy store after reading bounded IPA metadata.
  Existing signed output remains in ResignedApps. Unsigned means not signed by
  zLoader; upstream signatures are not stripped or reclassified as verified.
- Library provides date ascending/descending, name, size, signed/unsigned filters
  and search. Tapping opens details or selects an unsigned installation input.
  Files export occurs only through the context menu. Import has no installation
  callback. Sign uses the existing certificate/account signing workflow.
- Signed context actions preselect the IPA. This-device installation follows the
  semi-local protocol documented by Feather: HTTP IPA delivery is bound only to
  loopback, and source.zloader.de supplies the trusted HTTPS manifest. The service
  receives name, bundle ID, version and loopback URL; it never fetches or stores
  the IPA, signing certificate, private key or profile. iOS confirms installation.
  No manually trusted HTTPS profile is required for this path. Other-device
  installation retains the existing HTTPS/Wi-Fi server and trust-profile setup.
  A bounded iOS background task keeps a requested transfer alive while iOS handles
  the installation. Transport completion is never treated as installation proof.
- Installation choices use readable native list surfaces, grow with content,
  fill available space and scroll. Library selection passes the display name.
- Owned storyboard text uses native scalable styles and wrapping labels. Older
  editors/settings use semantic text styles instead of fixed point sizes. Text
  fields grow; app cards/headers use estimated or minimum heights. App lists
  invalidate measurements on width/type changes. Legacy custom alert content is
  fitted into a native scroll view while retaining native alert actions.
- iPad retains the system's native top tab bar and adaptive navigation. Test
  selectors support both iPad and iPhone presentations. No fixed global font cap,
  custom screen scale, or content-size-category clamp is introduced.

## Validation and limits

The local suite includes 35 scripts. The new persistent-library test checks byte
preservation, source retention, collision-free names, added dates, traversal/link
rejection, cancellation and independent deletion. The TLS integration test covers
Wi-Fi with actual trusted TLS and loopback HTTP, token isolation, manifests,
HTTP ranges/HEAD, complete bytes and listener shutdown.

Simulator UI fixtures are synthetic and simulator-only. They neither sign nor
install an app. Test 015 covers German/English tab order. Test 024 covers library
ordering/filtering, context menu order, preselected remote-server navigation,
signing navigation and unsigned-only selection into the installation choice.
Tests 025/026 cover XS, XXXL and accessibility XXXL layouts and scrollable legacy
dialog content on iPhone SE (3rd generation), iPhone 17e and iPad Pro 11-inch
(M5) simulators. Test 027 verifies Home/Apps library navigation across tab switches
and the splash screen at accessibility XXXL. The final iPhone tab pass covers
light and dark appearance. Final result paths are in the local release receipt.

This is a representative simulator/device-size matrix, not proof of every
physical display-zoom setting or every screen/font/locale combination. The
implementation follows native layout and font mechanisms for those settings.
Real Apple authentication, receiving-device OTA installation and cellular refresh
are not established by these tests. Existing compiler/runtime warnings remain.
The release IPA requires Apple-authorized signing for installation.

## Protocol reference

Independent implementation informed by Feather at
`31ab6de455f2a6108f6830e343dee826310c03be`,
`Feather/Backend/Server/ServerInstaller+Compute.swift` and `ServerInstaller+TLS.swift`.
The existing Feather/ZSign credits retain their original license notices; the
installer reference is identified separately. No Feather installer source was copied.
