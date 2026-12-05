import Combine
import Foundation

@MainActor
public final class SettingsStore: ObservableObject {
    public static let defaultStorageKey = "com.macmagnet.app.settings.v1"

    @Published public private(set) var settings: AppSettings

    private let userDefaults: UserDefaults
    private let storageKey: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(
        userDefaults: UserDefaults = .standard,
        storageKey: String = SettingsStore.defaultStorageKey
    ) {
        self.userDefaults = userDefaults
        self.storageKey = storageKey
        self.settings = Self.load(from: userDefaults, key: storageKey, decoder: JSONDecoder())
    }

    public func update(_ transform: (inout AppSettings) -> Void) {
        var next = settings
        transform(&next)
        let clamped = next.clamped()
        guard clamped != settings else { return }
        settings = clamped
        persist(clamped)
    }

    public func replace(with newSettings: AppSettings) {
        let clamped = newSettings.clamped()
        settings = clamped
        persist(clamped)
    }

    public func resetZone(_ zone: SnapZone) {
        update { $0.resetZone(zone) }
    }

    public func resetAllZones() {
        update { $0.resetAllZones() }
    }

    public func reload() {
        settings = Self.load(from: userDefaults, key: storageKey, decoder: decoder)
    }

    private func persist(_ settings: AppSettings) {
        if let data = try? encoder.encode(settings) {
            userDefaults.set(data, forKey: storageKey)
        }
    }

    private static func load(
        from userDefaults: UserDefaults,
        key: String,
        decoder: JSONDecoder
    ) -> AppSettings {
        guard let data = userDefaults.data(forKey: key),
              let decoded = try? decoder.decode(AppSettings.self, from: data) else {
            return .default
        }
        return decoded.clamped()
    }
}
