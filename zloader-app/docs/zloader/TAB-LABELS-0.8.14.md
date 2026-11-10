# Tab label persistence · 0.8.14 (0814)

The saved preference was retained, but lazily loaded Home and Apps roots assigned
UIViewController.title after the tab controller initially cleared item titles.
The preference-only cache then skipped reconciliation because its Boolean had
not changed. Navigation titles now use navigationItem.title, and native layout
reconciles each actual tab title with the stored preference only when needed.
VoiceOver labels, symbols, badges and native tab sizing remain intact.

Simulator test 019 now reads the actual UITabBarItem titles using a simulator-only
accessibility audit enabled by its test environment. It checks hidden titles,
termination/relaunch, visits all four tabs, confirms the saved switch, restores
titles and relaunches again. The iPhone 17e Simulator test passed and its hidden
post-relaunch screenshot was visually checked. This is not a physical-device test.
The previous test checked only the stored switch and VoiceOver name, so it did
not establish that the rendered titles remained hidden.
