import Charts
import SwiftData
import SwiftUI

struct TrendsView: View {
    @Query private var workouts: [Workout]

    private var week: [(day: Date, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let minutes =
                workouts
                .filter { calendar.isDate($0.start, inSameDayAs: day) }
                .reduce(0) { $0 + $1.duration } / 60
            return (day, minutes)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Trends", subtitle: "Last 7 days")
                workoutChart
                ChannelPanel(channel: "CH1", title: "Resting heart rate", readout: nil, unit: "bpm") {
                    FlatBaseline(label: "NO HISTORY").frame(height: 70)
                }
                ChannelPanel(channel: "CH2", title: "Daily steps", readout: nil, unit: "avg") {
                    FlatBaseline(label: "NO HISTORY").frame(height: 70)
                }
                ChannelPanel(channel: "CH3", title: "Sleep", readout: nil, unit: "h avg") {
                    FlatBaseline(label: "NO HISTORY").frame(height: 70)
                }
            }
            .padding()
        }
        .background(Color.page.ignoresSafeArea())
    }

    private var workoutChart: some View {
        let total = week.reduce(0) { $0 + $1.minutes }
        return ChannelPanel(
            channel: "CH5", title: "Workout minutes", readout: total > 0 ? "\(Int(total))" : nil, unit: "min",
            tint: .scopeAmber
        ) {
            Chart(week, id: \.day) { entry in
                BarMark(x: .value("Day", entry.day, unit: .day), y: .value("Minutes", entry.minutes))
                    .foregroundStyle(Color.scopeAmber.gradient)
                    .cornerRadius(3)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow))
                        .font(.caption2.monospaced())
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisValueLabel().font(.caption2.monospaced())
                }
            }
            .chartPlotStyle { $0.background(GraticuleView(columns: 7, rows: 4)) }
            .frame(height: 160)
        }
    }
}

#Preview {
    TrendsView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}
