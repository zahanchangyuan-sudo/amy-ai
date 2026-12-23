import SwiftUI

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: alpha)
    }
}

/// 淺色的絕區零風：暖灰白底、白卡片、黑色粗字、螢光色塊點綴
enum Z {
    /// 頁面底色
    static let bg = Color(hex: 0xECEBE4)
    /// 卡片
    static let panel = Color(hex: 0xFFFFFF)
    /// 卡片內的次要底色、輸入框
    static let panel2 = Color(hex: 0xF3F2EC)
    static let line = Color(hex: 0xDAD9D0)
    /// 主要文字
    static let text = Color(hex: 0x17171B)
    /// 深色色塊／彩色色塊上的字
    static let ink = Color(hex: 0x17171B)
    /// 深色色塊上的字
    static let paper = Color(hex: 0xFFFFFF)
    static let dim = Color(hex: 0x74747E)

    /// 螢光黃綠：只用在色塊（按鈕、選中狀態），不當文字色
    static let lime = Color(hex: 0xD4FF2A)
    static let yellow = Color(hex: 0xF2A900)
    static let orange = Color(hex: 0xFF5E1A)
    static let pink = Color(hex: 0xF0266F)
    static let red = Color(hex: 0xE5323F)
    static let cyan = Color(hex: 0x00A9C4)
    static let blue = Color(hex: 0x2F6BFF)
    static let violet = Color(hex: 0x8A4DFF)
    static let mint = Color(hex: 0x12B57F)
    static let green = Color(hex: 0x1FA84F)

    static func typeColor(_ n: Int) -> Color {
        switch n {
        case 1: return cyan
        case 2: return pink
        case 3: return orange
        case 4: return violet
        case 5: return blue
        case 6: return yellow
        case 7: return green
        case 8: return red
        default: return mint
        }
    }

    /// 壓縮粗斜體數字 / 英文
    static func display(_ size: CGFloat) -> Font {
        .system(size: size, weight: .black).width(.compressed).italic()
    }

    static func condensed(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight).width(.condensed)
    }

    static func mono(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    static func heavy(_ size: CGFloat) -> Font {
        .system(size: size, weight: .black)
    }
}

extension Verdict {
    var color: Color {
        switch self {
        case .good: return Z.green
        case .bad: return Z.pink
        case .neutral: return Z.yellow
        }
    }

    /// 徽章上的字：中文用 好／正／壞，其他語言用 + = − 符號（空間小，不分語言）。
    func glyph(_ lang: Lang) -> String { lang == .ja ? name(.ja) : (lang == .zh ? rawValue : mark) }

    var en: String {
        switch self {
        case .good: return "BOOST"
        case .bad: return "DEBUFF"
        case .neutral: return "CORE"
        }
    }
}

extension Element {
    var color: Color {
        switch self {
        case .metal: return Color(hex: 0x8E8E9C)
        case .wood: return Z.mint
        case .water: return Z.blue
        case .fire: return Z.orange
        case .earth: return Color(hex: 0xC08A2B)
        }
    }
}

// MARK: - Shapes

struct CutCornerShape: Shape {
    var tl: CGFloat = 0
    var tr: CGFloat = 0
    var br: CGFloat = 0
    var bl: CGFloat = 0

    static func zzz(_ c: CGFloat = 18) -> CutCornerShape { CutCornerShape(tl: 0, tr: c, br: 0, bl: c) }

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + tl, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - tr, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + tr))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - br))
        p.addLine(to: CGPoint(x: r.maxX - br, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + bl, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - bl))
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + tl))
        p.closeSubpath()
        return p
    }
}

struct Parallelogram: Shape {
    var slant: CGFloat = 8

    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + slant, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - slant, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Textures

struct HalftoneField: View {
    var color: Color = Z.ink.opacity(0.05)
    var spacing: CGFloat = 11
    /// 0 = 點從右上角變大, 1 = 從左下角
    var flip = false

