
import Charts
import SwiftData
import SwiftUI

struct TrendsView: View {
    @Query private var workouts: [Workout]

    private var week: [(day: Date, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        return (0..<7).reversed().compactMap { offset in
            guard let day = calendar.date(
                byAdding: .day,
                value: -offset,
                to: today
            ) else { return nil }

            let minutes = workouts
                .filter {
                    calendar.isDate($0.start, inSameDayAs: day)
                }
                .reduce(0) { $0 + $1.duration } / 60

            return (day, minutes)
        }
    }

    private var totalMinutes: Double {
        week.reduce(0) { $0 + $1.minutes }
    }

    private var activeDays: Int {
        week.filter { $0.minutes > 0 }.count
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                summaryCards
                workoutChart
                unavailableMetrics
            }
            .padding(20)
        }
        .background(Color.page.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TRENDS")
                .font(.system(size: 26, weight: .black))
                .tracking(3)

            Text("Your weekly activity overview")
                .font(.subheadline)
                .foregroundStyle(Color.inkDim)
        }
    }

    private var summaryCards: some View {
        HStack(spacing: 12) {
            summaryCard(
                title: "WORKOUT TIME",
                value: "\(Int(totalMinutes))",
                unit: "MIN",
                icon: "timer"
            )

            summaryCard(
                title: "ACTIVE DAYS",
                value: "\(activeDays)",
                unit: "OF 7",
                icon: "calendar"
            )
        }
    }

    private func summaryCard(
        title: String,
        value: String,
        unit: String,
        icon: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon)
                .foregroundStyle(Color.scopeTeal)

            Text(title)
                .font(.system(size: 10, weight: .bold))
                .tracking(1)
                .foregroundStyle(Color.inkDim)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 29, weight: .bold))

                Text(unit)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.inkDim)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var workoutChart: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 5) {
                Text("WORKOUT ACTIVITY")
                    .font(.system(size: 13, weight: .bold))
                    .tracking(2)

                Text("Last 7 days · Minutes")
                    .font(.footnote)
                    .foregroundStyle(Color.inkDim)
            }

            Chart(week, id: \.day) { entry in
                BarMark(
                    x: .value("Day", entry.day, unit: .day),
                    y: .value("Minutes", entry.minutes)
                )
                .foregroundStyle(Color.scopeTeal.gradient)
                .cornerRadius(5)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.narrow))
                        .font(.caption2)
                }
            }
            .chartYAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.caption2)
                }
            }
            .chartPlotStyle {
                $0.background(
                    GraticuleView(columns: 7, rows: 4)
                )
            }
            .frame(height: 190)
        }
        .padding(18)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var unavailableMetrics: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("HEALTH TRENDS")
                .font(.system(size: 13, weight: .bold))
                .tracking(2)

            unavailableRow("Resting heart rate", unit: "BPM")
            unavailableRow("Heart rate variability", unit: "MS")
            unavailableRow("Daily steps", unit: "STEPS")
            unavailableRow("Sleep duration", unit: "HOURS")
        }
        .padding(18)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func unavailableRow(
        _ title: String,
        unit: String
    ) -> some View {
        HStack {
            Text(title)
                .font(.subheadline)

            Spacer()

            Text("-- \(unit)")
                .font(.caption.weight(.bold))
                .foregroundStyle(Color.inkDim)
        }
        .padding(.vertical, 8)
    }
}

#Preview {
    TrendsView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}

