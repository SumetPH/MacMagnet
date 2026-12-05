import Foundation

public enum DimensionUnit: String, CaseIterable, Codable, Sendable, Identifiable {
    case percent
    case pixels

    public var id: String { rawValue }

    public var symbol: String {
        switch self {
        case .percent: "%"
        case .pixels: "px"
        }
    }
}

public struct DimensionValue: Codable, Equatable, Hashable, Sendable {
    public static let minPercentSize: Double = 5
    public static let maxPercentSize: Double = 100
    public static let minPixelSize: Double = 100
    public static let maxPixelSize: Double = 10000

    public static let minPercentOffset: Double = -100
    public static let maxPercentOffset: Double = 100
    public static let minPixelOffset: Double = -10000
    public static let maxPixelOffset: Double = 10000

    public var value: Double
    public var unit: DimensionUnit

    public init(value: Double, unit: DimensionUnit) {
        self.value = value
        self.unit = unit
    }

    public static func percent(_ value: Double) -> DimensionValue {
        DimensionValue(value: value, unit: .percent)
    }

    public static func pixels(_ value: Double) -> DimensionValue {
        DimensionValue(value: value, unit: .pixels)
    }

    public func resolved(relativeTo referenceLength: Double) -> Double {
        let safeValue = value.isFinite ? value : 0
        switch unit {
        case .percent:
            return (safeValue / 100.0) * referenceLength
        case .pixels:
            return safeValue
        }
    }

    public func clampedForSize() -> DimensionValue {
        let fallback = unit == .percent ? 50.0 : 600.0
        let finite = value.isFinite ? value : fallback
        let clamped: Double
        switch unit {
        case .percent:
            clamped = min(max(finite, Self.minPercentSize), Self.maxPercentSize)
        case .pixels:
            clamped = min(max(finite, Self.minPixelSize), Self.maxPixelSize)
        }
        return DimensionValue(value: clamped, unit: unit)
    }

    public func clampedForOffset() -> DimensionValue {
        let finite = value.isFinite ? value : 0
        let clamped: Double
        switch unit {
        case .percent:
            clamped = min(max(finite, Self.minPercentOffset), Self.maxPercentOffset)
        case .pixels:
            clamped = min(max(finite, Self.minPixelOffset), Self.maxPixelOffset)
        }
        return DimensionValue(value: clamped, unit: unit)
    }
}
