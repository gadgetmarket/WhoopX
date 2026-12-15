import SwiftData
import SwiftUI

struct WorkoutsView: View {
    @Environment(\.modelContext) private var context
    @EnvironmentObject private var bluetooth: BluetoothService
    @Query(sort: \Workout.start, order: .reverse) private var workouts: [Workout]
    @AppStorage("activeWorkoutStart") private var activeStart: Double = 0
    @AppStorage("activeWorkoutKind") private var activeKind = "Run"

    private var isActive: Bool { activeStart > 0 }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScreenHeader(title: "Workouts", subtitle: "Sessions")
                sessionPanel
                Text("LOG")
                    .font(.caption.monospaced().weight(.bold))
                    .tracking(2)
                    .foregroundStyle(Color.inkDim)
                if workouts.isEmpty {
                    Text("No sessions yet. Pick a type and press Start: each finished workout is logged here.")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkDim)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12).stroke(
                                Color.inkDim.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4, 4])))
                } else {
                    ForEach(workouts) { workout in
                        WorkoutRow(workout: workout)
                            .contextMenu {
                                Button("Delete", systemImage: "trash", role: .destructive) { context.delete(workout) }
                            }
                    }
                }
            }
            .padding()
        }
        .background(Color.page.ignoresSafeArea())
        .sensoryFeedback(.impact, trigger: isActive)
    }

    private var sessionPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Workout.kinds, id: \.self) { kind in
                        Button(kind) { activeKind = kind }
                            .font(.subheadline.monospaced().weight(.semibold))
                            .padding(.horizontal, 12).padding(.vertical, 7)
                            .foregroundStyle(activeKind == kind ? Color.page : Color.ink)
                            .background(Capsule().fill(activeKind == kind ? Color.scopeAmber : Color.page))
                            .disabled(isActive)
                    }
                }
            }
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                let elapsed = isActive ? timeline.date.timeIntervalSince1970 - activeStart : 0
                Text(elapsed.clockString)
                    .font(.system(.largeTitle, design: .monospaced).weight(.heavy))
                    .foregroundStyle(isActive ? Color.scopeAmber : Color.inkDim)
                    .monospacedDigit()
            }
            HStack {
                Label(bluetooth.heartRate.map { "\($0) bpm" } ?? "-- bpm", systemImage: "heart")
                    .font(.subheadline.monospaced())
                    .foregroundStyle(Color.inkDim)
                Spacer()
                Button(action: toggle) {
                    Text(isActive ? "STOP" : "START")
                        .font(.headline.monospaced().weight(.heavy))
                        .padding(.horizontal, 28).padding(.vertical, 12)
                        .foregroundStyle(Color.page)
                        .background(Capsule().fill(isActive ? Color.scopeAmber : Color.scopeTeal))
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.surface))
        .overlay(
            RoundedRectangle(cornerRadius: 12).stroke(Color.scopeAmber.opacity(isActive ? 0.5 : 0.15), lineWidth: 1))
    }

    private func toggle() {
        if isActive {
            let start = Date(timeIntervalSince1970: activeStart)
            if Date.now.timeIntervalSince(start) >= 5 {
                context.insert(Workout(kind: activeKind, start: start, end: .now))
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
            VStack(alignment: .leading, spacing: 2) {
                Text(workout.kind.uppercased())
                    .font(.subheadline.monospaced().weight(.bold))
                    .foregroundStyle(Color.ink)
                Text(workout.start.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption)
                    .foregroundStyle(Color.inkDim)
            }
            Spacer()
            Text(workout.duration.clockString)
                .font(.body.monospaced().weight(.semibold))
                .foregroundStyle(Color.scopeAmber)
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.surface))
    }
}

#Preview {
    WorkoutsView()
        .environmentObject(BluetoothService())
        .modelContainer(for: Workout.self, inMemory: true)
        .preferredColorScheme(.dark)
}
