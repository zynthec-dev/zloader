# Native UI follow-up · 0.8.12 (0812)

User request, 10 November 2026: native readable authentication and application UI;
remove selectable alternate icons, keep system appearance; four tabs, Settings
beside Sign on Apps; optional tab labels; named device/container switch; Language
first in Appearance. The fixed brand tint remains #40B5AD.

## Changes

- Apple credentials, six-digit verification and completion/help use native forms,
  semantic text colors, Dynamic Type and German strings. Password whitespace is
  preserved. Existing authentication callbacks and delivery choices remain intact.
- Post-login instructions have a visible Verstanden action. Help uses normal Back.
- Splash/launch no longer contain an empty tab bar. Splash and onboarding use the
  current joined ZL mark. Onboarding can scroll at accessibility text sizes and
  respects Reduce Motion.
- One layered Icon Composer primary icon remains. All selectable alternate icon
  documents, legacy icon assets and the picker are removed. A lifecycle migration
  asks iOS to reset an existing alternate icon to the primary icon once per process.
  System appearance and Home Screen treatments remain controlled by iOS.
- News, Sources, Apps and Browse are the four tabs. The Settings gear is right of
  Sign on Apps. Hiding labels persists; accessibility names remain available.
- Device/Container segments include labels; at accessibility text sizes a native
  menu avoids shrinking those labels. Appearance starts with Language.
- Owned buttons, toasts, detail overlays, onboarding and widget surfaces use native
  semantic colors. Brand-filled actions use contrasting #102C2A text. Original
  logos, content artwork and status colors are retained.

## Evidence and limits

All 34 README regression scripts passed. The updated package checks reject
alternate icon dictionaries and require the compiled icon stack to contain only
zLoaderIcon. iPhoneOS Release packaging additionally checks nested bundles,
licenses, executable permissions and strict deep ad-hoc signatures.

Simulator UI runs cover native login, verification, completion and splash in
light/dark, real Settings-to-login/help navigation, four tabs, toolbar order,
persistent tab labels, Language ordering and accessibility XXXL onboarding and
code entry. Synthetic authentication fixtures are simulator-only, contain no
real credentials and never contact Apple. Final four-test navigation/accessibility
run passed with zero failures; the preceding authentication fixture run passed
all login/code/instructions/splash states.

This does not establish real Apple sign-in, physical Home Screen icon migration,
Home Screen widget rendering or cellular refresh. Cellular refresh is still
untested on the user's iPhone. Existing unrelated compiler warnings are retained.
The IPA is resignable and needs Apple-authorized signing for installation.
