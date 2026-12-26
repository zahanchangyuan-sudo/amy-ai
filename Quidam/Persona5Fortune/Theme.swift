import SwiftUI
import UIKit

// MARK: - 絕區零風格：黑底、螢光黃綠、警示條紋、電視螢幕

enum Z {
    static let bg = Color(red: 0.05, green: 0.05, blue: 0.06)
    static let panel = Color(red: 0.11, green: 0.11, blue: 0.13)
    static let panel2 = Color(red: 0.16, green: 0.16, blue: 0.19)
    static let lime = Color(red: 0.83, green: 1.0, blue: 0.12)
    static let orange = Color(red: 1.0, green: 0.42, blue: 0.08)
    static let cyan = Color(red: 0.2, green: 0.85, blue: 1.0)
    static let pink = Color(red: 1.0, green: 0.3, blue: 0.55)
    static let text = Color.white
    static let dim = Color.white.opacity(0.6)

    private static let lightHaptic: UIImpactFeedbackGenerator = {
        let g = UIImpactFeedbackGenerator(style: .light)
        g.prepare()
        return g
    }()

    private static let mediumHaptic: UIImpactFeedbackGenerator = {
        let g = UIImpactFeedbackGenerator(style: .medium)
        g.prepare()
        return g
    }()

    private static let notifHaptic: UINotificationFeedbackGenerator = {
        let g = UINotificationFeedbackGenerator()
        g.prepare()
        return g
    }()

    static func haptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .medium) {
        let g = (style == .light) ? lightHaptic : mediumHaptic
        g.impactOccurred()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { g.prepare() }
    }

    static func success() {
        notifHaptic.notificationOccurred(.success)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { notifHaptic.prepare() }
    }

    static func title(_ size: CGFloat) -> Font { .system(size: size, weight: .black, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func mono(_ size: CGFloat = 11) -> Font { .system(size: size, weight: .heavy, design: .monospaced) }
}

// MARK: - 預先渲染大塊平鋪紋理（把原本每幀上萬個小 tile 繪製壓到 < 20 個 GPU quad，滿血 120Hz）

private enum PatternTiles {
    /// 180×180（10×10 點陣預先拼好，全螢幕只需 ~15 個 quad，而非 18×18 的 1250 個）
    static let dotGrid: UIImage = {
        let step: CGFloat = 18
        let size = CGSize(width: step * 10, height: step * 10)
        let r = UIGraphicsImageRenderer(size: size)
        return r.image { ctx in
            UIColor(white: 1, alpha: 0.07).setFill()
            let cg = ctx.cgContext
            for row in 0..<10 {
                let y = CGFloat(row) * step
                for col in 0..<10 {
                    cg.addEllipse(in: CGRect(x: CGFloat(col) * step, y: y, width: 1.6, height: 1.6))
                }
            }
            cg.fillPath()
        }
    }()

    /// 128×64 掃描線大塊（原本 2×4 每張卡片要畫 9,000 個 quad，現在只需 6 個）
    static let scanlineLight: UIImage = {
        let size = CGSize(width: 128, height: 64)
        let r = UIGraphicsImageRenderer(size: size)
        return r.image { ctx in
            UIColor(white: 1, alpha: 0.055).setFill()
            var y: CGFloat = 0
            while y < size.height {
                ctx.fill(CGRect(x: 0, y: y, width: size.width, height: 1))
                y += 4
            }
        }
    }()

    static let scanlineDark: UIImage = {
        let size = CGSize(width: 128, height: 48)
        let r = UIGraphicsImageRenderer(size: size)
        return r.image { ctx in
            UIColor(white: 0, alpha: 0.28).setFill()
            var y: CGFloat = 0
            while y < size.height {
                ctx.fill(CGRect(x: 0, y: y, width: size.width, height: 1))
                y += 3
            }
        }
    }()

    static let limeStripe10 = makeHazard(UIColor(red: 0.83, green: 1.0, blue: 0.12, alpha: 1), stripe: 10)
    static let limeStripe8 = makeHazard(UIColor(red: 0.83, green: 1.0, blue: 0.12, alpha: 1), stripe: 8)
    static let limeStripe7 = makeHazard(UIColor(red: 0.83, green: 1.0, blue: 0.12, alpha: 1), stripe: 7)
    static let orangeStripe10 = makeHazard(UIColor(red: 1.0, green: 0.42, blue: 0.08, alpha: 1), stripe: 10)

    static func hazard(isOrange: Bool, stripe: CGFloat) -> UIImage {
        if isOrange { return orangeStripe10 }
        if stripe <= 7 { return limeStripe7 }
        if stripe <= 8 { return limeStripe8 }
        return limeStripe10
    }

    /// 預先拼成 10 個週期寬 × 2 個週期高的大塊（整條警示線只需 2 個 GPU quad）
    private static func makeHazard(_ color: UIColor, stripe: CGFloat) -> UIImage {
        let p = stripe * 2
        let w = p * 10
        let h = p * 2
        let size = CGSize(width: w, height: h)
        let r = UIGraphicsImageRenderer(size: size)
        return r.image { ctx in
            UIColor.black.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            color.setFill()
            let cg = ctx.cgContext
            var x: CGFloat = -h
            while x < w + h {
                cg.beginPath()
                cg.move(to: CGPoint(x: x, y: h))
                cg.addLine(to: CGPoint(x: x + h, y: 0))
                cg.addLine(to: CGPoint(x: x + h + stripe, y: 0))
                cg.addLine(to: CGPoint(x: x + stripe, y: h))
                cg.closePath()
                cg.fillPath()
                x += p
            }
        }
    }
}

// MARK: - Shapes

/// 黃黑警示條紋（預先渲染大塊平鋪紋理，極低 GPU 開銷）
struct HazardStripes: View, Equatable {
    var color: Color = Z.lime
    var stripe: CGFloat = 10

    var body: some View {
        Image(uiImage: PatternTiles.hazard(isOrange: color == Z.orange, stripe: stripe))
            .resizable(resizingMode: .tile)
    }
}

/// 切角矩形（右上、左下切角）
struct CutCorner: Shape {
    var cut: CGFloat = 14

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - cut, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + cut))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + cut, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - cut))
        p.closeSubpath()
        return p
    }
}

