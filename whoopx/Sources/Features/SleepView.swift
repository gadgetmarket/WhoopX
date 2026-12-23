
import SwiftUI

struct SleepView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {

                VStack(alignment: .leading, spacing: 6) {
                    Text("SLEEP")
                        .font(.system(size: 26, weight: .black))
                        .tracking(3)

                    Text("Your sleep performance")
                        .font(.subheadline)
                        .foregroundStyle(Color.inkDim)
                }

                VStack(spacing: 16) {
                    Text("SLEEP PERFORMANCE")
                        .font(.system(size: 12, weight: .bold))
                        .tracking(2)
                        .foregroundStyle(Color.inkDim)

                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.08), lineWidth: 12)

                        VStack(spacing: 5) {
                            Text("--")
                                .font(.system(size: 52, weight: .bold))

                            Text("NOT AVAILABLE")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(1)
                                .foregroundStyle(Color.inkDim)
                        }
                    }
                    .frame(width: 175, height: 175)

                    Text("Real sleep data will appear when supported by your band.")
                        .font(.footnote)
                        .foregroundStyle(Color.inkDim)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 22))

                VStack(alignment: .leading, spacing: 16) {
                    Text("SLEEP SUMMARY")
                        .font(.system(size: 13, weight: .bold))
                        .tracking(2)

                    sleepMetric("Total sleep", value: "--", unit: "hours")
                    sleepMetric("Deep sleep", value: "--", unit: "hours")
                    sleepMetric("REM sleep", value: "--", unit: "hours")
                    sleepMetric("Light sleep", value: "--", unit: "hours")
                    sleepMetric("Sleep consistency", value: "--", unit: "%")
                }
                .padding(18)
                .background(Color.white.opacity(0.04))
                .clipShape(RoundedRectangle(cornerRadius: 18))

                Text("Sleep stage information will be added after we decode your band's sensor data.")
                    .font(.footnote)
                    .foregroundStyle(Color.inkDim)
            }
            .padding(20)
        }
        .background(Color.page.ignoresSafeArea())
    }

    private func sleepMetric(
        _ title: String,
        value: String,
        unit: String
    ) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(Color.inkDim)

            Spacer()

            Text(value)
                .fontWeight(.bold)

            Text(unit)
                .font(.caption)
                .foregroundStyle(Color.inkDim)
        }
        .font(.subheadline)
        .padding(.vertical, 7)
    }
}

#Preview {
    SleepView()
        .preferredColorScheme(.dark)
}
