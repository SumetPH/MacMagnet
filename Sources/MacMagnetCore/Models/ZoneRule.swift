import Foundation

public struct ZoneRule: Codable, Equatable, Hashable, Sendable {
    public var enabled: Bool
    public var anchor: AnchorPoint
    public var width: DimensionValue
    public var height: DimensionValue
    public var offsetX: DimensionValue
    public var offsetY: DimensionValue

    public init(
        enabled: Bool = true,
        anchor: AnchorPoint,
        width: DimensionValue,
        height: DimensionValue,
        offsetX: DimensionValue = .pixels(0),
        offsetY: DimensionValue = .pixels(0)
    ) {
        self.enabled = enabled
        self.anchor = anchor
        self.width = width
        self.height = height
        self.offsetX = offsetX
        self.offsetY = offsetY
    }

    public func clamped() -> ZoneRule {
        ZoneRule(
            enabled: enabled,
            anchor: anchor,
            width: width.clampedForSize(),
            height: height.clampedForSize(),
            offsetX: offsetX.clampedForOffset(),
            offsetY: offsetY.clampedForOffset()
        )
    }

    public static func defaultRule(for zone: SnapZone) -> ZoneRule {
        switch zone {
        case .left:
            return ZoneRule(
                enabled: true,
                anchor: .topLeft,
                width: .percent(50),
                height: .percent(100)
            )
        case .right:
            return ZoneRule(
                enabled: true,
                anchor: .topRight,
                width: .percent(50),
                height: .percent(100)
            )
        case .top:
            return ZoneRule(
                enabled: true,
                anchor: .topLeft,
                width: .percent(100),
                height: .percent(100)
            )
        case .bottom:
            return ZoneRule(
                enabled: true,
                anchor: .bottomLeft,
                width: .percent(100),
                height: .percent(50)
            )
        case .topLeft:
            return ZoneRule(
                enabled: true,
                anchor: .topLeft,
                width: .percent(50),
                height: .percent(50)
            )
        case .topRight:
            return ZoneRule(
                enabled: true,
                anchor: .topRight,
                width: .percent(50),
                height: .percent(50)
            )
        case .bottomLeft:
            return ZoneRule(
                enabled: true,
                anchor: .bottomLeft,
                width: .percent(50),
                height: .percent(50)
            )
        case .bottomRight:
            return ZoneRule(
                enabled: true,
                anchor: .bottomRight,
                width: .percent(50),
                height: .percent(50)
            )
        }
    }
}