    var body: some View {
        Canvas { ctx, size in
            guard size.width > 0, size.height > 0 else { return }
            let cols = Int(size.width / spacing) + 2
            let rows = Int(size.height / spacing) + 2
            for r in 0..<rows {
                for c in 0..<cols {
                    let x = CGFloat(c) * spacing + (r % 2 == 0 ? 0 : spacing / 2)
                    let y = CGFloat(r) * spacing
                    var t = (x / size.width) * 0.65 + (1 - y / size.height) * 0.35
                    if flip { t = 1 - t }
                    let rad = spacing * 0.46 * t * t
                    if rad < 0.35 { continue }
                    ctx.fill(Path(ellipseIn: CGRect(x: x - rad, y: y - rad, width: rad * 2, height: rad * 2)),
                             with: .color(color))
                }
            }
        }
        .drawingGroup()
        .allowsHitTesting(false)
    }
}

struct Scanlines: View {
    var opacity: Double = 0.22
    var gap: CGFloat = 3

    var body: some View {
        Canvas { ctx, size in
            var y: CGFloat = 0
            while y < size.height {
                ctx.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)), with: .color(.black.opacity(opacity * 0.3)))
                y += gap
            }
        }
        .drawingGroup()
        .allowsHitTesting(false)
    }
}

struct HazardStripes: View {
    var a: Color = Z.yellow
    var b: Color = Z.ink
    var width: CGFloat = 10
    /// 斜紋相位偏移（預設 0，不影響其他呼叫處）
    var phase: CGFloat = 0

    var body: some View {
        Canvas { ctx, size in
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(b))
            var x: CGFloat = -size.height + phase
            while x < size.width + size.height {
                var p = Path()
                p.move(to: CGPoint(x: x, y: size.height))
                p.addLine(to: CGPoint(x: x + size.height, y: 0))
                p.addLine(to: CGPoint(x: x + size.height + width, y: 0))
                p.addLine(to: CGPoint(x: x + width, y: size.height))
                p.closeSubpath()
                ctx.fill(p, with: .color(a))
                x += width * 2
            }
        }
        .drawingGroup()
        .allowsHitTesting(false)
    }
}

struct ZBackground: View {
    var accent: Color = Z.lime

    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .topLeading) {
                Z.bg
                Parallelogram(slant: g.size.height * 0.28)
                    .fill(LinearGradient(colors: [accent.opacity(0.10), accent.opacity(0.0)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(width: g.size.width * 0.6)
                    .offset(x: g.size.width * 0.52)
                HalftoneField(color: Z.ink.opacity(0.05), spacing: 12)
                    .frame(width: g.size.width, height: g.size.height * 0.35)
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Modifiers

struct ZPanel: ViewModifier {
    var accent: Color = Z.lime
    var cut: CGFloat = 16
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            // 陰影只加在底板上，文字和標籤保持清晰
            .background(
                CutCornerShape.zzz(cut)
                    .fill(Z.panel)
                    .shadow(color: Color.black.opacity(0.06), radius: 10, x: 0, y: 4)
            )
            .overlay(CutCornerShape.zzz(cut).stroke(Z.line.opacity(0.7), lineWidth: 1))
            .overlay(alignment: .topLeading) {
                Rectangle().fill(accent).frame(width: 34, height: 4)
            }
    }
}

struct PopIn: ViewModifier {
    var delay: Double = 0
    @State private var on = false

    func body(content: Content) -> some View {
        content
            .opacity(on ? 1 : 0)
            .offset(y: on ? 0 : 16)
            .scaleEffect(on ? 1 : 0.95)
            .onAppear {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.78).delay(delay)) { on = true }
            }
    }
}

extension View {
    func zPanel(_ accent: Color = Z.lime, cut: CGFloat = 16, padding: CGFloat = 16) -> some View {
        modifier(ZPanel(accent: accent, cut: cut, padding: padding))
    }

    func popIn(_ delay: Double = 0) -> some View { modifier(PopIn(delay: delay)) }

    /// 斜切（仿斜體），中文字也能有速度感
    func skew(_ k: CGFloat = -0.2) -> some View {
        transformEffect(CGAffineTransform(a: 1, b: 0, c: k, d: 1, tx: 0, ty: 0))
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .offset(y: configuration.isPressed ? 2 : 0)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

