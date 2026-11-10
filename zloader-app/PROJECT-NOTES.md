# Projektwissen

> Gemeinsame Agent- und Designvorgaben: `/Users/renewittern/Workspace/AGENTS.md`.
> Diese Datei bewahrt bestehendes Projektwissen; sie definiert kein eigenes Design oder Agent-Profil.

This directory is now part of the shared repository at
`/Users/renewittern/Workspace/Apps:Software/zloader`. Read `../PROJECT-NOTES.md` first.
Run app build commands from this directory, and repository-wide Git operations
from the shared root. Initialize submodules from the shared root. Do not recreate
the former checkout at `Workspace/Projekte/zloader-app`.

This is the user's independent public zLoader project, not a SideStore contribution.
Original authors and licenses must remain credited. If a future task targets an
upstream contribution, follow SideStore's original participation rules from the
baseline history and establish the contributor's eligibility before generating
contribution content. Do not automate upstream PRs, issues, discussions or comments.

## Layout and builds

- `zLoader/App`: host UIKit UI, model and app management.
- `zLoader/Features`: boot, operation pipelines, SwiftUI views and transport.
- `zLoader/Shared`, `Backup`, `Widget`, `Tunnel`: shared code and embedded targets.
- `zLoader/Branding`, `Patches`, `scripts`, `Tests`: identity and local validation.
- `Dependencies`: pinned original submodules; do not change gitlinks casually.
- `zLoader.xcodeproj`: scheme `zLoader`.

Run the three local test scripts and `build-unsigned.sh` as documented in README.
Apply the tracked dependency patch before building directly in Xcode. Serialize
device/simulator builds because backup packaging shares a generated IPA path.

Preserve unrelated user edits. Swift uses four spaces, UTF-8 and LF; Makefiles use
tabs. Prefer async/await and actors. Keep signing/networking changes narrow and
document areas needing proper testing. Do not silence warning categories to claim
clean builds. Never commit pairing files, certificates, private keys, anisette data,
Apple IDs, passwords or device UDIDs. Do not bypass Apple entitlements.

Build success, ad-hoc IPA integrity, Apple signing and physical-device runtime are
separate claims. Test cellular-only behavior and iOS lifecycle on actual hardware
before claiming they work. Own releases use https://source.zloader.de; preserve
its non-removable default source and the corresponding-source distribution requirement.

## Release policy

The user authorizes direct publication of every new zLoader version after the
required build and local checks pass. Upload the resignable IPA and matching
corresponding-source archive as separate public GitHub release downloads in
`zynthec-dev/zloader-altsource`, then update https://source.zloader.de. The feed
contains the app update and IPA download only; keep the source archive outside
the feed. This is standing authorization for future versions, including 0.7.57.
The user explicitly requires the app repository and Git history to remain public (9 November 2026). Report untested
physical-device behavior accurately in release notes.

## Explicit UI scope · 10 November 2026

The user requested removal of all selectable alternate zLoader icons. Keep the
single primary layered Icon Composer document and system-controlled appearance.
The user also requested four tabs (News, Sources, Apps, Browse), Settings via the
Apps toolbar beside Sign, optional tab labels, and Language first in Appearance.
See `docs/zloader/UI-0.8.12.md` for the implementation and proof boundaries.

## Tab navigation revision · 10 November 2026

The user superseded the 0.8.12 tab order: Home, Sources, Apps, Settings. Home
is the former Browse screen, localized as Startseite in German. Remove News
from the tab bar and the redundant Apps toolbar Settings action. Settings keeps
the same gearshape symbol; optional tab labels remain supported.

The 0.8.13 follow-up also moves signing into the Library, retains source downloads
and imports as unsigned library inputs, adds sorting/filtering, and uses the
semi-local loopback HTTP installer with an HTTPS manifest from source.zloader.de
for this device, and the existing HTTPS/Wi-Fi installer for another device. The user explicitly requested adaptive text and layouts
throughout the app on iPhone and iPad, including enlarged text/zoom. Use native
font and layout mechanisms; do not clamp Dynamic Type. See
`docs/zloader/LIBRARY-UI-0.8.13.md` for validation limits.
