import SwiftUI

// MARK: - Text effects

struct MarqueeTape: View {
    let text: String
    var bg: Color = Z.lime
    var fg: Color = Z.ink
    var speed: Double = 38
    @State private var unitWidth: CGFloat = 0

    private var unit: some View {
        Text(text + "   ◆   ")
            .font(Z.mono(11, .heavy))
            .foregroundColor(fg)
            .fixedSize()
    }

    var body: some View {
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: 22)
            .overlay(alignment: .leading) {
                TimelineView(.animation) { tl in
                    let t = tl.date.timeIntervalSinceReferenceDate
                    let w = Double(max(unitWidth, 1))
                    let off = -CGFloat((t * speed).truncatingRemainder(dividingBy: w))
                    HStack(spacing: 0) {
                        ForEach(0..<10, id: \.self) { _ in unit }
                    }
                    .fixedSize()
                    .offset(x: unitWidth > 0 ? off : 0)
                }
            }
            .clipped()
            .background(bg)
            .overlay(alignment: .topLeading) {
                unit.hidden().background(
                    GeometryReader { g in
                        Color.clear.onAppear { unitWidth = g.size.width }
                    }
                )
                .frame(width: 0, height: 0, alignment: .topLeading)
            }
    }
}

struct GlitchText: View {
    let text: String
    var font: Font = Z.display(48)
    var color: Color = Z.text

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 0.07)) { tl in
            let tick = Int(tl.date.timeIntervalSinceReferenceDate * 14.3) % 46
            let glitch = tick < 3
            let jitter: [CGFloat] = [3, -4, 2]
            let dx: CGFloat = glitch ? jitter[tick] : 0
            ZStack(alignment: .leading) {
                Text(text).font(font).foregroundColor(Z.pink)
                    .offset(x: dx + 1.5, y: glitch ? -1 : 0)
                    .opacity(glitch ? 0.95 : 0.0)
                Text(text).font(font).foregroundColor(Z.cyan)
                    .offset(x: -dx - 1.5, y: glitch ? 1 : 0)
                    .opacity(glitch ? 0.95 : 0.0)
                Text(text).font(font).foregroundColor(color)
                    .offset(x: glitch ? dx / 2 : 0)
            }
            .fixedSize()
        }
    }
}

struct SkewTag: View {
    let text: String
    var bg: Color = Z.lime
    var fg: Color? = nil
    var size: CGFloat = 11

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .black))
            .foregroundColor(fg ?? (bg == Z.ink ? Z.paper : Z.ink))
            .lineLimit(1)
            .minimumScaleFactor(0.65)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(Parallelogram(slant: 5).fill(bg))
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct SectionHeader: View {
    let index: String
    let title: String
    let en: String
    var accent: Color = Z.lime

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Rectangle().fill(accent).frame(width: 4, height: 18)
            Text(title)
                .font(Z.heavy(17))
                .foregroundColor(Z.text)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

struct ScreenHeader: View {
    let en: String
    let zh: String
    let code: String
    var accent: Color = Z.lime

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(en).font(Z.display(46)).foregroundColor(Z.text)
            HStack(spacing: 8) {
                Parallelogram(slant: 4).fill(accent).frame(width: 18, height: 6)
                Text(zh).font(Z.heavy(15)).foregroundColor(Z.text.opacity(0.85))
            }
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
    }
}

// MARK: - Controls

struct ZButton: View {
    let title: String
    var sub: String = ""
    var color: Color = Z.lime
    var icon: String = "chevron.right.2"
    let action: () -> Void

    var body: some View {
        Button {
            Haptics.heavy()
            action()
        } label: {
            HStack(spacing: 12) {
                Text(title).font(Z.heavy(20)).skew()
                Spacer()
                Image(systemName: icon).font(.system(size: 22, weight: .black))
            }
            .foregroundColor(Z.ink)
            .padding(.horizontal, 22)
            .padding(.vertical, 14)
            .background(
                CutCornerShape.zzz(16)
                    .fill(color)
                    .shadow(color: color.opacity(0.35), radius: 10, y: 4)
            )
        }
        .buttonStyle(PressStyle())
    }
}

struct ZTextField: View {
    let placeholder: String
    @Binding var text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.crop.square.fill").foregroundColor(Z.green)
            TextField("", text: $text, prompt: Text(placeholder).foregroundColor(Z.dim))
                .font(Z.heavy(16))
                .foregroundColor(Z.text)
                .tint(Z.lime)
                .submitLabel(.done)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(CutCornerShape.zzz(10).fill(Z.panel2))
        .overlay(CutCornerShape.zzz(10).stroke(Z.line, lineWidth: 1.5))
    }
}

struct BirthWheel: View {
    @Binding var date: Date
    var lang: Lang = .ja

    private var range: ClosedRange<Date> {
        let cal = Calendar(identifier: .gregorian)
        let a = cal.date(from: DateComponents(year: 1900, month: 1, day: 1)) ?? Date.distantPast
        let b = cal.date(from: DateComponents(year: 2100, month: 12, day: 31)) ?? Date.distantFuture
        return a...b
    }

