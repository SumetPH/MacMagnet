# Design

## Context

This repository currently has no application source code (only `openspec/`). On the target build environment, Xcode/Swift 6 (`swift`, `xcodebuild`, `codesign`) is installed while `xcodegen` is absent. Because `SMAppService.mainApp` (Launch at Startup) and macOS Accessibility permissions (`AXIsProcessTrusted`, `AXUIElement`, `CGEventTap`) require a properly packaged, non-sandboxed `.app` bundle with `Info.plist`, running a bare SwiftPM executable is insufficient for real desktop integration.

See [proposal.md](./proposal.md) for product motivation and the delta specs under `specs/` for behavioral requirements.

## Goals / Non-Goals

**Goals:**
- Deliver a lightweight, non-sandboxed native macOS 14.0+ menu-bar app (`MacMagnet`) using Swift 6, SwiftUI, and AppKit.
- Isolate all pure geometry, zone hit-testing, coordinate conversion, unsnap math, and settings serialization inside a testable core library (`MacMagnetCore`) with zero AppKit/Accessibility side effects.
- Package a reproducible `.app` bundle (`dist/MacMagnet.app`) via SwiftPM and `scripts/build-app.sh` without requiring an `.xcodeproj` or external project generators.

**Non-Goals:**
- Mac App Store sandbox compatibility (`com.apple.security.app-sandbox` blocks `AXUIElement` cross-app manipulation).
- Third-party UI dependencies or C/Objective-C runtime swizzling.
- Replacing macOS Mission Control or Spaces management.

## Architecture & Project Layout

```text
Package.swift
├── Sources/
│   ├── MacMagnetCore/           # Pure Foundation + CoreGraphics (unit-tested via `swift test`)
│   │   ├── Models/              # SnapZone, AnchorPoint, SizeValue (% / px), ZoneRule, AppSettings
│   │   ├── Geometry/            # ZoneDetector, SnapFrameCalculator, CoordinateConverter, UnsnapMath
│   │   └── Persistence/         # SettingsStore (Codable UserDefaults + validation/clamping)
│   └── MacMagnetApp/            # AppKit + SwiftUI + ServiceManagement executable
│       ├── App/                 # main.swift, AppDelegate, AppState, SingleInstanceGuard
│       ├── Engine/              # DragMonitor (CGEventTap), AccessibilityService, SnapController, UnsnapTracker
│       ├── Overlay/             # PreviewOverlayWindow (non-activating NSPanel)
│       ├── MenuBar/             # StatusBarController, PopoverView, LaunchAtStartupService, PermissionMonitor
│       └── Settings/            # SettingsWindowController, SnapZonesTabView, LivePreviewCanvas, GeneralTabView
├── Tests/
│   └── MacMagnetCoreTests/      # Deterministic unit tests for all core logic & persistence
├── Resources/
│   └── Info.plist               # LSUIElement=true, bundle ID, minimum macOS 14.0
└── scripts/
    └── build-app.sh             # SwiftPM build -> MacMagnet.app assembly -> codesign
```

## Decisions

### 1. SwiftPM Multi-Target + Shell `.app` Bundler vs Xcode Project
- **Decision**: Use `Package.swift` with `MacMagnetCore` (library) + `MacMagnetApp` (executable) + `MacMagnetCoreTests` (tests), plus `scripts/build-app.sh` to assemble `dist/MacMagnet.app/Contents/{MacOS,Resources}` with `Resources/Info.plist` (`LSUIElement = true`, `CFBundleIdentifier = com.macmagnet.app`, `NSPrincipalClass = NSApplication`, `LSMinimumSystemVersion = 14.0`) and `codesign --force --deep --sign -` (supporting an optional `CODESIGN_IDENTITY` env var override).
- **Rationale**: Keeps project structure clean, diff-friendly, and directly runnable via `swift test` without `xcodegen` or fragile `.pbxproj` files, while still yielding a valid `.app` bundle required by `SMAppService.mainApp` and macOS TCC Accessibility grants.
- **Alternative Considered**: Maintaining a checked-in `.xcodeproj` — rejected as noisy to maintain in code reviews and unnecessary when `swift build` + `build-app.sh` satisfies every bundle requirement.

