import Foundation
import WidgetKit

public final class SharedStore: @unchecked Sendable {
    public static let shared = SharedStore()

    /// On macOS, App Group identifiers for *non-sandboxed* apps must carry the
    /// team ID prefix. Both targets in this project are non-sandboxed, so the
    /// entitlements use this same prefixed form.
    private let appGroupID = "HBD65WR3QH.group.com.aleco.p30icontrol"
    private let key = "deviceState"

    private var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    public func save(_ state: DeviceState) {
        guard let data = try? JSONEncoder().encode(state) else { return }
        defaults?.set(data, forKey: key)
        WidgetCenter.shared.reloadAllTimelines()
    }

    public func load() -> DeviceState {
        guard let data = defaults?.data(forKey: key),
              let state = try? JSONDecoder().decode(DeviceState.self, from: data)
        else {
            return .placeholder
        }
        return state
    }
}
