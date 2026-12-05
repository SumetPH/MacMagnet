# Proposal

## Why

Existing macOS window managers either bundle dozens of unused tiling shortcuts and heavy background UI or force fixed half/quarter grid proportions when snapping windows. Users want a lightweight, minimal native macOS utility ("Mini Magnet" / `MacMagnet`) focused strictly on dragging windows to screen edges or corners and resizing them to exact user-defined width, height, anchor, and offset rules.

## What Changes

- Introduce a greenfield native macOS 14+ menu-bar-only application (`MacMagnet`) built with Swift 6, SwiftUI, and AppKit, packaged via Swift Package Manager and an `.app` bundle build script (`scripts/build-app.sh`).
- Implement an 8-zone drag-to-snap window engine supporting 4 screen edges (`left`, `right`, `top`, `bottom`) and 4 corners (`topLeft`, `topRight`, `bottomLeft`, `bottomRight`) with Model A target geometry (9-point anchor, width, height, offset X, and offset Y, each configurable in `%` or `px`), translucent Ghost Preview Overlay, multi-monitor `visibleFrame` coordinate translation, read-back clamping, Electron/Chromium compatibility, and automatic pre-snap size restoration on unsnap.
- Implement a Menu Bar status item (`LSUIElement = true`, no Dock icon) and status popover displaying live engine state, Accessibility permission status, `Enable Edge Snapping` toggle, `Launch at Startup` toggle (`SMAppService.mainApp`), `Settings...`, `Hide Menu Bar Icon` (with Spotlight/Applications re-launch recovery), and `Quit MacMagnet`.
- Implement a dedicated 2-tab Settings Window (`Snap Zones` with interactive live preview and per-zone/all reset controls, plus `General` with engine/lifecycle toggles, edge/corner sensitivity controls, Accessibility permission shortcut, macOS native tiling advisory, and Quit button) backed by persistent local storage.

### Non-Goals / Out of Scope

- Keyboard-shortcut window snapping or custom global hotkeys.
- Per-application exclusion lists or per-display zone profiles.
- Mac App Store sandboxing (incompatible with `AXUIElement` and `CGEventTap`).
- Complex multi-window layouts or custom tiling regions beyond the 8 screen edge/corner drag zones.

## Capabilities

### New Capabilities

- `edge-window-snapping`: Drag-to-edge/corner window snapping engine with 8 zones, Model A target geometry (`%`/`px`, 9-point anchor, offsets), Ghost Preview Overlay, Accessibility window resizing with min-size clamping and Chromium/Electron workarounds, multi-monitor support, and unsnap size restoration.
- `menubar-and-lifecycle`: Menu-bar-only background agent (`LSUIElement = true`), single-instance enforcement, status popover, Launch at Startup via `SMAppService.mainApp`, Hide Menu Bar Icon with re-launch Settings recovery, and Accessibility permission monitoring.
- `settings-window`: Persistent 2-tab Settings Window for configuring all 8 snap zones (with live visual screen preview and presets/resets), general app preferences, sensitivity thresholds, native tiling advisory, and quitting the app.

### Modified Capabilities

<!-- None: greenfield project with no existing capabilities. -->

## Impact

- **New Project Artifacts**: `Package.swift`, `Sources/MacMagnetCore/`, `Sources/MacMagnetApp/`, `Tests/MacMagnetCoreTests/`, `Resources/Info.plist`, and `scripts/build-app.sh` (non-sandboxed native macOS `.app` bundle).
- **System Frameworks & Permissions**: AppKit, SwiftUI, CoreGraphics (`CGEventTap`), ApplicationServices (`AXUIElement`, Accessibility privacy permission), and ServiceManagement (`SMAppService.mainApp`).
- **Local Storage**: Persistent versioned settings stored in `UserDefaults` (`AppSettings`).
