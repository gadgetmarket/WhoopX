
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

    private var isActive: Bool { activeStart > 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                sessionPanel
                heartRateCard
                workoutHistory
            }
            .padding(20)
        }
        .background(Color.page.ignoresSafeArea())
        .sensoryFeedback(.impact, trigger: isActive)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("STRAIN")
                .font(.system(size: 26, weight: .black))
                .tracking(3)

            Text("Track your daily activity")
                .font(.subheadline)
                .foregroundStyle(Color.inkDim)
        }
    }

    private var sessionPanel: some View {
        VStack(spacing: 22) {
            Text("WORKOUT SESSION")
                .font(.system(size: 12, weight: .bold))
                .tracking(2)
                .foregroundStyle(Color.inkDim)

            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 12)

                Circle()
                    .trim(from: 0, to: isActive ? 0.7 : 0.05)
                    .stroke(
                        Color.scopeTeal,
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))

                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    let elapsed = isActive
                        ? timeline.date.timeIntervalSince1970 - activeStart
                        : 0

                    VStack(spacing: 5) {
                        Text(elapsed.clockString)
                            .font(.system(size: 32, weight: .bold, design: .monospaced))
                            .monospacedDigit()

                        Text(isActive ? "IN PROGRESS" : "READY")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(2)
                            .foregroundStyle(Color.inkDim)
                    }
                }
            }
            .frame(width: 190, height: 190)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    ForEach(Workout.kinds, id: \.self) { kind in
                        Button(kind) {
                            activeKind = kind
                        }
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 15)
                        .padding(.vertical, 9)
                        .foregroundStyle(
                            activeKind == kind ? Color.page : Color.ink
                        )
                        .background(
                            Capsule().fill(
                                activeKind == kind
                                ? Color.scopeTeal
                                : Color.white.opacity(0.07)
                            )
                        )
                        .disabled(isActive)
                    }
                }
            }

            Button(action: toggle) {
                Text(isActive ? "FINISH WORKOUT" : "START WORKOUT")
                    .font(.headline.weight(.bold))
                    .tracking(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .foregroundStyle(Color.page)
                    .background(
                        Capsule().fill(
                            isActive ? Color.scopeAmber : Color.scopeTeal
                        )
                    )
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private var heartRateCard: some View {
        HStack {
            Image(systemName: "heart.fill")
                .font(.system(size: 25))
                .foregroundStyle(Color.scopeAmber)

            VStack(alignment: .leading, spacing: 4) {
                Text("LIVE HEART RATE")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(Color.inkDim)

                Text(
                    bluetooth.heartRate.map { "\($0) BPM" }
                    ?? "-- BPM"
                )
                .font(.system(size: 26, weight: .bold))
            }

            Spacer()
        }
        .padding(20)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var workoutHistory: some View {
        VStack(alignment: .leading, spacing: 15) {
            Text("WORKOUT HISTORY")
                .font(.system(size: 13, weight: .bold))
                .tracking(2)

            if workouts.isEmpty {
                Text("No workouts recorded yet. Start your first session above.")
                    .font(.subheadline)
                    .foregroundStyle(Color.inkDim)
                    .padding(18)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.white.opacity(0.04))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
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
        HStack {
            Image(systemName: "figure.run")
                .foregroundStyle(Color.scopeTeal)
                .font(.title2)

            VStack(alignment: .leading, spacing: 4) {
                Text(workout.kind.uppercased())
                    .font(.subheadline.weight(.bold))

                Text(
                    workout.start.formatted(
                        date: .abbreviated,
                        time: .shortened
                    )
                )
                .font(.caption)
                .foregroundStyle(Color.inkDim)
            }

            Spacer()

            Text(workout.duration.clockString)
                .font(.body.monospaced().weight(.semibold))
                .foregroundStyle(Color.scopeTeal)
        }
        .padding(16)
        .background(Color.white.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    WorkoutsView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}

