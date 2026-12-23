
import SwiftUI

struct SleepView: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 24) {
                header
                performanceCard
                sleepStagesCard
                sleepNeedCard
                consistencyCard
                footer
            }
            .padding(20)
        }
        .background(Color.page.ignoresSafeArea())
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("SLEEP")
                .font(.system(size: 11, weight: .bold))
                .tracking(3)
                .foregroundStyle(Color.scopeTeal)

            Text("Sleep")
                .font(.system(size: 34, weight: .bold))
                .tracking(-1)

            Text("Understand your recovery through sleep.")
                .font(.system(size: 13))
                .foregroundStyle(Color.inkDim)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var performanceCard: some View {
        VStack(spacing: 22) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("SLEEP PERFORMANCE")
                        .font(.system(size: 11, weight: .bold))
                        .tracking(2)

                    Text("LAST NIGHT")
                        .font(.system(size: 9, weight: .medium))
                        .tracking(1)
                        .foregroundStyle(Color.inkDim)
                }

                Spacer()

                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 20))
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
            .frame(width: 190, height: 190)

            Text("Sleep performance will appear when compatible sleep data is available.")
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

    private var sleepStagesCard: some View {
        VStack(alignment: .leading, spacing: 20) {
            sectionHeader(
                title: "SLEEP STAGES",
                subtitle: "YOUR NIGHTLY BREAKDOWN",
                symbol: "chart.bar.fill"
            )

            VStack(spacing: 17) {
                stageRow(
                    title: "Deep sleep",
                    description: "Physical recovery",
                    value: "--",
                    symbol: "moon.fill"
                )

                stageRow(
                    title: "REM sleep",
                    description: "Mental recovery",
                    value: "--",
                    symbol: "brain.head.profile"
                )

                stageRow(
                    title: "Light sleep",
                    description: "Rest and transition",
                    value: "--",
                    symbol: "cloud.moon.fill"
                )

                stageRow(
                    title: "Awake",
                    description: "Time awake",
                    value: "--",
                    symbol: "sun.max.fill"
                )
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

    private var sleepNeedCard: some View {
        VStack(alignment: .leading, spacing: 17) {
            sectionHeader(
                title: "SLEEP NEED",
                subtitle: "YOUR ESTIMATED SLEEP REQUIREMENT",
                symbol: "clock"
            )

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("--")
                    .font(.system(size: 38, weight: .bold))

                Text("HOURS")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1)
                    .foregroundStyle(Color.inkDim)
            }

            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 7)
                .clipShape(Capsule())

            Text("Your sleep requirement will be calculated when sufficient sleep and activity data is available.")
                .font(.system(size: 12))
                .foregroundStyle(Color.inkDim)
                .lineSpacing(3)
        }
        .padding(20)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }

    private var consistencyCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionHeader(
                title: "SLEEP CONSISTENCY",
                subtitle: "YOUR SLEEP ROUTINE",
                symbol: "calendar"
            )

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text("--")
                    .font(.system(size: 38, weight: .bold))

                Text("%")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.inkDim)
            }

            Text("Consistency data will appear after your band sleep history is decoded.")
                .font(.system(size: 12))
                .foregroundStyle(Color.inkDim)
        }
        .padding(20)
        .background(Color.white.opacity(0.045))
        .clipShape(RoundedRectangle(cornerRadius: 23))
    }

    private var footer: some View {
        HStack {
            Image(systemName: "waveform.path")
                .foregroundStyle(Color.scopeTeal)

            Text("WHOOPX SLEEP MONITOR")
                .tracking(1.5)
                .foregroundStyle(Color.inkDim)
        }
        .font(.system(size: 9, weight: .bold))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    private func sectionHeader(
        title: String,
        subtitle: String,
        symbol: String
    ) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 11, weight: .bold))
                    .tracking(1.8)

                Text(subtitle)
                    .font(.system(size: 9, weight: .medium))
                    .tracking(0.7)
                    .foregroundStyle(Color.inkDim)
            }

            Spacer()

            Image(systemName: symbol)
                .font(.system(size: 18))
                .foregroundStyle(Color.scopeTeal)
        }
    }

    private func stageRow(
        title: String,
        description: String,
        value: String,
        symbol: String
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15))
                .foregroundStyle(Color.scopeTeal)
                .frame(width: 35, height: 35)
                .background(Color.scopeTeal.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 11))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))

                Text(description)
                    .font(.system(size: 10))
                    .foregroundStyle(Color.inkDim)
            }

            Spacer()

            Text(value)
                .font(.system(size: 16, weight: .bold))
        }
    }
}

#Preview {
    SleepView()
        .preferredColorScheme(.dark)
}

