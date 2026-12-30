import SwiftUI
import JiugongCore

/// 十二宮輪盤：1 宮在正上方，順時針排列。每格顯示宮位、宮名、判讀。
struct WheelView: View {
    let rows: [Row]
    var highlight: Int? = nil
    let centerTop: String
    let centerBottom: String
    var onTap: (Row) -> Void = { _ in }

    static func angle(_ palace: Int) -> Double { (-90.0 + 30.0 * Double(palace - 1)) * .pi / 180 }

    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width, g.size.height)
            let R = side / 2
            let c = CGPoint(x: g.size.width / 2, y: g.size.height / 2)
            ZStack {
                WheelLines()

                if let h = highlight {
                    Circle()
                        .trim(from: 0, to: 1.0 / 12.0)
                        .stroke(Theme.gold.opacity(0.16), lineWidth: R * 0.5)
                        .frame(width: R * 1.5, height: R * 1.5)
                        .rotationEffect(.degrees(-105 + 30 * Double(h - 1)))
                        .position(c)
                }

                ForEach(rows) { r in
                    let a = WheelView.angle(r.palace)
                    let isHi = r.palace == highlight
                    VStack(spacing: 1) {
                        Text("\(r.palace)")
                            .font(Theme.serif(10, .semibold))
                            .foregroundColor(isHi ? Theme.gold : Theme.mist)
                        Text(Lore.name(r.palace))
                            .font(Theme.serif(14, isHi ? .semibold : .regular))
                            .foregroundColor(Theme.ivory)
                        Text(r.reading.text)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(Theme.color(r.reading.verdict))
                    }
                    .frame(width: R * 0.42)
                    .position(x: c.x + CGFloat(cos(a)) * R * 0.75, y: c.y + CGFloat(sin(a)) * R * 0.75)
                    .onTapGesture { onTap(r) }
                }

                VStack(spacing: 4) {
                    Text(centerTop).font(Theme.serif(22, .medium)).foregroundColor(Theme.gold)
                    Text(centerBottom).font(.system(size: 11)).tracking(2).foregroundColor(Theme.mist)
                }
                .position(c)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private struct WheelLines: View {
    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let R = min(size.width, size.height) / 2 - 1
            func ring(_ r: CGFloat, _ op: Double, _ w: CGFloat) {
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                           with: .color(Theme.gold.opacity(op)), lineWidth: w)
            }
            ring(R, 0.55, 0.9)
            ring(R * 0.975, 0.18, 0.6)
            ring(R * 0.5, 0.45, 0.8)
            ring(R * 0.47, 0.15, 0.6)
            for k in 0..<12 {
                let a = (-105.0 + 30.0 * Double(k)) * .pi / 180
                var p = Path()
                p.move(to: CGPoint(x: c.x + CGFloat(cos(a)) * R * 0.5, y: c.y + CGFloat(sin(a)) * R * 0.5))
                p.addLine(to: CGPoint(x: c.x + CGFloat(cos(a)) * R, y: c.y + CGFloat(sin(a)) * R))
                ctx.stroke(p, with: .color(Theme.gold.opacity(0.28)), lineWidth: 0.6)
            }
            // 外圈細刻度
            for k in 0..<72 {
                let a = Double(k) * .pi / 36
                let inner: CGFloat = k % 6 == 0 ? 0.94 : 0.96
                var p = Path()
                p.move(to: CGPoint(x: c.x + CGFloat(cos(a)) * R * inner, y: c.y + CGFloat(sin(a)) * R * inner))
                p.addLine(to: CGPoint(x: c.x + CGFloat(cos(a)) * R * 0.975, y: c.y + CGFloat(sin(a)) * R * 0.975))
                ctx.stroke(p, with: .color(Theme.gold.opacity(0.35)), lineWidth: 0.5)
            }
        }
    }
}

struct Legend: View {
    var body: some View {
        HStack(spacing: 16) {
            item(.good); item(.neutral); item(.bad)
        }
        .frame(maxWidth: .infinity)
    }
    private func item(_ v: Verdict) -> some View {
        HStack(spacing: 6) {
            Circle().fill(Theme.color(v)).frame(width: 6, height: 6)
            Text("\(v.label) · \(Lore.verdictMeaning(v))").font(.system(size: 10.5)).foregroundColor(Theme.mist)
        }
    }
}
