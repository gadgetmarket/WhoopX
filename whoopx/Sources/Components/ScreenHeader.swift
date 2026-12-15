import SwiftUI

struct ScreenHeader: View {
    let title: String
    let subtitle: String
    @EnvironmentObject private var bluetooth: BluetoothService

    var body: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(subtitle.uppercased())
                    .font(.caption.monospaced().weight(.semibold))
                    .tracking(2)
                    .foregroundStyle(Color.inkDim)
                Text(title)
                    .font(.system(.largeTitle, design: .monospaced).weight(.heavy))
                    .foregroundStyle(Color.ink)
            }
            Spacer()
            HStack(spacing: 6) {
                Circle()
                    .fill(bluetooth.isConnected ? Color.scopeTeal : Color.scopeAmber)
                    .frame(width: 7, height: 7)
                Text(bluetooth.isConnected ? "LINKED" : "NO BAND")
                    .font(.caption2.monospaced().weight(.bold))
                    .foregroundStyle(bluetooth.isConnected ? Color.scopeTeal : Color.scopeAmber)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Capsule().fill(Color.surface))
        }
    }
}

#Preview {
    ScreenHeader(title: "WhoopX", subtitle: "Today")
        .environmentObject(BluetoothService())
        .padding()
        .background(Color.page)
}
