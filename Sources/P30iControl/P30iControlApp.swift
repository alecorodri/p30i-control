import SwiftUI

@main
struct P30iControlApp: App {
    @StateObject private var deviceState = DeviceStateStore(bluetooth: BluetoothManager())

    var body: some Scene {
        MenuBarExtra("P30i Control", systemImage: "airpodspro.chargingcase.wireless.fill") {
            ContentView()
                .environmentObject(deviceState)
        }
        .menuBarExtraStyle(.window)
    }
}