private struct TopRightAccent: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.width * 0.55, y: 0))
        p.addLine(to: CGPoint(x: r.width, y: 0))
        p.addLine(to: CGPoint(x: r.width, y: r.height * 0.22))
        p.closeSubpath()
        return p
    }
}

// MARK: - 背景

/// 點陣深色背景（180×180 大塊紋理平鋪，全螢幕僅約 15 個 GPU quad）
struct ZBackground: View {
    var body: some View {
        ZStack {
            Z.bg
            Image(uiImage: PatternTiles.dotGrid)
                .resizable(resizingMode: .tile)
            TopRightAccent()
                .fill(Z.lime.opacity(0.06))
        }
        .ignoresSafeArea()
    }
}

// MARK: - 卡片

/// 圓角面板 + 偏移色影，左上角可帶「膠帶」標籤。
struct ZCard<Content: View>: View {
    var tag: String? = nil
    var tagColor: Color = Z.lime
    var accent: Color = Z.lime
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let tag {
                Text(tag)
                    .font(Z.title(13))
                    .foregroundColor(.black)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(tagColor)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 20).fill(accent.opacity(0.9)).offset(x: 4, y: 5)
                RoundedRectangle(cornerRadius: 20).fill(Z.panel)
                RoundedRectangle(cornerRadius: 20).stroke(Color.black, lineWidth: 3)
            }
        )
    }
}

/// 掃描線層（預先渲染大塊平鋪紋理）
struct ScanlinesView: View, Equatable {
    var dark: Bool = false

    var body: some View {
        Image(uiImage: dark ? PatternTiles.scanlineDark : PatternTiles.scanlineLight)
            .resizable(resizingMode: .tile)
    }
}

/// 電視螢幕框（掃描線，單一 clipShape 減少離屏遮罩）
struct TVScreen<Content: View>: View {
    var glow: Color = Z.lime
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(
                ZStack {
                    Color(red: 0.07, green: 0.09, blue: 0.08)
                    ScanlinesView()
                    RadialGradient(colors: [glow.opacity(0.22), .clear], center: .center, startRadius: 10, endRadius: 220)
                }
                .clipShape(RoundedRectangle(cornerRadius: 26))
            )
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(Color.black, lineWidth: 6))
            .overlay(RoundedRectangle(cornerRadius: 26).stroke(glow.opacity(0.8), lineWidth: 2).padding(3))
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 32).fill(Z.panel2))
            .overlay(RoundedRectangle(cornerRadius: 32).stroke(Color.black, lineWidth: 3))
    }
}

// MARK: - 按鈕

struct ZButtonStyle: ButtonStyle {
    var color: Color = Z.lime

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Z.title(19))
            .foregroundColor(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(
                ZStack {
                    CutCorner().fill(Color.black).offset(x: 4, y: 4)
                    CutCorner().fill(configuration.isPressed ? Color.white : color)
                    CutCorner().stroke(Color.black, lineWidth: 3)
                }
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// 頁首：大標題 + 英文副標 + 警示條紋
struct ZHeader: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(subtitle)
                .font(Z.mono(11))
                .foregroundColor(Z.lime)
            Text(title)
                .font(Z.title(32))
                .italic()
                .lineLimit(2)
                .minimumScaleFactor(0.65)
                .foregroundColor(Z.text)
            HazardStripes()
                .frame(width: 90, height: 8)
                .clipShape(Capsule())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }
}

/// 年份切換
struct YearSwitcher: View {
    @Binding var year: Int

    var body: some View {
        HStack(spacing: 16) {
            button("chevron.left") { year -= 1 }
            Text(Words.year(year))
                .font(Z.title(26))
                .foregroundColor(Z.text)
                .frame(minWidth: 120)
            button("chevron.right") { year += 1 }
        }
        .frame(maxWidth: .infinity)
    }

