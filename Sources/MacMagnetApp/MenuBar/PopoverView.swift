import AppKit
import MacMagnetCore
import SwiftUI

struct PopoverView: View {
    @ObservedObject var appState: AppState
    @ObservedObject var settingsStore: SettingsStore
    @ObservedObject var permissionMonitor: AccessibilityPermissionMonitor
    @ObservedObject var launchAtStartup: LaunchAtStartupService

    let onClosePopover: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection

            if !permissionMonitor.isTrusted {
                accessibilityBanner
            }

            Divider()

            VStack(alignment: .leading, spacing: 10) {
                Toggle(
                    "Enable Edge Snapping",
                    isOn: Binding(
                        get: { settingsStore.settings.isSnappingEnabled },
                        set: { appState.setSnappingEnabled($0) }
                    )
                )
                .toggleStyle(.switch)

                Toggle(
                    "Launch at Startup",
                    isOn: Binding(
                        get: { launchAtStartup.isEnabled },
                        set: { launchAtStartup.setEnabled($0) }
                    )
                )
                .toggleStyle(.switch)

                if let error = launchAtStartup.lastErrorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Button {
                    onClosePopover()
                    appState.openSettings()
                } label: {
                    Label("Settings...", systemImage: "gearshape")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.borderless)

                Button {
                    onClosePopover()
                    appState.hideMenuBarIconWithGuidance()
                } label: {
                    Label("Hide Menu Bar Icon", systemImage: "eye.slash")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.borderless)
            }

            Divider()

            Button(role: .destructive) {
                onClosePopover()
                appState.quitApp()
            } label: {
                Label("Quit MacMagnet", systemImage: "power")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.borderless)
        }
        .padding(14)
        .frame(width: 288)
        .onAppear {
            permissionMonitor.refresh()
            launchAtStartup.refresh()
        }
    }

    private var headerSection: some View {
        HStack(spacing: 10) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 32, height: 32)
            } else {
                Image(systemName: "macwindow.on.rectangle")
                    .font(.title2)
                    .foregroundStyle(.tint)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("MacMagnet")
                    .font(.headline)

                HStack(spacing: 5) {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 8, height: 8)
                    Text(appState.engineStatus.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()
        }
    }

    private var accessibilityBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("MacMagnet needs Accessibility permission to detect window drags and resize windows.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button("Open Accessibility Settings") {
                onClosePopover()
                permissionMonitor.requestPermissionAndOpenSettings()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.orange.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var statusColor: Color {
        switch appState.engineStatus {
        case .active: .green
        case .paused: .orange
        case .accessibilityPermissionRequired: .red
        }
    }
}
