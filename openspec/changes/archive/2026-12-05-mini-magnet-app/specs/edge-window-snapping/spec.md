# Spec Delta: edge-window-snapping

## Purpose

Defines the drag-to-edge and drag-to-corner window snapping behavior on macOS, including zone detection, customizable anchor-offset-size geometry, live ghost preview, safe multi-display resizing, and unsnap size restoration.

## ADDED Requirements

### Requirement: Eight-Zone Screen Edge and Corner Detection
The system SHALL detect pointer entry into four screen edges (`left`, `right`, `top`, `bottom`) and four screen corners (`topLeft`, `topRight`, `bottomLeft`, `bottomRight`) within the usable screen area of the display under the pointer, prioritizing corner zones over edge zones where they overlap and ignoring any disabled zone.

#### Scenario: Dragging pointer into an edge trigger strip
- **WHEN** the user drags an eligible window so the pointer enters the enabled `left` edge trigger region outside corner bounds
- **THEN** the system identifies the active snap zone as `left` on that display

#### Scenario: Dragging pointer into a corner overlap region
- **WHEN** the user drags an eligible window into the overlap between `top` and `left` within the configured corner zone size and both zones are enabled
- **THEN** the system prioritizes and selects `topLeft` rather than `top` or `left`

#### Scenario: Dragging into a disabled zone
- **WHEN** the user drags an eligible window into an edge or corner zone whose `enabled` setting is `false`
- **THEN** no snap zone becomes active and no preview or resize occurs

#### Scenario: Multi-display pointer tracking
- **WHEN** the user drags a window from one display onto another display
- **THEN** zone detection evaluates strictly against the display currently containing the pointer

### Requirement: Real Window Drag Verification
The system SHALL activate snap detection only during an active drag that moves a movable, resizable standard application window, and SHALL ignore non-window drags and native full-screen windows.

#### Scenario: Moving a standard desktop window
- **WHEN** the user presses the primary mouse button on a standard window's title bar and drags such that the window's position changes
- **THEN** the system enters active window-drag snapping mode until the mouse button is released

#### Scenario: Non-window drag inside an application
- **WHEN** the user drags inside a document to select text or drags a UI slider without moving the window itself
- **THEN** the system does not activate any snap zone or display a preview overlay

#### Scenario: Native full-screen window
- **WHEN** a window is in macOS native full-screen mode
- **THEN** the system does not activate snap zones or modify its frame

### Requirement: Configurable Anchor, Offset, and Dimension Target Geometry
For each of the eight snap zones, the system SHALL compute the target window frame relative to the active display's usable area (excluding Menu Bar and Dock) using a 9-point anchor, horizontal and vertical offsets, width, and height, where each width, height, and offset value independently uses either percentage (`%`) or fixed points (`px`).

#### Scenario: Percentage-based edge sizing with inward offsets
- **WHEN** a zone is configured with anchor `bottomLeft`, width `50%`, height `80%`, offset X `16 px`, and offset Y `24 px`
- **THEN** the target frame starts `16 px` right of the usable area's left edge and `24 px` above its bottom edge, spanning half the usable width and 80% of the usable height

#### Scenario: Fixed-pixel sizing clamped to screen bounds
- **WHEN** a zone's configured `px` dimensions or offsets exceed the active display's usable bounds
- **THEN** the target dimensions and origin are clamped so the computed rectangle stays within the display's usable area

#### Scenario: Multi-monitor vertical alignment
- **WHEN** a target rectangle is computed on a secondary display positioned at a different vertical origin than the primary display
- **THEN** the target coordinates translate accurately so the window lands inside the secondary display's usable area

### Requirement: Ghost Preview Overlay
When `showPreviewOverlay` is enabled and an enabled snap zone is active during a window drag, the system SHALL display a non-activating translucent visual preview matching the zone's computed target frame and hide it immediately upon leaving the zone or ending the drag.

#### Scenario: Entering and switching snap zones
- **WHEN** the user drags a window into `left` and then moves into `topLeft` before releasing
- **THEN** the preview overlay appears at the `left` target frame and updates immediately to the `topLeft` target frame

#### Scenario: Leaving all snap zones or releasing the mouse
- **WHEN** the user moves the dragged window back to the center of the screen or releases the mouse button
- **THEN** the preview overlay disappears immediately

#### Scenario: Preview overlay disabled
- **WHEN** `showPreviewOverlay` is disabled in settings
- **THEN** dragging into an active snap zone still snaps on release without displaying the preview overlay

### Requirement: Safe Window Resize and Minimum-Size Clamping
When the user releases the mouse button while a snap zone is active, the system SHALL move and resize the dragged window to the computed target frame, restore any temporary accessibility workaround attributes, and shift the window inward if the target app enforces a larger minimum size that overflows the usable display area.

#### Scenario: Snapping a standard window
- **WHEN** the user releases the dragged window while `right` is active
- **THEN** the window moves and resizes to match the configured `right` target frame

#### Scenario: Application enforces a larger minimum width
- **WHEN** a snapped application refuses to shrink below a minimum width larger than the target width, causing its right edge to extend past the display's usable right bound
- **THEN** the system reads back the actual resulting window size and shifts the window leftward so it remains within the usable display bounds

#### Scenario: Enhanced user interface compatibility
- **WHEN** the dragged window belongs to an application using enhanced accessibility animations that interfere with programmatic resizing
- **THEN** the system temporarily disables that interference during the resize operation and restores its prior value afterward

### Requirement: Unsnap Original Size Restoration
When `restoreSizeOnUnsnap` is enabled, the system SHALL record each snapped window's pre-snap dimensions and restore those dimensions while keeping the window anchored horizontally beneath the pointer when the user subsequently drags the window away from its snapped state.

#### Scenario: Dragging a snapped window to unsnap
- **WHEN** `restoreSizeOnUnsnap` is enabled and the user begins dragging a window that was snapped by the system
- **THEN** the window restores its pre-snap width and height and stays positioned horizontally beneath the pointer

#### Scenario: Unsnap restoration disabled
- **WHEN** `restoreSizeOnUnsnap` is disabled and the user drags a previously snapped window
- **THEN** the window retains its snapped dimensions during the drag

#### Scenario: Manually resized window clears unsnap memory
- **WHEN** the user manually resizes a snapped window before dragging it again
- **THEN** the system does not revert the window back to the older pre-snap size
