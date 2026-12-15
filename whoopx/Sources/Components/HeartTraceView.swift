import SwiftUI

struct HeartTraceView: View {
    let samples: [Int]

    var body: some View {
        ZStack {
            GraticuleView()
            TimelineView(.periodic(from: .now, by: 0.5)) { timeline in
                let blinkOn = Int(timeline.date.timeIntervalSince1970 * 2) % 2 == 0
                Canvas { context, size in
                    draw(in: &context, size: size, cursorVisible: blinkOn)
                }
            }
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, cursorVisible: Bool) {
        let mid = size.height / 2
        var cursor = CGPoint(x: size.width * 0.06, y: mid)

        if samples.count < 2 {
            var line = Path()
            line.move(to: CGPoint(x: 0, y: mid))
            line.addLine(to: CGPoint(x: size.width, y: mid))
            context.stroke(
                line, with: .color(Color.scopeTeal.opacity(0.55)), style: StrokeStyle(lineWidth: 1.5, dash: [5, 5]))
        } else {
            let low = Double((samples.min() ?? 60) - 10)
            let high = Double((samples.max() ?? 100) + 10)
            let step = size.width / CGFloat(max(samples.count - 1, 1))
            var trace = Path()
            for (index, value) in samples.enumerated() {
                let normalized = (Double(value) - low) / max(high - low, 1)
                let point = CGPoint(x: CGFloat(index) * step, y: size.height * (1 - CGFloat(normalized)))
                index == 0 ? trace.move(to: point) : trace.addLine(to: point)
                cursor = point
            }
            context.stroke(trace, with: .color(Color.scopeTeal.opacity(0.25)), lineWidth: 6)
            context.stroke(trace, with: .color(Color.scopeTeal), lineWidth: 1.8)
        }

        if cursorVisible {
            let rect = CGRect(x: cursor.x - 1, y: cursor.y - 9, width: 3, height: 18)
            context.fill(Path(rect), with: .color(Color.scopeTeal))
        }
    }
}

#Preview {
    HeartTraceView(samples: [])
        .frame(height: 140)
        .padding()
        .background(Color.surface)
}
