import SwiftUI
import P30iShared

struct ContentView: View {
    @EnvironmentObject private var deviceState: DeviceStateStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Soundcore P30i")
                .font(.headline)

            if deviceState.state.isConnected {
                Label(
                    "\(deviceState.state.leftBattery)% / \(deviceState.state.rightBattery)%",
                    systemImage: "battery.75"
                )

                Picker("Modo ANC", selection: $deviceState.state.ancMode) {
                    ForEach(ANCMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.inline)
            } else {
                Text("No conectado")
                    .foregroundStyle(.secondary)
            }

            Divider()

            Button("Salir") {
                NSApplication.shared.terminate(nil)
            }
        }
        .padding()
        .frame(width: 240)
    }
}
