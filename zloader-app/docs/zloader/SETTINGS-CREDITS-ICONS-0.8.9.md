# Settings, credits and ZL icon · 0.8.9

User request of 9 November 2026 supersedes the previous expandable Settings
sections. Nothing expands inline. A separate native grouped section, Erweitert,
contains navigation rows for Advanced Settings, Diagnostics and Credits. The
ordinary settings stay in the first continuous list. Submenus retain the original
storyboard cells and segues, including the existing error log, pairing and
container settings. Only the main screen owns account verification, deep-link
notifications and the account action. Old expansion preferences are ignored.

Original switches retain their targets, outlets and values. Their autoresizing
mask is restored when moving them from storyboard constraints to native cell
accessories; this fixes switches appearing over symbols at the leading edge.

Credits uses a native UIKit search controller bound to the SwiftUI list. It is a searchable native list with 432 component/notice records. Each
record opens its original license and notices without an expanding panel.
LiveContainer, SideStore/AltStore, Minimuxer, SideSign, ZSign/Feather, CFastFind,
litehook, compatibility headers, Swift packages, binary-library sources and
locked Rust dependency sets are included. Historical acknowledgements remain.
The Rust set intentionally includes platform/build dependency notices rather
than claiming that every locked crate is linked into iOS. The generator reads
pinned local sources and verifies registry archives against Cargo.lock checksums.
The committed resource works offline. Source archives remain separate downloads.
Original notice text is not translated; interface labels are localized.

The user requested an integrated ZL monogram similar in principle to zynthecDeck.
Its Z diagonal and L corner share one baseline and one foreground shape. The
editable SVG layers are in zLoaderIcon.icon, with Default, Dark and Mono
specializations. Icon Composer renders Default/Dark, ClearLight/ClearDark and
TintedLight/TintedDark. Home Screen tint remains controlled by iOS. The primary
Xcode icon uses the native document; legacy alternate icon names and preferences
are preserved, with refreshed artwork and previews. No generated bitmap is used
as a replacement for native layered icon support.

The app retains adaptive system surfaces, system typography and the fixed
#40B5AD accent. Source homepage/admin use the same accent and adaptive light/dark
surfaces; explicit admin appearance preferences remain available. The homepage
and Source icons use the new monogram. Primary filled website actions use the
specified #102C2A label color. Source deployment and release asset publication are
validated separately from app build, simulator interaction and real-device use.

Validation: 33 README regression scripts passed; four initially blocked by the
sandbox passed when rerun with cache/Swift macro-process access. Five focused
simulator UI tests passed, including a final native search/filter/license/back
flow. Icon Composer exported all six system renditions. Homepage and admin
Playwright flows passed with light/dark, mobile, clipboard and isolated admin
interactions; the 28-test catalog suite passed with its existing one skipped
case, as did the three Node checks. The iPhoneOS Release build, native icon-name
and pinned-package notice coverage checks, bootstrap layout, unchanged IPA file
bytes/permissions after normalization and deep strict signature verification
passed. Existing compiler and simulator warnings were retained. Actual device
installation, iOS 27.2 layout and Apple-authorized signing remain untested.
