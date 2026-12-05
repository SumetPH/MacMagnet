import MacMagnetCore
import SwiftUI

struct SnapZonesTabView: View {
    @ObservedObject var settingsStore: SettingsStore

    @State private var selectedZone: SnapZone = .left
    @State private var showResetAllConfirmation = false

    private var currentRule: ZoneRule {
        settingsStore.settings.rule(for: selectedZone)
    }

    var body: some View {
        HStack(spacing: 0) {
            zoneSidebar
                .frame(width: 180)

            Divider()

            zoneEditor
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .alert("Reset All Snap Zones?", isPresented: $showResetAllConfirmation) {
            Button("Reset All", role: .destructive) {
                settingsStore.resetAllZones()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This will restore all eight edge and corner snap zones to their default presets.")
        }
    }

    private var zoneSidebar: some View {
        List(selection: $selectedZone) {
            Section("Edges") {
                ForEach([SnapZone.left, .right, .top, .bottom]) { zone in
                    zoneRow(zone)
                        .tag(zone)
                }
            }
            Section("Corners") {
                ForEach([SnapZone.topLeft, .topRight, .bottomLeft, .bottomRight]) { zone in
                    zoneRow(zone)
                        .tag(zone)
                }
            }
        }
        .listStyle(.sidebar)
    }

    private func zoneRow(_ zone: SnapZone) -> some View {
        let isEnabled = settingsStore.settings.rule(for: zone).enabled
        return HStack(spacing: 8) {
            Image(systemName: zone.symbolName)
                .foregroundStyle(isEnabled ? Color.accentColor : Color.secondary)
                .frame(width: 18)
            Text(zone.displayName)
            Spacer()
            Circle()
                .fill(isEnabled ? Color.green : Color.secondary.opacity(0.35))
                .frame(width: 7, height: 7)
        }
        .padding(.vertical, 2)
    }

    private var zoneEditor: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Label(selectedZone.displayName, systemImage: selectedZone.symbolName)
                        .font(.title3.weight(.semibold))
                    Spacer()
                    Toggle(
                        "Enabled",
                        isOn: Binding(
                            get: { currentRule.enabled },
                            set: { newValue in
                                updateRule { $0.enabled = newValue }
                            }
                        )
                    )
                    .toggleStyle(.switch)
                }

                LivePreviewCanvas(zone: selectedZone, rule: currentRule)
                    .padding(12)
                    .background(Color(nsColor: .controlBackgroundColor))
                    .clipShape(RoundedRectangle(cornerRadius: 10))

                HStack(alignment: .top, spacing: 20) {
                    anchorSelector
                        .frame(width: 150)

                    VStack(alignment: .leading, spacing: 10) {
                        dimensionRow(
                            title: "Width",
                            dimension: currentRule.width,
                            isOffset: false
                        ) { newDim in
                            updateRule { $0.width = newDim }
                        }

                        dimensionRow(
                            title: "Height",
                            dimension: currentRule.height,
                            isOffset: false
                        ) { newDim in
                            updateRule { $0.height = newDim }
                        }

                        dimensionRow(
                            title: "Offset X",
                            dimension: currentRule.offsetX,
                            isOffset: true
                        ) { newDim in
                            updateRule { $0.offsetX = newDim }
                        }

                        dimensionRow(
                            title: "Offset Y",
                            dimension: currentRule.offsetY,
                            isOffset: true
                        ) { newDim in
                            updateRule { $0.offsetY = newDim }
                        }
                    }
                    .disabled(!currentRule.enabled)
                    .opacity(currentRule.enabled ? 1 : 0.55)
                }

                Divider()

                HStack {
                    Button("Reset Zone") {
                        settingsStore.resetZone(selectedZone)
                    }
                    Spacer()
                    Button("Reset All...", role: .destructive) {
                        showResetAllConfirmation = true
                    }
                }
            }
            .padding(18)
        }
    }

    private var anchorSelector: some View {
        let rows: [[SnapAnchor]] = [
            [.topLeft, .topCenter, .topRight],
            [.centerLeft, .center, .centerRight],
            [.bottomLeft, .bottomCenter, .bottomRight]
        ]

        return VStack(alignment: .leading, spacing: 8) {
            Text("Anchor")
                .font(.subheadline.weight(.medium))

            VStack(spacing: 6) {
                ForEach(0..<rows.count, id: \.self) { rowIdx in
                    HStack(spacing: 6) {
                        ForEach(rows[rowIdx]) { anchor in
                            let isSelected = currentRule.anchor == anchor
                            Button {
                                updateRule { $0.anchor = anchor }
                            } label: {
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(isSelected ? Color.accentColor : Color.secondary.opacity(0.18))
                                    .frame(width: 34, height: 28)
                                    .overlay(
                                        Circle()
                                            .fill(isSelected ? Color.white : Color.secondary)
                                            .frame(width: 6, height: 6)
                                    )
                            }
                            .buttonStyle(.plain)
                            .help(anchor.displayName)
                        }
                    }
                }
            }
            .disabled(!currentRule.enabled)
            .opacity(currentRule.enabled ? 1 : 0.55)

            Text(currentRule.anchor.displayName)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func dimensionRow(
        title: String,
        dimension: DimensionValue,
        isOffset: Bool,
        onChange: @escaping (DimensionValue) -> Void
    ) -> some View {
        let range: ClosedRange<Double> = {
            switch (isOffset, dimension.unit) {
            case (false, .percent): return DimensionValue.minPercentSize...DimensionValue.maxPercentSize
            case (false, .pixels): return DimensionValue.minPixelSize...DimensionValue.maxPixelSize
            case (true, .percent): return DimensionValue.minPercentOffset...DimensionValue.maxPercentOffset
            case (true, .pixels): return DimensionValue.minPixelOffset...DimensionValue.maxPixelOffset
            }
        }()

        let step: Double = dimension.unit == .percent ? 5 : 10

        return HStack(spacing: 8) {
            Text(title)
                .frame(width: 62, alignment: .leading)

            TextField(
                title,
                value: Binding(
                    get: { dimension.value },
                    set: { newVal in
                        let updated = DimensionValue(value: newVal, unit: dimension.unit)
                        onChange(isOffset ? updated.clampedForOffset() : updated.clampedForSize())
                    }
                ),
                format: .number.precision(.fractionLength(0...1))
            )
            .textFieldStyle(.roundedBorder)
            .frame(width: 72)

            Stepper(
                "",
                value: Binding(
                    get: { dimension.value },
                    set: { newVal in
                        let updated = DimensionValue(value: newVal, unit: dimension.unit)
                        onChange(isOffset ? updated.clampedForOffset() : updated.clampedForSize())
                    }
                ),
                in: range,
                step: step
            )
            .labelsHidden()

            Picker(
                "",
                selection: Binding(
                    get: { dimension.unit },
                    set: { newUnit in
                        let updated = DimensionValue(value: dimension.value, unit: newUnit)
                        onChange(isOffset ? updated.clampedForOffset() : updated.clampedForSize())
                    }
                )
            ) {
                Text("%").tag(DimensionUnit.percent)
                Text("px").tag(DimensionUnit.pixels)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 74)
        }
    }

    private func updateRule(_ mutate: (inout ZoneRule) -> Void) {
        settingsStore.update { settings in
            var rule = settings.rule(for: selectedZone)
            mutate(&rule)
            settings.setRule(rule, for: selectedZone)
        }
    }
}