### 2. AppKit `NSStatusItem` + `NSPopover` over SwiftUI `MenuBarExtra`
- **Decision**: Manage the menu bar icon using AppKit `NSStatusBar.system.statusItem` and an `NSPopover` hosting a SwiftUI view via `NSHostingController`.
- **Rationale**: `NSStatusItem.isVisible` provides deterministic programmatic hide/show for `Hide Menu Bar Icon`, clean outside-click popover dismissal, and direct integration with `NSApplicationDelegate` lifecycle hooks (`applicationShouldHandleReopen`).
- **Alternative Considered**: SwiftUI `MenuBarExtra` — visibility toggling and programmatic focus/reopen control are less predictable across macOS versions, especially when hiding the only visible UI surface.

### 3. Coordinate System Strategy (AppKit `visibleFrame` <-> Accessibility Global Top-Left)
- **Decision**: Compute Model A (`AnchorPoint` 9-point grid + `Offset X/Y` + `Width/Height` in `%` or `px`) in AppKit screen space relative to each `NSScreen.visibleFrame` (excluding Menu Bar and Dock), then convert to Accessibility global top-left coordinates using `primaryScreenFrame.maxY - rect.maxY` for `AXPosition`.
- **Rationale**: Separating pure `SnapFrameCalculator` (screen-local / AppKit space) from `CoordinateConverter` (AppKit bottom-left <-> Accessibility top-left) lets unit tests cover single displays, side-by-side displays, and vertically staggered multi-monitor layouts cleanly.
- **Model A Anchor Rules**:
  - Horizontal origin resolves from left edge (`+offsetX`), center (`centerX + offsetX`), or right edge (`maxX - width - offsetX`).
  - Vertical origin resolves from bottom edge (`+offsetY`), center (`centerY + offsetY`), or top edge (`maxY - height - offsetY`).
  - Resulting rect is clamped to a safe minimum size and confined within `visibleFrame`.