    private func button(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button {
            Z.haptic(.light)
            action()
        } label: {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .black))
                .foregroundColor(.black)
                .frame(width: 44, height: 44)
                .background(Circle().fill(Z.lime))
                .overlay(Circle().stroke(Color.black, lineWidth: 3))
        }
    }
}

/// 分段選擇
struct ZSegments<T: Hashable>: View {
    let items: [(T, String)]
    @Binding var selection: T

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items.indices, id: \.self) { i in
                let item = items[i]
                Button {
                    guard selection != item.0 else { return }
                    Z.haptic(.light)
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { selection = item.0 }
                } label: {
                    Text(item.1)
                        .font(Z.title(16))
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .foregroundColor(selection == item.0 ? .black : Z.text)
                        .padding(.horizontal, 6)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(selection == item.0 ? Z.lime : Z.panel2))
                }
            }
        }
        .padding(5)
        .background(Capsule().fill(Color.black))
    }
}

/// 平行四邊形（左下、右上斜切）
struct Slant: Shape {
    var skew: CGFloat = 14

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + skew, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - skew, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// 合盤雙色斜切橫幅（名字合盤與生日合盤共用）
struct SynastryBanner: View {
    let leftTop: String
    let leftNumber: Int
    let centerTitle: String
    let rightTop: String
    let rightNumber: Int
    var rightBottom: String? = nil

    var body: some View {
        HStack(spacing: 10) {
            // 左：我的靈數斜切方塊
            ZStack {
                Slant(skew: 10)
                    .fill(Z.orange)
                    .offset(x: 4, y: 4)
                Slant(skew: 10)
                    .fill(Z.lime)
                Slant(skew: 10)
                    .stroke(Color.black, lineWidth: 2.5)
                VStack(spacing: 1) {
                    Text(leftTop)
                        .font(Z.title(11))
                        .foregroundColor(.black)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("\(leftNumber)")
                        .font(Z.title(38))
                        .foregroundColor(.black)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
            }
            .frame(width: 86, height: 84)

            // 中：// SYNASTRY + 名字 + 警示條
            VStack(spacing: 6) {
                Text("// SYNASTRY")
                    .font(Z.mono(11))
                    .foregroundColor(Z.lime)
                Text(centerTitle)
                    .font(Z.title(24))
                    .foregroundColor(Z.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                HazardStripes(color: Z.lime, stripe: 7)
                    .frame(width: 68, height: 6)
                    .clipShape(Capsule())
            }
            .frame(maxWidth: .infinity)

            // 右：對方靈數 或 字母數量斜切方塊
            ZStack {
                Slant(skew: 10)
                    .fill(Z.lime)
                    .offset(x: 4, y: 4)
                Slant(skew: 10)
                    .fill(Z.orange)
                Slant(skew: 10)
                    .stroke(Color.black, lineWidth: 2.5)
                VStack(spacing: rightBottom == nil ? 1 : 0) {
                    Text(rightTop)
                        .font(Z.title(11))
                        .foregroundColor(.black)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("\(rightNumber)")
                        .font(Z.title(rightBottom == nil ? 38 : 34))
                        .foregroundColor(.black)
                        .lineLimit(1)
                    if let rightBottom {
                        Text(rightBottom)
                            .font(Z.title(10))
                            .foregroundColor(.black)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .padding(.horizontal, 10)
            }
            .frame(width: 86, height: 84)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(
            ZStack {
                CutCorner(cut: 16).fill(Z.lime).offset(x: 4, y: 4)
                CutCorner(cut: 16).fill(Color(red: 0.06, green: 0.08, blue: 0.07))
                ScanlinesView()
                    .clipShape(CutCorner(cut: 16))
                CutCorner(cut: 16).stroke(Z.lime, lineWidth: 2)
            }
        )
    }
}

/// 名字合盤橫幅
struct NameSynastryBar: View {
    let lifeNumber: Int
    let name: String
    let count: Int

    var body: some View {
        SynastryBanner(
            leftTop: L("我的靈數", "MY NUM", "MI NÚM", "MIO NUM"),
            leftNumber: lifeNumber,
            centerTitle: name.uppercased(),
            rightTop: L("字母", "COUNT", "LETRAS", "LETTERE"),
            rightNumber: count,
            rightBottom: L("個字母", "LETTERS", "TOTAL", "TOTALE")
        )
    }
}

/// 生日合盤橫幅：左「我的靈數」、中「// SYNASTRY + 雙方名字 + 條紋」、右「對方靈數」
struct BirthSynastryBar: View {
    let myNumber: Int
    let names: String
    let theirNumber: Int

    var body: some View {
        SynastryBanner(
            leftTop: L("我的靈數", "MY NUM", "MI NÚM", "MIO NUM"),
            leftNumber: myNumber,
            centerTitle: names,
            rightTop: L("對方靈數", "THEIRS", "SU NÚM", "SUO NUM"),
            rightNumber: theirNumber
        )
    }
}
