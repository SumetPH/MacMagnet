# Spec Delta: menubar-and-lifecycle

## Purpose

Defines the menu-bar-only application lifecycle, single-instance behavior, status popover controls, login startup registration, icon hiding with re-launch recovery, and macOS Accessibility permission handling.

## ADDED Requirements

### Requirement: Menu-Bar-Only Background Agent
The application SHALL operate as a background menu-bar agent without displaying a Dock icon during normal operation and SHALL enforce single-instance execution.

#### Scenario: Normal app launch
- **WHEN** the user launches MacMagnet for the first time or after login
- **THEN** the application starts running in the background without adding an icon to the macOS Dock

#### Scenario: Duplicate launch prevented
- **WHEN** MacMagnet is launched while an instance is already running
- **THEN** the second launch does not remain active as a duplicate process and hands off activation to the existing instance

### Requirement: Menu Bar Status Popover
Clicking the menu bar icon SHALL display a popover showing the live engine state (`Active`, `Paused`, or `Accessibility Permission Required`), Accessibility trust status, an `Enable Edge Snapping` toggle, a `Launch at Startup` toggle, a `Settings...` button, a `Hide Menu Bar Icon` action, and a `Quit MacMagnet` action.

#### Scenario: Active engine popover state
- **WHEN** Accessibility permission is granted, snapping is enabled, and the user clicks the menu bar icon
- **THEN** the popover displays `Active`, shows Accessibility permission as granted, and renders toggles and actions ready for interaction

#### Scenario: Missing Accessibility permission popover state
- **WHEN** Accessibility permission is not granted and the user clicks the menu bar icon
- **THEN** the popover displays `Accessibility Permission Required` along with a direct button to open macOS Accessibility Privacy settings

#### Scenario: Quitting from the popover
- **WHEN** the user activates `Quit MacMagnet` in the popover
- **THEN** the background monitor stops and the application terminates cleanly

### Requirement: Launch at Startup Registration
The `Launch at Startup` control SHALL register or unregister the application as a macOS login item, reflect the actual operating system registration state whenever the popover or settings window opens, and surface an inline error message if registration fails.

#### Scenario: Enabling launch at startup succeeds
- **WHEN** the user turns on `Launch at Startup` from a valid `.app` bundle
- **THEN** the application registers itself to start at login and displays the toggle as enabled

#### Scenario: Registration fails or runs outside app bundle
- **WHEN** enabling or disabling `Launch at Startup` fails due to system restriction or running outside a signed `.app` bundle
- **THEN** the control reverts to the actual OS state and displays a clear inline error explanation

### Requirement: Hide Menu Bar Icon and Re-Launch Recovery
Activating `Hide Menu Bar Icon` SHALL remove the menu bar status item while keeping background edge snapping active, show brief guidance on how to reopen Settings, and allow re-launching the running app to open and focus the Settings window.

#### Scenario: Hiding the menu bar icon
- **WHEN** the user selects `Hide Menu Bar Icon`
- **THEN** the menu bar icon disappears, edge snapping continues working in the background, and brief guidance informs the user that reopening MacMagnet from Spotlight or Applications opens Settings

#### Scenario: Reopening MacMagnet while icon is hidden
- **WHEN** the user launches MacMagnet from Spotlight, Finder, or Applications while the app is already running with its menu bar icon hidden
- **THEN** the running instance opens and focuses the Settings window so the user can restore the menu bar icon or quit the app

### Requirement: Accessibility Permission Lifecycle
The application SHALL check Accessibility trust on startup without crashing when denied, transition gracefully to a permission-required state, and automatically start window drag monitoring as soon as Accessibility permission is granted.

#### Scenario: Launch without Accessibility permission
- **WHEN** MacMagnet launches before the user grants Accessibility trust
- **THEN** the app remains running without errors in the `Accessibility Permission Required` state and does not attempt global window manipulation

#### Scenario: Granting permission while app is running
- **WHEN** the user enables MacMagnet in macOS Privacy & Security Accessibility settings while the app is open
- **THEN** the app detects the trust transition automatically, updates status to `Active` (when snapping is enabled), and starts edge drag monitoring immediately without requiring a restart
