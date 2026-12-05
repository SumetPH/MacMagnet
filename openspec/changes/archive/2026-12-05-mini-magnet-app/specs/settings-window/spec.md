# Spec Delta: settings-window

## Purpose

Defines the Settings window interface, interactive 8-zone geometry editor with live visual preview, general preference and sensitivity controls, system advisories, and persistent configuration storage.

## ADDED Requirements

### Requirement: Dedicated Settings Window
Opening Settings SHALL present a single standard window containing `Snap Zones` and `General` tabs, activate the application to the foreground even when the menu bar icon is hidden, and focus the existing window if it is already open.

#### Scenario: Opening Settings from popover or app reopen
- **WHEN** the user triggers `Settings...` from the popover or reopens the running app while the menu bar icon is hidden
- **THEN** the Settings window opens in the foreground with `Snap Zones` and `General` tabs available

#### Scenario: Reusing an already open Settings window
- **WHEN** the user triggers Settings while the Settings window is already open
- **THEN** the existing window is brought to the front rather than opening a duplicate window

### Requirement: Snap Zones Configuration and Live Preview
The `Snap Zones` tab SHALL list all eight snap zones with enabled indicators and display an editor for the selected zone containing an `Enabled` toggle, a live screen-aspect preview canvas, a 9-point anchor selector, numeric inputs with `%`/`px` unit pickers for `Width`, `Height`, `Offset X`, and `Offset Y`, and `Reset Zone` and `Reset All` controls.

#### Scenario: Live preview updates as geometry changes
- **WHEN** the user changes the selected zone's anchor, dimensions, units (`%` or `px`), or offsets
- **THEN** the live preview canvas updates immediately to reflect the exact resulting target rectangle in the display's aspect ratio

#### Scenario: Resetting a single zone or all zones to default presets
- **WHEN** the user clicks `Reset Zone` (or confirms `Reset All`)
- **THEN** the zone(s) restore their default presets (`Left` 50%x100% top-left, `Right` 50%x100% top-right, `Top` 100%x100% top-left, `Bottom` 100%x50% bottom-left, and the four corners at 50%x50% in their respective corners, all with zero offsets)

### Requirement: General Settings and System Advisories
The `General` tab SHALL provide toggles for `Enable Edge Snapping`, `Show Menu Bar Icon`, `Launch at Startup`, `Show Ghost Preview Overlay`, and `Restore Window Size on Unsnap`, sensitivity controls for `Edge Trigger Threshold (px)` and `Corner Zone Size (%)`, Accessibility permission status with a Settings shortcut, a macOS native tiling advisory with a Desktop & Dock settings shortcut, and a `Quit MacMagnet` button.

#### Scenario: Restoring the menu bar icon from General settings
- **WHEN** the user enables `Show Menu Bar Icon` in the `General` tab while the menu bar icon is hidden
- **THEN** the menu bar status icon becomes visible immediately

#### Scenario: Opening Accessibility or Desktop & Dock settings
- **WHEN** the user clicks the Accessibility permission shortcut or the native window tiling advisory link
- **THEN** macOS System Settings opens directly to the corresponding Privacy or Desktop & Dock pane

### Requirement: Persistent Settings and Live Reload
The system SHALL persist versioned application settings locally, clamp out-of-range numeric inputs safely, fall back to defaults if stored settings are corrupted, and apply all configuration changes immediately to the running snapping engine and menu bar state without requiring an app restart.

#### Scenario: Changes persist across restarts and apply immediately
- **WHEN** the user edits a snap zone's width or edge threshold in Settings
- **THEN** the updated setting is saved immediately, takes effect on the very next window drag, and remains intact after quitting and relaunching

#### Scenario: Corrupted or invalid configuration recovery
- **WHEN** stored configuration data cannot be decoded or contains out-of-bounds numbers
- **THEN** the system falls back to safe default settings or clamped bounds without crashing
