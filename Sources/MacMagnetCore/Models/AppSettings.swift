import Foundation

public struct AppSettings: Codable, Equatable, Sendable {
    public static let currentSchemaVersion = 1

    public static let minEdgeThresholdPx: Double = 2
    public static let maxEdgeThresholdPx: Double = 64
    public static let defaultEdgeThresholdPx: Double = 8

    public static let minCornerSizePercent: Double = 5
    public static let maxCornerSizePercent: Double = 40
    public static let defaultCornerSizePercent: Double = 15

    public var schemaVersion: Int
    public var isSnappingEnabled: Bool
    public var showMenuBarIcon: Bool
    public var showPreviewOverlay: Bool
    public var restoreSizeOnUnsnap: Bool
    public var edgeThresholdPx: Double
    public var cornerSizePercent: Double
    public var zoneRules: [SnapZone: ZoneRule]

    public init(
        schemaVersion: Int = AppSettings.currentSchemaVersion,
        isSnappingEnabled: Bool = true,
        showMenuBarIcon: Bool = true,
        showPreviewOverlay: Bool = true,
        restoreSizeOnUnsnap: Bool = true,
        edgeThresholdPx: Double = AppSettings.defaultEdgeThresholdPx,
        cornerSizePercent: Double = AppSettings.defaultCornerSizePercent,
        zoneRules: [SnapZone: ZoneRule] = AppSettings.defaultZoneRules()
    ) {
        self.schemaVersion = schemaVersion
        self.isSnappingEnabled = isSnappingEnabled
        self.showMenuBarIcon = showMenuBarIcon
        self.showPreviewOverlay = showPreviewOverlay
        self.restoreSizeOnUnsnap = restoreSizeOnUnsnap
        self.edgeThresholdPx = edgeThresholdPx
        self.cornerSizePercent = cornerSizePercent
        self.zoneRules = zoneRules
    }

    public static let `default` = AppSettings()

    public static func defaultZoneRules() -> [SnapZone: ZoneRule] {
        var rules: [SnapZone: ZoneRule] = [:]
        for zone in SnapZone.allCases {
            rules[zone] = ZoneRule.defaultRule(for: zone)
        }
        return rules
    }

    public func rule(for zone: SnapZone) -> ZoneRule {
        (zoneRules[zone] ?? ZoneRule.defaultRule(for: zone)).clamped()
    }

    public mutating func setRule(_ rule: ZoneRule, for zone: SnapZone) {
        zoneRules[zone] = rule.clamped()
    }

    public mutating func resetZone(_ zone: SnapZone) {
        zoneRules[zone] = ZoneRule.defaultRule(for: zone)
    }

    public mutating func resetAllZones() {
        zoneRules = Self.defaultZoneRules()
    }

    public func clamped() -> AppSettings {
        let safeEdge = edgeThresholdPx.isFinite ? edgeThresholdPx : Self.defaultEdgeThresholdPx
        let safeCorner = cornerSizePercent.isFinite ? cornerSizePercent : Self.defaultCornerSizePercent

        var normalizedRules: [SnapZone: ZoneRule] = [:]
        for zone in SnapZone.allCases {
            let existing = zoneRules[zone] ?? ZoneRule.defaultRule(for: zone)
            normalizedRules[zone] = existing.clamped()
        }

        return AppSettings(
            schemaVersion: Self.currentSchemaVersion,
            isSnappingEnabled: isSnappingEnabled,
            showMenuBarIcon: showMenuBarIcon,
            showPreviewOverlay: showPreviewOverlay,
            restoreSizeOnUnsnap: restoreSizeOnUnsnap,
            edgeThresholdPx: min(max(safeEdge, Self.minEdgeThresholdPx), Self.maxEdgeThresholdPx),
            cornerSizePercent: min(max(safeCorner, Self.minCornerSizePercent), Self.maxCornerSizePercent),
            zoneRules: normalizedRules
        )
    }
}
