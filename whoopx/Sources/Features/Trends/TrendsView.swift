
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

    private var averageMinutes: Int {
        activeDays == 0 ? 0 : Int(totalMinutes / Double(activeDays))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                weeklyOverview
                summaryCards
                workoutChart
                consistencyCard
                healthTrends
            }
            .padding(20)
            .padding(.bottom, 24)
        }
        .background(Color.page.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("WHOOPX")
                        .font(.system(size: 11, weight: .black))
                        .tracking(3)
                        .foregroundStyle(Color.scopeTeal)

                    Text("Your Trends")
                        .font(.system(size: 29, weight: .black))
                }

                Spacer()

                Image(systemName: "chart.xyaxis.line")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Color.scopeTeal)
                    .frame(width: 48, height: 48)
                    .background(Color.scopeTeal.opacity(0.12))
                    .clipShape(Circle())
            }

            Text("Understand your activity and progress.")
                .font(.subheadline)
                .foregroundStyle(Color.inkDim)
        }
    }

    private var weeklyOverview: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("THIS WEEK")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(Color.inkDim)

                    Text("\(activeDays) active days")
                        .font(.system(size: 23, weight: .bold))
                }

                Spacer()

                Image(systemName: "flame.fill")
                    .font(.system(size: 25))
                    .foregroundStyle(Color.scopeTeal)
            }

            HStack(spacing: 5) {
                ForEach(week, id: \.day) { entry in
                    VStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 5)
                            .fill(
                                entry.minutes > 0
                                ? Color.scopeTeal
                                : Color.white.opacity(0.09)
                            )
                            .frame(height: 9)

                        Text(entry.day, format: .dateTime.weekday(.narrow))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.inkDim)
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            Text("Your activity across the last seven days")
                .font(.caption)
                .foregroundStyle(Color.inkDim)
        }
        .padding(18)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 20))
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
                title: "DAILY AVERAGE",
                value: "\(averageMinutes)",
                unit: "MIN",
                icon: "chart.bar"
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
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.scopeTeal)

            Text(title)
                .font(.system(size: 10, weight: .bold))
                .tracking(1)
                .foregroundStyle(Color.inkDim)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 29, weight: .bold))
                    .contentTransition(.numericText())

                Text(unit)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.inkDim)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.045))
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
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var consistencyCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("WEEKLY CONSISTENCY")
                    .font(.system(size: 12, weight: .bold))
                    .tracking(1.5)

                Spacer()

                Image(systemName: "calendar.badge.check")
                    .foregroundStyle(Color.scopeTeal)
            }

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("\(activeDays)")
                    .font(.system(size: 34, weight: .bold))

                Text("of 7 days active")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkDim)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))

                    Capsule()
                        .fill(Color.scopeTeal.gradient)
                        .frame(
                            width: geometry.size.width
                                * CGFloat(activeDays) / 7
                        )
                }
            }
            .frame(height: 9)

            Text("Based on your saved workouts.")
                .font(.caption)
                .foregroundStyle(Color.inkDim)
        }
        .padding(18)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var healthTrends: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text("HEALTH TRENDS")
                    .font(.system(size: 13, weight: .bold))
                    .tracking(2)

                Text("Your sensor-based health metrics")
                    .font(.footnote)
                    .foregroundStyle(Color.inkDim)
            }

            healthRow(
                title: "Resting heart rate",
                subtitle: "BPM",
                icon: "heart"
            )

            healthRow(
                title: "Heart rate variability",
                subtitle: "MS",
                icon: "waveform.path.ecg"
            )

            healthRow(
                title: "Daily steps",
                subtitle: "STEPS",
                icon: "figure.walk"
            )

            healthRow(
                title: "Sleep duration",
                subtitle: "HOURS",
                icon: "moon.zzz"
            )

            healthRow(
                title: "Recovery",
                subtitle: "%",
                icon: "battery.100"
            )

            Text("Health readings will appear when WhoopX can decode them from your band.")
                .font(.caption)
                .foregroundStyle(Color.inkDim)
                .padding(.top, 3)
        }
        .padding(18)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private func healthRow(
        title: String,
        subtitle: String,
        icon: String
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Color.scopeTeal)
                .frame(width: 35, height: 35)
                .background(Color.scopeTeal.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 10))

            Text(title)
                .font(.subheadline.weight(.medium))

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text("--")
                    .font(.system(size: 17, weight: .bold))

                Text(subtitle)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.inkDim)
            }
        }
        .padding(.vertical, 5)
    }
}

#Preview {
    TrendsView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}