### 4. Drag Detection State Machine (`CGEventTap`)
- **Decision**: Run a `.cgSessionEventTap` with `.listenOnly` listening to `leftMouseDown`, `leftMouseDragged`, and `leftMouseUp`:
  1. `idle` -> on `leftMouseDown`: inspect element/window under pointer (`AXUIElementCopyElementAtPosition` climbing to `AXWindow`, falling back to frontmost app's focused window), record initial `AXPosition` and `AXSize`, verify window is not native full-screen (`AXFullScreen != true`) and supports `AXPosition`/`AXSize`.
  2. `candidate` -> on `leftMouseDragged`: re-read current window `AXPosition`. Transition to `draggingWindow` ONLY once `AXPosition` differs from mouse-down position (plus small movement tolerance).
  3. `draggingWindow` -> evaluate `ZoneDetector` on the `NSScreen` containing the current pointer (`NSEvent.mouseLocation` / CG location). Corner regions (`cornerSizePercent`, default `15%`) take priority over edge strips (`edgeThresholdPx`, default `8 px`). Show/update or hide `PreviewOverlayWindow`.
  4. On `leftMouseUp` -> if an enabled zone is active, apply resize; always clear overlay and reset to `idle`.
- **Rationale**: Confirming actual `AXPosition` mutation eliminates false snap triggers during text selection, drag-and-drop inside apps, or slider drags.
- **Alternative Considered**: Checking `NSWindow` titlebar hit-test heuristics alone — rejected because Electron, browser, and custom-chrome apps use non-standard titlebars.

### 5. Accessibility Resize Reliability & Minimum-Size Read-Back Clamp
- **Decision**: When snapping a window:
  1. Check `AXEnhancedUserInterface` on the target application's `AXUIElement`. If `true`, temporarily set to `false` and restore via `defer`.
  2. Apply target `AXSize`, then `AXPosition`, then `AXSize` again (handles cross-monitor DPI/constraint jumps).
  3. Read back the actual `AXSize` from the window; if the app enforced a larger minimum width or height causing the frame to overflow `visibleFrame`, adjust `AXPosition` inward so the window stays inside `visibleFrame` and re-apply `AXPosition`.
- **Rationale**: Chromium/Electron apps (Chrome, VS Code, Slack) animate or misplace frames when `AXEnhancedUserInterface` is enabled; read-back clamping ensures apps with large minimum sizes (e.g., Spotify, System Settings) never spill off-screen.

### 6. Unsnap Original Size Restoration Math
- **Decision**: Maintain an in-memory map `[WindowIdentity: PreSnapRecord]` containing `originalSize` and the applied `snappedFrame`. When entering `draggingWindow` for a tracked window while `restoreSizeOnUnsnap` is enabled:
  - If the window's current `AXSize` no longer matches `snappedFrame.size` (within a small tolerance, indicating manual resize), discard the entry and do not restore.
  - Otherwise compute `ratioX = clamp((cursorX - currentX) / currentWidth, 0, 1)`, restore `originalSize`, and set `newX = cursorX - ratioX * originalSize.width` (clamped so the window remains under the pointer) while keeping the top edge aligned under the titlebar drag point, then remove the entry.
- **Rationale**: Keeps the dragged titlebar directly under the user's cursor without sudden horizontal jumps when restoring from a wide or narrow snapped state.

### 7. Ghost Preview Overlay Window
- **Decision**: Use a borderless, transparent, click-through (`ignoresMouseEvents = true`) non-activating `NSPanel` (`styleMask: [.borderless, .nonactivatingPanel]`, level `.floating` or `.statusBar` below cursor, `collectionBehavior: [.canJoinAllSpaces, .fullScreenAuxiliary]`) displaying a subtle translucent accent fill and rounded border.
- **Rationale**: Never steals focus from the window being dragged and renders smoothly across Spaces and displays.

### 8. Hide Icon Recovery, Single Instance, Permissions & Native Tiling
- **Hide Icon & Single Instance**: Check `NSRunningApplication.runningApplications(withBundleIdentifier:)` on launch; if another instance exists, activate it (or post a distributed notification to open Settings) and terminate the duplicate. Implement `applicationShouldHandleReopen(_:hasVisibleWindows:)` to open and foreground the Settings Window (temporarily setting activation policy `.regular` while visible if needed or using `NSApp.activate(ignoringOtherApps: true)` so Settings reliably receives keyboard focus, returning cleanly on window close).
- **Permissions**: Poll `AXIsProcessTrusted()` every ~1.5s while untrusted (plus workspace app-activation observer) and auto-start `DragMonitor` immediately once trusted.
- **Native Tiling Conflict**: macOS 15+ includes "Drag windows to screen edges to tile". General Settings displays a clear advisory explaining potential conflict with a button opening Desktop & Dock Settings (`x-apple.systempreferences:com.apple.Desktop-Settings.extension` / Accessibility `Privacy_Accessibility`).

## Risks / Trade-offs

- **Ad-hoc `codesign` resets Accessibility TCC trust across rebuilds** -> Document optional `CODESIGN_IDENTITY` environment variable in `scripts/build-app.sh` so developers can sign locally with a stable Apple Development / self-signed certificate during iterative testing.
- **Custom-chrome apps ignoring `AXSize` or `AXPosition`** -> Wrap AX calls defensively, fail silently on non-resizable dialogs/windows, and never crash or hang the `CGEventTap` callback (perform AX work cleanly without blocking event delivery).
- **Multi-monitor shared edge ambiguity** -> Anchor zone detection strictly to the single `NSScreen` containing the current mouse pointer, and dismiss the preview overlay immediately if the cursor moves onto a non-zone area of the adjacent display.
- **CGEventTap disabled by macOS timeout** -> Handle `.tapDisabledByTimeout` and `.tapDisabledByUserInput` events in the callback by immediately re-enabling the tap (`CGEvent.tapEnable(tap:enable:)`).
