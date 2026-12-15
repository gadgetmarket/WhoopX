import SwiftUI

struct GraticuleView: View {
    var columns = 10
    var rows = 4

    var body: some View {
        Canvas { context, size in
            var grid = Path()
            for i in 0...columns {
                let x = size.width * CGFloat(i) / CGFloat(columns)
                grid.move(to: CGPoint(x: x, y: 0))
                grid.addLine(to: CGPoint(x: x, y: size.height))
            }
            for j in 0...rows {
                let y = size.height * CGFloat(j) / CGFloat(rows)
                grid.move(to: CGPoint(x: 0, y: y))
                grid.addLine(to: CGPoint(x: size.width, y: y))
            }
            context.stroke(grid, with: .color(Color.scopeTeal.opacity(0.08)), lineWidth: 0.5)
        }
        .allowsHitTesting(false)
    }
}

struct FlatBaseline: View {
    var tint: Color = .scopeTeal
    var label = "NO SIGNAL"

    var body: some View {
        ZStack {
            GraticuleView(columns: 8, rows: 3)
            GeometryReader { geo in
                Path { path in
                    path.move(to: CGPoint(x: 0, y: geo.size.height / 2))
                    path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height / 2))
                }
                .stroke(tint.opacity(0.5), style: StrokeStyle(lineWidth: 1.2, dash: [4, 4]))
            }
            Text(label)
                .font(.caption2.monospaced().weight(.semibold))
                .tracking(1.5)
                .foregroundStyle(Color.inkDim)
                .padding(.horizontal, 6)
                .background(Color.surface)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
    }
}

#Preview {
    FlatBaseline()
        .frame(height: 80)
        .padding()
        .background(Color.surface)
}
