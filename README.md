# MacMagnet

A lightweight, native macOS menu-bar utility for dragging windows to screen edges or corners and snapping them to exact user-defined sizes, anchors, and offsets.

## Features

- **8 Snap Zones**: 4 screen edges (`Left`, `Right`, `Top`, `Bottom`) and 4 corners (`Top Left`, `Top Right`, `Bottom Left`, `Bottom Right`), with corner priority where regions overlap.
- **Custom Target Geometry (Model A)**: Configure each zone independently with a 9-point anchor grid, `Width`, `Height`, `Offset X`, and `Offset Y` in either percentage (`%`) or points (`px`), relative to each display's usable area (`visibleFrame`).
- **Live Visual Preview**: Real-time screen-aspect preview canvas in Settings and a non-activating translucent Ghost Preview Overlay during drags.
- **Reliable Window Resizing**:
  - Verifies actual window movement (`AXPosition` mutation) to ignore text selection and in-app drags.
  - Temporarily disables `AXEnhancedUserInterface` during resize for smooth Chromium/Electron app support.
  - Read-back minimum-size clamping so windows never spill off-screen.
  - Multi-monitor support across side-by-side and vertically staggered displays.
  - Automatic pre-snap size restoration on unsnap (keeping the titlebar anchored horizontally under the cursor).
- **Menu-Bar-Only Lifecycle**: Runs in the background (`LSUIElement = true`) with no Dock icon, single-instance enforcement, `Launch at Startup` (`SMAppService.mainApp`), and `Hide Menu Bar Icon` with Spotlight/Applications reopen recovery.

## Requirements

- macOS 14.0 (Sonoma) or later
- Swift 6 / Xcode Command Line Tools (to build from source)
- macOS **Accessibility** permission (`System Settings → Privacy & Security → Accessibility`)

## Build & Run

### Run unit tests

```bash
swift test
```

### Build and sign `MacMagnet.app`

```bash
./scripts/build-app.sh
```

This builds the release binary and assembles a signed bundle at `dist/MacMagnet.app`.

To sign with a stable local certificate (so macOS Accessibility trust persists across rebuilds):

```bash
CODESIGN_IDENTITY="Apple Development: Your Name (TEAMID)" ./scripts/build-app.sh
```

### Launch the app

```bash
open dist/MacMagnet.app
```

On first launch, click the MacMagnet menu bar icon and select **Open Accessibility Settings** to grant Accessibility permission. Once granted, MacMagnet automatically switches to **Active** without restarting.

> **Tip (macOS 15+):** If macOS's built-in *"Drag windows to screen edges to tile"* intercepts your drags, disable it in **System Settings → Desktop & Dock** (also accessible from MacMagnet's **General** settings tab).

## Project Structure

```text
Package.swift
├── Sources/
│   ├── MacMagnetCore/        # Pure models, geometry, zone detection, unsnap math, persistence
│   └── MacMagnetApp/         # AppKit/SwiftUI menu bar app, CGEventTap engine, overlay, settings
├── Tests/
│   └── MacMagnetCoreTests/   # Unit tests for core geometry, zone detection, and persistence
├── Resources/
│   └── Info.plist            # Bundle metadata (LSUIElement = true, macOS 14.0+)
└── scripts/
    └── build-app.sh          # Release build, .app bundle assembly, and codesign verification
```
