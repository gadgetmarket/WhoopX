
import SwiftData
import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var bluetooth: BluetoothService
    @Query(sort: \Workout.start, order: .reverse)
    private var workouts: [Workout]

    private var todayWorkouts: [Workout] {
        workouts.filter { Calendar.current.isDateInToday($0.start) }
    }

    private var todayMinutes: String? {
        guard !todayWorkouts.isEmpty else { return nil }
        return todayWorkouts.reduce(0) { $0 + $1.duration }.minutesString
    }

    private var batteryText: String {
        bluetooth.battery.map { "\($0)%" } ?? "--"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {

                header

                recoveryCard

                HStack(spacing: 12) {
                    metricCard(
                        title: "STRAIN",
                        value: "--",
                        unit: "TODAY",
                        symbol: "figure.run"
                    )

                    metricCard(
                        title: "SLEEP",
                        value: "--",
                        unit: "HOURS",
                        symbol: "moon.fill"
                    )
                }

                heartRateCard

                HStack(spacing: 12) {
                    metricCard(
                        title: "STEPS",
                        value: "--",
                        unit: "STEPS",
                        symbol: "figure.walk"
                    )

                    metricCard(
                        title: "BATTERY",
                        value: batteryText,
                        unit: "BAND",
                        symbol: "battery.75"
                    )
                }

                workoutCard
            }
            .padding(20)
        }
        .background(Color.page.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month()).uppercased())
                .font(.caption.bold())
                .tracking(3)
                .foregroundStyle(Color.inkDim)

            HStack {
                Text("WhoopX")
                    .font(.system(size: 34, weight: .bold))

                Spacer()

                HStack(spacing: 6) {
                    Circle()
                        .fill(bluetooth.isConnected ? Color.scopeTeal : Color.gray)
                        .frame(width: 8, height: 8)

                    Text(bluetooth.isConnected ? "CONNECTED" : "DISCONNECTED")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1)
                }
                .foregroundStyle(Color.inkDim)
            }
        }
    }

    private var recoveryCard: some View {
        VStack(spacing: 18) {
            HStack {
                Text("RECOVERY")
                    .font(.caption.bold())
                    .tracking(3)

                Spacer()

                Text("TODAY")
                    .font(.caption.bold())
                    .foregroundStyle(Color.inkDim)
            }

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.09), lineWidth: 17)

                Circle()
                    .trim(from: 0, to: 0.72)
                    .stroke(
                        Color.scopeTeal.opacity(0.25),
                        style: StrokeStyle(lineWidth: 17, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                VStack(spacing: 5) {
                    Text("--")
                        .font(.system(size: 58, weight: .bold))

                    Text("NOT AVAILABLE")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(Color.inkDim)
                }
            }
            .frame(width: 190, height: 190)

            Text("Recovery will appear when your band data is supported.")
                .font(.footnote)
                .foregroundStyle(Color.inkDim)
                .multilineTextAlignment(.center)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func metricCard(
        title: String,
        value: String,
        unit: String,
        symbol: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Color.scopeTeal)

            Text(title)
                .font(.caption.bold())
                .tracking(2)
                .foregroundStyle(Color.inkDim)

            Text(value)
                .font(.system(size: 27, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(unit)
                .font(.caption.bold())
                .foregroundStyle(Color.inkDim)
        }
        .frame(maxWidth: .infinity, minHeight: 125, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var heartRateCard: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("HEART RATE")
                    .font(.caption.bold())
                    .tracking(2)

                Spacer()

                Image(systemName: "heart.fill")
                    .foregroundStyle(.orange)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(bluetooth.heartRate.map { "\($0)" } ?? "--")
                    .font(.system(size: 42, weight: .bold))

                Text("BPM")
                    .font(.caption.bold())
                    .foregroundStyle(Color.inkDim)
            }

            HeartTraceView(samples: bluetooth.heartHistory)
                .frame(height: 110)

            Text(bluetooth.heartRate == nil
                 ? "Waiting for heart-rate data from your band"
                 : "Live heart-rate reading")
                .font(.footnote)
                .foregroundStyle(Color.inkDim)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var workoutCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("ACTIVITY")
                .font(.caption.bold())
                .tracking(2)

            HStack {
                Label("Workout time", systemImage: "timer")
                    .foregroundStyle(Color.inkDim)

                Spacer()

                Text(todayMinutes.map { "\($0) min" } ?? "--")
                    .fontWeight(.bold)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

#Preview {
    TodayView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}
