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
                    "\(deviceState.state.leftBattery)/10 · \(deviceState.state.rightBattery)/10",
                    systemImage: "battery.75"
                )

                let soundModes = deviceState.state.soundModes

                Picker("Modo", selection: ambientModeBinding) {
                    ForEach(AmbientMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.inline)

                if soundModes.ambientMode == .noiseCanceling {
                    Picker("Automatización ANC", selection: automationBinding) {
                        ForEach(NoiseCancelingAutomation.allCases, id: \.self) { mode in
                            Text(mode.displayName).tag(mode)
                        }
                    }
                    .pickerStyle(.inline)

                    switch soundModes.automation {
                    case .manual:
                        Stepper(
                            "Nivel manual: \(soundModes.manualLevel)/5",
                            value: manualLevelBinding, in: 1...5
                        )
                    case .adaptive:
                        Text("Nivel adaptativo: \(soundModes.adaptiveLevel)/5")
                            .foregroundStyle(.secondary)
                    case .multiScene:
                        Picker("Escena", selection: multiSceneBinding) {
                            ForEach(MultiSceneANC.allCases, id: \.self) { scene in
                                Text(scene.displayName).tag(scene)
                            }
                        }
                        .pickerStyle(.inline)
                    }
                }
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
        .frame(width: 260)
    }

    private var ambientModeBinding: Binding<AmbientMode> {
        Binding(
            get: { deviceState.state.soundModes.ambientMode },
            set: {
                var modes = deviceState.state.soundModes
                modes.ambientMode = $0
                deviceState.setSoundModes(modes)
            }
        )
    }

    private var automationBinding: Binding<NoiseCancelingAutomation> {
        Binding(
            get: { deviceState.state.soundModes.automation },
            set: {
                var modes = deviceState.state.soundModes
                modes.automation = $0
                deviceState.setSoundModes(modes)
            }
        )
    }

    private var manualLevelBinding: Binding<Int> {
        Binding(
            get: { Int(deviceState.state.soundModes.manualLevel) },
            set: {
                var modes = deviceState.state.soundModes
                modes.manualLevel = UInt8($0)
                deviceState.setSoundModes(modes)
            }
        )
    }

    private var multiSceneBinding: Binding<MultiSceneANC> {
        Binding(
            get: { deviceState.state.soundModes.multiScene },
            set: {
                var modes = deviceState.state.soundModes
                modes.multiScene = $0
                deviceState.setSoundModes(modes)
            }
        )
    }
}
