
import SwiftData
import SwiftUI

struct WorkoutsView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var bluetooth: BluetoothService

    @Query(sort: \Workout.start, order: .reverse)
    private var workouts: [Workout]

    @AppStorage("activeWorkoutStart")
    private var activeStart: Double = 0

    @AppStorage("activeWorkoutKind")
    private var activeKind = "Run"

    private var isActive: Bool {
        activeStart > 0
    }

    private var todayWorkouts: [Workout] {
        workouts.filter {
            Calendar.current.isDateInToday($0.start)
        }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 23) {
                header
                strainCard
                sessionPanel
                heartRateCard
                workoutHistory
                footer
            }
            .padding(18)
            .padding(.bottom, 25)
        }
        .background(Color.page.ignoresSafeArea())
        .sensoryFeedback(.impact, trigger: isActive)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("ACTIVITY")
                .font(.system(size: 10, weight: .bold))
                .tracking(3)
                .foregroundStyle(Color.scopeTeal)

            Text("Strain")
                .font(.system(size: 34, weight: .bold))
                .tracking(-1)

            HStack {
                Text("YOUR DAILY ACTIVITY")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.inkDim)

                Spacer()

                Text("\(todayWorkouts.count) WORKOUTS TODAY")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(Color.scopeTeal)
            }
            .padding(.top, 4)
        }
    }

    private var strainCard: some View {
        VStack(spacing: 19) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("DAILY STRAIN")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)

                    Text("YOUR ACTIVITY LOAD")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(Color.inkDim)
                }

                Spacer()

                Image(systemName: "figure.run")
                    .font(.system(size: 19))
                    .foregroundStyle(Color.scopeTeal)
            }

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.07), lineWidth: 15)

                Circle()
                    .stroke(
                        Color.scopeTeal.opacity(0.13),
                        style: StrokeStyle(
                            lineWidth: 15,
                            lineCap: .round
                        )
                    )
                    .padding(8)

                VStack(spacing: 6) {
                    Text("--")
                        .font(.system(size: 58, weight: .bold))
                        .tracking(-2)

                    Text("NOT AVAILABLE")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(Color.inkDim)
                }
            }
            .frame(width: 185, height: 185)

            Text("Your strain score will appear when compatible heart-rate and activity data are available.")
                .font(.system(size: 12))
                .foregroundStyle(Color.inkDim)
                .multilineTextAlignment(.center)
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
        .clipShape(RoundedRectangle(cornerRadius: 25))
        .overlay {
            RoundedRectangle(cornerRadius: 25)
                .stroke(Color.white.opacity(0.06), lineWidth: 1)
        }
    }

    private var sessionPanel: some View {
        VStack(spacing: 21) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("WORKOUT SESSION")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)

                    Text("TRACK YOUR TRAINING")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(Color.inkDim)
                }

                Spacer()

                Image(systemName: "stopwatch")
                    .font(.system(size: 20))
                    .foregroundStyle(Color.scopeTeal)
            }

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.07), lineWidth: 12)

                Circle()
                    .trim(from: 0, to: isActive ? 0.7 : 0.04)
                    .stroke(
                        Color.scopeTeal,
                        style: StrokeStyle(
                            lineWidth: 12,
                            lineCap: .round
                        )
                    )
                    .rotationEffect(.degrees(-90))

                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    let elapsed = isActive
                        ? max(
                            0,
                            timeline.date.timeIntervalSince1970 - activeStart
                        )
                        : 0

                    VStack(spacing: 7) {
                        Text(elapsed.clockString)
                            .font(
                                .system(
                                    size: 32,
                                    weight: .bold,
                                    design: .monospaced
                                )
                            )
                            .monospacedDigit()

                        Text(isActive ? "IN PROGRESS" : "READY")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(2)
                            .foregroundStyle(
                                isActive ? Color.scopeTeal : Color.inkDim
                            )
                    }
                }
            }
            .frame(width: 175, height: 175)

            VStack(alignment: .leading, spacing: 10) {
                Text("CHOOSE ACTIVITY")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(Color.inkDim)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) {
                        ForEach(Workout.kinds, id: \.self) { kind in
                            Button {
                                activeKind = kind
                            } label: {
                                Text(kind)
                                    .font(.system(size: 12, weight: .semibold))
                                    .padding(.horizontal, 15)
                                    .padding(.vertical, 10)
                                    .foregroundStyle(
                                        activeKind == kind
                                        ? Color.page
                                        : Color.ink
                                    )
                                    .background(
                                        Capsule().fill(
                                            activeKind == kind
                                            ? Color.scopeTeal
                                            : Color.white.opacity(0.07)
                                        )
                                    )
                            }
                            .buttonStyle(.plain)
                            .disabled(isActive)
                        }
                    }
                }
            }

            Button(action: toggle) {
                HStack(spacing: 9) {
                    Image(
                        systemName: isActive
                        ? "stop.fill"
                        : "play.fill"
                    )

                    Text(
                        isActive
                        ? "FINISH WORKOUT"
                        : "START WORKOUT"
                    )
                    .tracking(1)
                }
                .font(.system(size: 13, weight: .bold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .foregroundStyle(Color.page)
                .background(
                    Capsule().fill(
                        isActive ? Color.scopeAmber : Color.scopeTeal
                    )
                )
            }
            .buttonStyle(.plain)
        }
        .padding(21)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .stroke(Color.white.opacity(0.055), lineWidth: 1)
        }
    }

    private var heartRateCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("HEART RATE")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)

                    Text("LIVE MONITOR")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(Color.inkDim)
                }

                Spacer()

                Image(systemName: "heart.fill")
                    .font(.system(size: 19))
                    .foregroundStyle(Color.scopeAmber)
            }

            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(
                    bluetooth.heartRate.map { "\($0)" } ?? "--"
                )
                .font(.system(size: 43, weight: .bold))
                .tracking(-2)

                Text("BPM")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Color.inkDim)
            }

            HeartTraceView(samples: bluetooth.heartHistory)
                .frame(height: 85)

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
                    ? "WAITING FOR BAND DATA"
                    : "LIVE HEART RATE"
                )
                .font(.system(size: 9, weight: .bold))
                .tracking(1)
                .foregroundStyle(Color.inkDim)
            }
        }
        .padding(20)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }

    private var workoutHistory: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("WORKOUT HISTORY")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)

                    Text("YOUR RECENT SESSIONS")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(Color.inkDim)
                }

                Spacer()

                Image(systemName: "clock.arrow.circlepath")
                    .foregroundStyle(Color.scopeTeal)
            }

            if workouts.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "figure.run")
                        .font(.system(size: 25))
                        .foregroundStyle(Color.scopeTeal)

                    Text("No workouts yet")
                        .font(.system(size: 14, weight: .semibold))

                    Text("Start your first session to build your activity history.")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.inkDim)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(23)
                .background(Color.white.opacity(0.035))
                .clipShape(RoundedRectangle(cornerRadius: 17))
            } else {
                ForEach(workouts) { workout in
                    WorkoutRow(workout: workout)
                        .contextMenu {
                            Button(
                                "Delete",
                                systemImage: "trash",
                                role: .destructive
                            ) {
                                context.delete(workout)
                            }
                        }
                }
            }
        }
        .padding(19)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }

    private var footer: some View {
        HStack {
            Image(systemName: "waveform.path")
                .foregroundStyle(Color.scopeTeal)

            Text("WHOOPX ACTIVITY MONITOR")
                .tracking(1.5)
                .foregroundStyle(Color.inkDim)
        }
        .font(.system(size: 9, weight: .bold))
        .frame(maxWidth: .infinity)
        .padding(.top, 5)
    }

    private func toggle() {
        if isActive {
            let start = Date(timeIntervalSince1970: activeStart)

            if Date.now.timeIntervalSince(start) >= 5 {
                context.insert(
                    Workout(kind: activeKind, start: start, end: .now)
                )
            }

            activeStart = 0
        } else {
            activeStart = Date.now.timeIntervalSince1970
        }
    }
}

private struct WorkoutRow: View {
    let workout: Workout

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "figure.run")
                .foregroundStyle(Color.scopeTeal)
                .font(.title2)
                .frame(width: 40, height: 40)
                .background(Color.scopeTeal.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 5) {
                Text(workout.kind.uppercased())
                    .font(.system(size: 12, weight: .bold))

                Text(
                    workout.start.formatted(
                        date: .abbreviated,
                        time: .shortened
                    )
                )
                .font(.system(size: 10))
                .foregroundStyle(Color.inkDim)
            }

            Spacer()

            Text(workout.duration.clockString)
                .font(.system(size: 13, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.scopeTeal)
        }
        .padding(13)
        .background(Color.white.opacity(0.035))
        .clipShape(RoundedRectangle(cornerRadius: 15))
    }
}

#Preview {
    WorkoutsView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}

