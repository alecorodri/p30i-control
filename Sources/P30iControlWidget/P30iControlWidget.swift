import WidgetKit
import SwiftUI
import P30iShared

@main
struct P30iControlWidgetBundle: WidgetBundle {
    var body: some Widget {
        P30iControlWidget()
    }
}

struct P30iControlWidget: Widget {
    let kind = "P30iControlWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DeviceStateProvider()) { entry in
            P30iControlWidgetView(entry: entry)
        }
        .configurationDisplayName("Soundcore Mac Control")
        .description("Batería y modo de cancelación de ruido.")
        .supportedFamilies([.systemSmall])
    }
}

struct DeviceStateEntry: TimelineEntry {
    let date: Date
    let state: DeviceState
}

struct DeviceStateProvider: TimelineProvider {
    func placeholder(in context: Context) -> DeviceStateEntry {
        DeviceStateEntry(date: Date(), state: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (DeviceStateEntry) -> Void) {
        completion(DeviceStateEntry(date: Date(), state: SharedStore.shared.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DeviceStateEntry>) -> Void) {
        let entry = DeviceStateEntry(date: Date(), state: SharedStore.shared.load())
        completion(Timeline(entries: [entry], policy: .never))
    }
}

struct P30iControlWidgetView: View {
    let entry: DeviceStateEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("P30i")
                .font(.headline)

            if entry.state.isConnected {
                Label(
                    "\(entry.state.leftBattery)/10 · \(entry.state.rightBattery)/10",
                    systemImage: "battery.75"
                )
                .font(.caption)

                Text(entry.state.soundModes.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("No conectado")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
    }
}

#Preview(as: .systemSmall) {
    P30iControlWidget()
} timeline: {
    DeviceStateEntry(date: .now, state: .placeholder)
}
