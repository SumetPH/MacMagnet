import MacMagnetCore
import SwiftUI

struct GeneralTabView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var settingsStore: SettingsStore
    @ObservedObject var permissionMonitor: AccessibilityPermissionMonitor
    @ObservedObject var launchAtStartup: LaunchAtStartupService

    var body: some View {
        Form {
            Section("Behavior") {
                Toggle(
                    "Enable Edge Snapping",
                    isOn: Binding(
                        get: { settingsStore.settings.isSnappingEnabled },
                        set: { appState.setSnappingEnabled($0) }
                    )
                )

                Toggle(
                    "Show Menu Bar Icon",
                    isOn: Binding(
                        get: { settingsStore.settings.showMenuBarIcon },
                        set: { appState.setShowMenuBarIcon($0) }
                    )
                )

                VStack(alignment: .leading, spacing: 4) {
                    Toggle(
                        "Launch at Startup",
                        isOn: Binding(
                            get: { launchAtStartup.isEnabled },
                            set: { launchAtStartup.setEnabled($0) }
                        )
                    )
                    if let error = launchAtStartup.lastErrorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Toggle(
                    "Show Ghost Preview Overlay",
                    isOn: Binding(
                        get: { settingsStore.settings.showPreviewOverlay },
                        set: { newValue in
                            settingsStore.update { $0.showPreviewOverlay = newValue }
                        }
                    )
                )

                Toggle(
                    "Restore Window Size on Unsnap",
                    isOn: Binding(
                        get: { settingsStore.settings.restoreSizeOnUnsnap },
                        set: { newValue in
                            settingsStore.update { $0.restoreSizeOnUnsnap = newValue }
                        }
                    )
                )
            }

            Section("Trigger Sensitivity") {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Edge Trigger Threshold")
                        Spacer()
                        Text("\(Int(settingsStore.settings.edgeThresholdPx)) px")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(
                        value: Binding(
                            get: { settingsStore.settings.edgeThresholdPx },
                            set: { newValue in
                                settingsStore.update { $0.edgeThresholdPx = newValue.rounded() }
                            }
                        ),
                        in: AppSettings.minEdgeThresholdPx...AppSettings.maxEdgeThresholdPx,
                        step: 1
                    )
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Corner Zone Size")
                        Spacer()
                        Text("\(Int(settingsStore.settings.cornerSizePercent))%")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(
                        value: Binding(
                            get: { settingsStore.settings.cornerSizePercent },
                            set: { newValue in
                                settingsStore.update { $0.cornerSizePercent = newValue.rounded() }
                            }
                        ),
                        in: AppSettings.minCornerSizePercent...AppSettings.maxCornerSizePercent,
                        step: 1
                    )
                }
            }

            Section("Permissions & macOS Window Tiling") {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Accessibility Permission")
                        HStack(spacing: 6) {
                            Circle()
                                .fill(permissionMonitor.isTrusted ? Color.green : Color.orange)
                                .frame(width: 8, height: 8)
                            Text(permissionMonitor.isTrusted ? "Granted" : "Not Granted")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Button("Open Accessibility Settings") {
                        permissionMonitor.requestPermissionAndOpenSettings()
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle")
                            .foregroundStyle(.blue)
                        Text("macOS includes built-in \"Drag windows to screen edges to tile\". If macOS tiling intercepts your drags, turn it off in Desktop & Dock settings.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button("Open Desktop & Dock Settings") {
                        permissionMonitor.openDesktopAndDockSettings()
                    }
                    .controlSize(.small)
                }
            }

            Section {
                HStack {
                    Spacer()
                    Button("Quit MacMagnet", role: .destructive) {
                        appState.quitApp()
                    }
                }
            }
        }
        .formStyle(.grouped)
        .onAppear {
            permissionMonitor.refresh()
            launchAtStartup.refresh()
        }
    }
}
