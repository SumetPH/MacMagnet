# Tasks

## 1. Project Scaffolding & Packaging

- [x] 1.1 Create `Package.swift` (macOS 14+, Swift 6) defining `MacMagnetCore`, `MacMagnetApp`, and `MacMagnetCoreTests` targets with stub source/test files, and verify `swift build` and `swift test` pass.
- [x] 1.2 Add `Resources/Info.plist` (`LSUIElement = true`, `CFBundleIdentifier = com.macmagnet.app`, `NSPrincipalClass = NSApplication`, `LSMinimumSystemVersion = 14.0`) and `scripts/build-app.sh` to assemble and sign `dist/MacMagnet.app` (with optional `CODESIGN_IDENTITY`), and verify running `scripts/build-app.sh` produces a valid signed bundle via `codesign --verify`.

## 2. Core Geometry, Zone Detection & Settings Models

- [x] 2.1 Implement `MacMagnetCore` configuration models (`SnapZone`, `AnchorPoint` 9-point grid, `DimensionUnit` `%`/`px`, `DimensionValue`, `ZoneRule`, `AppSettings` with default presets and clamping) and verify with unit tests covering default presets and input bounds.
- [x] 2.2 Implement `SnapFrameCalculator` (Model A anchor + offset X/Y + width/height in `%`/`px` within `visibleFrame`) and `CoordinateConverter` (AppKit bottom-left <-> Accessibility top-left across single and staggered multi-monitor setups), and verify with unit tests covering all 9 anchors, `%`/`px` mixes, clamping, and multi-display offsets.
- [x] 2.3 Implement `ZoneDetector` (8 zones prioritizing corners over edges based on `edgeThresholdPx` and `cornerSizePercent`, skipping disabled zones) and `UnsnapMath` (cursor-anchored horizontal width restoration), and verify with unit tests covering edge vs corner priority, disabled zones, and unsnap pointer alignment.
- [x] 2.4 Implement `SettingsStore` (versioned `Codable` persistence in `UserDefaults` with corrupted-data fallback and live reactive updates) and verify round-trip serialization and corruption recovery in `MacMagnetCoreTests`.

## 3. Accessibility & Drag Monitoring Engine

- [x] 3.1 Implement `AccessibilityService` (`AXUIElement` lookup under pointer/focused window, full-screen/resizable checks, `AXEnhancedUserInterface` temporary disable/restore workaround, and size/position application with read-back clamping inside `visibleFrame`), verified via `swift build` and targeted test-app window resize checks.
- [x] 3.2 Implement `DragMonitor` (`CGEventTap` listenOnly on `leftMouseDown`/`leftMouseDragged`/`leftMouseUp` with tap-timeout auto-reenable and `AXPosition` mutation verification so non-window drags are ignored) and verify clean compilation and callback filtering logic.
- [x] 3.3 Implement `UnsnapTracker` and `SnapController` coordinating `DragMonitor`, `ZoneDetector`, `SnapFrameCalculator`, and `AccessibilityService` (including pre-snap size capture, unsnap restoration on drag start, and clearing memory on manual resize), verified by `swift build`.

## 4. Ghost Preview Overlay

- [x] 4.1 Implement `PreviewOverlayWindow` (`NSPanel` with `.borderless`, `.nonactivatingPanel`, `ignoresMouseEvents = true`, multi-Space `collectionBehavior`, translucent accent fill/border) wired to `SnapController` zone transitions and mouse release/screen exit, verified by confirming `dist/MacMagnet.app` displays and dismisses the preview without stealing window focus.

## 5. Menu Bar, Status Popover & App Lifecycle

- [x] 5.1 Implement `SingleInstanceGuard`, `AccessibilityPermissionMonitor` (`AXIsProcessTrusted()` launch check + periodic polling/focus refresh), and `LaunchAtStartupService` (`SMAppService.mainApp` read/register/unregister with inline error surfacing), verified by launching `dist/MacMagnet.app` and confirming status updates and duplicate-launch handoff.
- [x] 5.2 Implement `AppDelegate`, `StatusBarController` (`NSStatusItem` + `NSPopover`), and SwiftUI `PopoverView` showing engine state (`Active` / `Paused` / `Accessibility Permission Required`), Accessibility permission prompt button, `Enable Edge Snapping`, `Launch at Startup`, `Settings...`, `Hide Menu Bar Icon` (with brief guidance and `applicationShouldHandleReopen` Settings recovery), and `Quit MacMagnet`, verified interactively on `dist/MacMagnet.app`.

## 6. Settings Window

- [x] 6.1 Implement `SettingsWindowController` ensuring single-window reuse, foreground activation even while the menu bar icon is hidden, and a 2-tab SwiftUI container (`Snap Zones` and `General`), verified by opening and refocusing Settings from both the popover and app reopen.
- [x] 6.2 Implement `SnapZonesTabView` with the 8-zone sidebar, `Enabled` toggle, interactive `LivePreviewCanvas` matching current screen aspect ratio, 9-point anchor grid, `%`/`px` inputs for `Width`, `Height`, `Offset X`, and `Offset Y`, and `Reset Zone` / `Reset All` (with confirmation), verified by checking immediate preview and `SettingsStore` updates.
- [x] 6.3 Implement `GeneralTabView` with toggles (`Enable Edge Snapping`, `Show Menu Bar Icon`, `Launch at Startup`, `Show Ghost Preview Overlay`, `Restore Window Size on Unsnap`), sensitivity controls (`Edge Trigger Threshold`, `Corner Zone Size`), Accessibility status/shortcut, macOS native edge-tiling advisory with Desktop & Dock shortcut, and `Quit MacMagnet` button, verified by toggling every control and confirming live engine/menu-bar changes persist across restarts.

## 7. End-to-End Integration & Packaging Verification

- [x] 7.1 Run `swift test` and `./scripts/build-app.sh`, confirming zero test failures and a freshly signed `dist/MacMagnet.app`.
- [x] 7.2 Execute end-to-end desktop verification on `dist/MacMagnet.app` covering: all 8 zones in `%` and `px` with custom anchor/offsets, non-window drag suppression, Ghost Preview accuracy, Chromium/Electron & min-size window clamping, multi-monitor drag/snap, unsnap size restoration, `Hide Menu Bar Icon` + Spotlight/open recovery, `Launch at Startup`, and clean quit.
