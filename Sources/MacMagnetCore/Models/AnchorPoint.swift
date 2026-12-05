import Foundation

public typealias SnapAnchor = AnchorPoint

public enum AnchorPoint: String, CaseIterable, Codable, Sendable, Identifiable {
    case topLeft
    case topCenter
    case topRight
    case centerLeft
    case center
    case centerRight
    case bottomLeft
    case bottomCenter
    case bottomRight

    public var id: String { rawValue }

    public enum Horizontal: Sendable {
        case left
        case center
        case right
    }

    public enum Vertical: Sendable {
        case top
        case center
        case bottom
    }

    public var horizontal: Horizontal {
        switch self {
        case .topLeft, .centerLeft, .bottomLeft: .left
        case .topCenter, .center, .bottomCenter: .center
        case .topRight, .centerRight, .bottomRight: .right
        }
    }

    public var vertical: Vertical {
        switch self {
        case .topLeft, .topCenter, .topRight: .top
        case .centerLeft, .center, .centerRight: .center
        case .bottomLeft, .bottomCenter, .bottomRight: .bottom
        }
    }

    public var displayName: String {
        switch self {
        case .topLeft: "Top Left"
        case .topCenter: "Top Center"
        case .topRight: "Top Right"
        case .centerLeft: "Center Left"
        case .center: "Center"
        case .centerRight: "Center Right"
        case .bottomLeft: "Bottom Left"
        case .bottomCenter: "Bottom Center"
        case .bottomRight: "Bottom Right"
        }
    }
}