    var body: some View {
        DatePicker("", selection: $date, in: range, displayedComponents: .date)
            .datePickerStyle(.wheel)
            .labelsHidden()
            .environment(\.locale, lang.locale)
            .environment(\.calendar, Calendar(identifier: .gregorian))
            .colorScheme(.light)
            .frame(maxWidth: .infinity)
                        .background(CutCornerShape.zzz(12).fill(Z.panel2))
            .overlay(CutCornerShape.zzz(12).stroke(Z.line, lineWidth: 1.5))
    }
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxW = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowH: CGFloat = 0, width: CGFloat = 0
        for s in subviews {
            let raw = s.sizeThatFits(.unspecified)
            let sz = raw.width > maxW ? s.sizeThatFits(ProposedViewSize(width: maxW, height: nil)) : raw
            if x > 0 && x + sz.width > maxW {
                x = 0
                y += rowH + spacing
                rowH = 0
            }
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
            width = max(width, x - spacing)
        }
        return CGSize(width: proposal.width ?? width, height: y + rowH)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowH: CGFloat = 0
        for s in subviews {
            let raw = s.sizeThatFits(.unspecified)
            let sz = raw.width > bounds.width ? s.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil)) : raw
            if x > bounds.minX && x + sz.width > bounds.maxX {
                x = bounds.minX
                y += rowH + spacing
                rowH = 0
            }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            rowH = max(rowH, sz.height)
        }
    }
}

struct KeywordChips: View {
    let words: [String]
    var color: Color = Z.lime

    var body: some View {
        // 前三個關鍵字用強調色底；淺色底配黑字，深色底配白字，避免文字被蓋住
        let lightFill = color == Z.lime || color == Z.yellow || color == Z.panel2
        FlowLayout(spacing: 6) {
            ForEach(Array(words.enumerated()), id: \.offset) { i, w in
                Text(w)
                    .font(.system(size: 13, weight: i < 3 ? .black : .semibold))
                    .foregroundColor(i < 3 ? (lightFill ? Z.ink : Z.paper) : Z.text)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        Parallelogram(slant: 4).fill(i < 3 ? color : Z.panel2)
                    )
            }
        }
    }
}

// MARK: - Scaffold

struct ScreenScaffold<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                content
            }
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 130)
        }
    }
}

// MARK: - Mascot: 小電視機器人（原創）

struct TVBot: View {
    var size: CGFloat = 120
    var mood: Color = Z.lime

    var body: some View {
        TimelineView(.periodic(from: Date(), by: 0.05)) { tl in
            let t = tl.date.timeIntervalSinceReferenceDate
            let blink = Int(t * 20) % 70 < 3
            let bob = CGFloat(sin(t * 2.4)) * 3
            let look = CGFloat(sin(t * 0.7)) * size * 0.03
            ZStack {
                // 天線
                Path { p in
                    p.move(to: CGPoint(x: size * 0.40, y: size * 0.20))
                    p.addLine(to: CGPoint(x: size * 0.26, y: size * 0.03))
                    p.move(to: CGPoint(x: size * 0.60, y: size * 0.20))
                    p.addLine(to: CGPoint(x: size * 0.78, y: size * 0.05))
                }
                .stroke(Z.ink, style: StrokeStyle(lineWidth: size * 0.03, lineCap: .round))
                Circle().fill(Z.pink).frame(width: size * 0.08, height: size * 0.08).position(x: size * 0.26, y: size * 0.03)
                Circle().fill(mood).frame(width: size * 0.08, height: size * 0.08).position(x: size * 0.78, y: size * 0.05)
                    .opacity(Int(t * 2) % 2 == 0 ? 1 : 0.35)

                // 機身
                RoundedRectangle(cornerRadius: size * 0.16)
                    .fill(Z.panel2)
                    .overlay(RoundedRectangle(cornerRadius: size * 0.16).stroke(Z.ink, lineWidth: size * 0.035))
                    .frame(width: size, height: size * 0.74)
                    .position(x: size / 2, y: size * 0.57)

                // 螢幕
                ZStack {
                    RoundedRectangle(cornerRadius: size * 0.1).fill(Color.black)
                    HStack(spacing: size * 0.13) {
                        eye(blink: blink)
                        eye(blink: blink)
                    }
                    .offset(x: look)
                    Scanlines(opacity: 0.45, gap: 2.5)
                        .clipShape(RoundedRectangle(cornerRadius: size * 0.1))
                }
                .frame(width: size * 0.66, height: size * 0.5)
                .position(x: size * 0.42, y: size * 0.57)

                // 旋鈕
                VStack(spacing: size * 0.06) {
                    Circle().fill(Z.orange).frame(width: size * 0.11, height: size * 0.11)
                    Circle().fill(Z.dim).frame(width: size * 0.08, height: size * 0.08)
                    Capsule().fill(Z.dim).frame(width: size * 0.1, height: size * 0.03)
                    Capsule().fill(Z.dim).frame(width: size * 0.1, height: size * 0.03)
                }
                .position(x: size * 0.87, y: size * 0.56)

                // 腳
                HStack(spacing: size * 0.44) {
                    Capsule().fill(Z.ink).frame(width: size * 0.05, height: size * 0.1)
                    Capsule().fill(Z.ink).frame(width: size * 0.05, height: size * 0.1)
                }
                .position(x: size / 2, y: size * 0.97)
            }
            .frame(width: size, height: size * 1.02)
            .offset(y: bob)
        }
        .frame(width: size, height: size * 1.05)
    }

    private func eye(blink: Bool) -> some View {
        RoundedRectangle(cornerRadius: size * 0.03)
            .fill(mood)
            .frame(width: size * 0.1, height: blink ? size * 0.02 : size * 0.17)
            .shadow(color: mood, radius: 6)
    }
}

extension Lang {
    var locale: Locale {
        switch self {
        case .zh: return Locale(identifier: "zh_Hant_TW")
        case .en: return Locale(identifier: "en_GB")
        case .es: return Locale(identifier: "es_ES")
        case .it: return Locale(identifier: "it_IT")
        case .ja: return Locale(identifier: "ja_JP")
        }
    }
}

