import Combine
import P30iShared

@MainActor
final class DeviceStateStore: ObservableObject {
    @Published var state: DeviceState = SharedStore.shared.load() {
        didSet { SharedStore.shared.save(state) }
    }
}
