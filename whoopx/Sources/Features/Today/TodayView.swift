import SwiftData
import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var bluetooth: BluetoothService
    @Query(sort: \Workout.start, order: .reverse) private var workouts: [Workout]

    private var todayMinutes: String? {
        let today = workouts.filter { Calendar.current.isDateInToday($0.start) }
        guard !today.isEmpty else { return nil }
        return today.reduce(0) { $0 + $1.duration }.minutesString
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "WhoopX", subtitle: Date.now.formatted(.dateTime.weekday(.wide).day().month()))
                heartPanel
                LazyVGrid(columns: columns, spacing: 12) {
                    ChannelPanel(channel: "CH2", title: "Steps", readout: nil, unit: "steps") {
                        FlatBaseline(label: "AWAITING").frame(height: 44)
                    }
                    ChannelPanel(channel: "CH3", title: "Sleep", readout: nil, unit: "h") {
                        FlatBaseline(label: "AWAITING").frame(height: 44)
                    }
                    ChannelPanel(
                        channel: "CH4", title: "Battery", readout: bluetooth.battery.map { "\($0)" }, unit: "%",
                        tint: .scopeAmber
                    ) {
                        BatteryGauge(level: bluetooth.battery).frame(height: 44)
                    }
                    ChannelPanel(
                        channel: "CH5", title: "Workout", readout: todayMinutes, unit: "min", tint: .scopeAmber
                    ) {
                        FlatBaseline(tint: .scopeAmber, label: todayMinutes == nil ? "IDLE" : "TODAY").frame(height: 44)
                    }
                }
            }
            .padding()
        }
        .background(Color.page.ignoresSafeArea())
    }

    private var heartPanel: some View {
        ChannelPanel(channel: "CH1", title: "Heart rate", readout: bluetooth.heartRate.map { "\($0)" }, unit: "bpm") {
            VStack(alignment: .leading, spacing: 8) {
                HeartTraceView(samples: bluetooth.heartHistory)
                    .frame(height: 150)
                Text(
                    bluetooth.isConnected
                        ? "Listening for heart-rate signal…"
                        : "Trace is idle. Connect your band in Device to start the sweep."
                )
                .font(.footnote)
                .foregroundStyle(Color.inkDim)
            }
        }
    }
}

private struct BatteryGauge: View {
    let level: Int?

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(
                        Color.scopeAmber.opacity(0.4),
                        style: StrokeStyle(lineWidth: 1, dash: level == nil ? [4, 4] : []))
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.scopeAmber)
                    .frame(width: max(0, (geo.size.width - 6) * CGFloat(level ?? 0) / 100))
                    .padding(3)
            }
            .frame(height: 22)
            .frame(maxHeight: .infinity)
        }
    }
}

#Preview {
    TodayView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}
