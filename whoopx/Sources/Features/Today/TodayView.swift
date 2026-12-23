
import SwiftData
import SwiftUI

struct TodayView: View {
    @EnvironmentObject private var bluetooth: BluetoothService

    @Query(sort: \Workout.start, order: .reverse)
    private var workouts: [Workout]

    private var todayWorkouts: [Workout] {
        workouts.filter {
            Calendar.current.isDateInToday($0.start)
        }
    }

    private var todayMinutes: String? {
        guard !todayWorkouts.isEmpty else { return nil }
        return todayWorkouts.reduce(0) {
            $0 + $1.duration
        }.minutesString
    }

    private var batteryText: String {
        bluetooth.battery.map { "\($0)%" } ?? "--"
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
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
                        symbol: "moon.stars.fill"
                    )
                }

                heartRateCard

                HStack(spacing: 12) {
                    metricCard(
                        title: "STEPS",
                        value: "--",
                        unit: "TODAY",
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

                footer
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 30)
        }
        .background(Color.page.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(
                        Date.now.formatted(
                            .dateTime.weekday(.wide).day().month()
                        ).uppercased()
                    )
                    .font(.system(size: 10, weight: .bold))
                    .tracking(2)
                    .foregroundStyle(Color.inkDim)

                    Text("WhoopX")
                        .font(.system(size: 34, weight: .bold))
                        .tracking(-1)
                        .foregroundStyle(.white)
                }

                Spacer()

                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color.scopeTeal)
                    .frame(width: 52, height: 52)
                    .background(Color.scopeTeal.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 17))
            }

            HStack(spacing: 8) {
                Circle()
                    .fill(
                        bluetooth.isConnected
                        ? Color.scopeTeal
                        : Color.gray
                    )
                    .frame(width: 8, height: 8)

                Text(
                    bluetooth.isConnected
                    ? "BAND CONNECTED"
                    : "BAND DISCONNECTED"
                )
                .font(.system(size: 10, weight: .bold))
                .tracking(1.5)

                Spacer()

                Text("LIVE STATUS")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(Color.inkDim)
            }
            .foregroundStyle(
                bluetooth.isConnected ? Color.scopeTeal : Color.inkDim
            )
            .padding(.horizontal, 13)
            .padding(.vertical, 11)
            .background(Color.white.opacity(0.045))
            .clipShape(Capsule())
        }
    }

    private var recoveryCard: some View {
        VStack(spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("RECOVERY")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)

                    Text("YOUR DAILY READINESS")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(Color.inkDim)
                }

                Spacer()

                Image(systemName: "info.circle")
                    .foregroundStyle(Color.inkDim)
            }

            ZStack {
                Circle()
                    .stroke(
                        Color.white.opacity(0.07),
                        lineWidth: 15
                    )

                Circle()
                    .stroke(
                        Color.scopeTeal.opacity(0.12),
                        style: StrokeStyle(
                            lineWidth: 15,
                            lineCap: .round
                        )
                    )
                    .padding(8)

                VStack(spacing: 7) {
                    Text("--")
                        .font(.system(size: 62, weight: .bold))
                        .tracking(-3)

                    Text("NOT AVAILABLE")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(Color.inkDim)
                }
            }
            .frame(width: 190, height: 190)

            Text(
                "Your recovery score will appear once compatible band data is available."
            )
            .font(.system(size: 12))
            .foregroundStyle(Color.inkDim)
            .multilineTextAlignment(.center)
            .lineSpacing(3)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: [
                    Color.scopeTeal.opacity(0.10),
                    Color.white.opacity(0.035)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 26))
        .overlay {
            RoundedRectangle(cornerRadius: 26)
                .stroke(Color.white.opacity(0.07), lineWidth: 1)
        }
    }

    private func metricCard(
        title: String,
        value: String,
        unit: String,
        symbol: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Image(systemName: symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Color.scopeTeal)

                Spacer()

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.inkDim)
            }

            Text(title)
                .font(.system(size: 10, weight: .bold))
                .tracking(2)
                .foregroundStyle(Color.inkDim)

            Text(value)
                .font(.system(size: 30, weight: .bold))
                .tracking(-1)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(unit)
                .font(.system(size: 9, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(Color.inkDim)
        }
        .frame(maxWidth: .infinity, minHeight: 128, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 21))
        .overlay {
            RoundedRectangle(cornerRadius: 21)
                .stroke(Color.white.opacity(0.055), lineWidth: 1)
        }
    }

    private var heartRateCard: some View {
        VStack(alignment: .leading, spacing: 17) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("HEART RATE")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)

                    Text("LIVE HEART MONITOR")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(Color.inkDim)
                }

                Spacer()

                Image(systemName: "heart.fill")
                    .font(.system(size: 19))
                    .foregroundStyle(.orange)
            }

            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(
                    bluetooth.heartRate.map { "\($0)" } ?? "--"
                )
                .font(.system(size: 48, weight: .bold))
                .tracking(-2)

                Text("BPM")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.inkDim)
            }

            HeartTraceView(samples: bluetooth.heartHistory)
                .frame(height: 100)

            HStack(spacing: 7) {
                Circle()
                    .fill(
                        bluetooth.heartRate == nil
                        ? Color.gray
                        : Color.scopeTeal
                    )
                    .frame(width: 7, height: 7)

                Text(
                    bluetooth.heartRate == nil
                    ? "WAITING FOR HEART RATE DATA"
                    : "LIVE HEART RATE"
                )
                .font(.system(size: 9, weight: .bold))
                .tracking(1)
                .foregroundStyle(Color.inkDim)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 23))
        .overlay {
            RoundedRectangle(cornerRadius: 23)
                .stroke(Color.white.opacity(0.055), lineWidth: 1)
        }
    }

    private var workoutCard: some View {
        VStack(alignment: .leading, spacing: 17) {
            HStack {
                Text("TODAY'S ACTIVITY")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(2)

                Spacer()

                Image(systemName: "figure.run")
                    .foregroundStyle(Color.scopeTeal)
            }

            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)

            HStack {
                Label(
                    "Workout time",
                    systemImage: "timer"
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.inkDim)

                Spacer()

                Text(todayMinutes.map { "\($0) min" } ?? "--")
                    .font(.system(size: 17, weight: .bold))
            }

            HStack {
                Label(
                    "Recorded workouts",
                    systemImage: "figure.cooldown"
                )
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.inkDim)

                Spacer()

                Text("\(todayWorkouts.count)")
                    .font(.system(size: 17, weight: .bold))
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 23))
        .overlay {
            RoundedRectangle(cornerRadius: 23)
                .stroke(Color.white.opacity(0.055), lineWidth: 1)
        }
    }

    private var footer: some View {
        HStack {
            Image(systemName: "waveform.path")
                .foregroundStyle(Color.scopeTeal)

            Text("WHOOPX HEALTH MONITOR")
                .tracking(1.5)
                .foregroundStyle(Color.inkDim)
        }
        .font(.system(size: 9, weight: .bold))
        .frame(maxWidth: .infinity)
        .padding(.top, 5)
    }
}

#Preview {
    TodayView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}
