import SwiftUI

struct ChannelPanel<Content: View>: View {
    let channel: String
    let title: String
    let readout: String?
    let unit: String
    var tint: Color = .scopeTeal
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(channel)
                    .font(.caption2.monospaced().weight(.heavy))
                    .foregroundStyle(tint)
                Text(title.uppercased())
                    .font(.caption.weight(.semibold))
                    .tracking(1.5)
                    .foregroundStyle(Color.inkDim)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Circle()
                    .fill(readout == nil ? Color.inkDim.opacity(0.35) : tint)
                    .frame(width: 6, height: 6)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(readout ?? "--")
                    .font(.system(.title, design: .monospaced).weight(.bold))
                    .foregroundStyle(readout == nil ? Color.inkDim : Color.ink)
                    .contentTransition(.numericText())
                Text(unit)
                    .font(.caption.monospaced())
                    .foregroundStyle(Color.inkDim)
            }
            content
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.surface))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(tint.opacity(0.15), lineWidth: 1))
    }
}

#Preview {
    ChannelPanel(channel: "CH2", title: "Steps", readout: nil, unit: "steps") {
        FlatBaseline().frame(height: 50)
    }
    .padding()
    .background(Color.page)
}
