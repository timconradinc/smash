# Discovery design

Use Swift and AppKit. Run Accessibility reads off the main thread, excluding
smash. Poll every four seconds to cover apps without event notifications.
Short-lived popups can be missed. Skip concurrent scans and show the last
completed snapshot when the menu opens. Use application and subtype heuristics
only. See [Apple attributes](https://developer.apple.com/documentation/applicationservices/carbon_accessibility/attributes).

1. Build and verify the app bundle. Test permission guidance and launch.
2. Create and close a sample window and compare discovery snapshots.
3. Check inspector and preview menus with synthetic data and compare sample frames.
