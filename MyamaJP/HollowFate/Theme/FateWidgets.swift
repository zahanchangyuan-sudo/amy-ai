import SwiftUI

// 命盤相關的共用元件。只呈現結果：第幾宮、好／正／壞、果與因、宮位含義。

struct VerdictBadge: View {
    let reading: Reading
    let lang: Lang
    var scale: CGFloat = 1

    var body: some View {
        let t = T(lang)
        HStack(alignment: .lastTextBaseline, spacing: 3 * scale) {
            Text(reading.verdict.glyph(lang))
                .font(.system(size: 17 * scale, weight: .black))
                .foregroundColor(Z.ink)
                .padding(.horizontal, 6 * scale)
                .padding(.vertical, 1)
                .background(Parallelogram(slant: 4 * scale).fill(reading.verdict.color))
                .alignmentGuide(.lastTextBaseline) { d in d[.bottom] - 3 * scale }
            Text(verbatim: "\(reading.result)")
                .font(Z.display(38 * scale))
                .foregroundColor(reading.verdict.color)
            Text(t.causeParticle)
                .font(.system(size: 11 * scale, weight: .heavy))
                .foregroundColor(Z.dim)
            Text(verbatim: "\(reading.cause)")
                .font(Z.display(24 * scale))
                .foregroundColor(Z.text)
        }
        .fixedSize()
    }
}

struct ElementTag: View {
    let element: Element
    let lang: Lang
    var compact = false

    var body: some View {
        if (lang == .zh || lang == .ja) {
            Text(element.rawValue)
                .font(.system(size: compact ? 10 : 12, weight: .black))
                .foregroundColor(Z.ink)
                .frame(width: compact ? 17 : 22, height: compact ? 17 : 22)
                .background(Circle().fill(element.color))
        } else {
            Text(element.name(lang).uppercased())
                .font(.system(size: compact ? 7 : 9, weight: .black))
                .foregroundColor(Z.ink)
                .lineLimit(1)
                .padding(.horizontal, 5)
                .frame(height: compact ? 15 : 19)
                .background(Capsule().fill(element.color))
                .fixedSize()
        }
    }
}

/// 宮位標記：斜切色塊裡的宮位數字，下面一行是五行。
struct PalaceMark: View {
    let palace: Int
    let lang: Lang
    var size: CGFloat = 46
    var highlight = false

    var body: some View {
        let e = Element.of(palace: palace)
        VStack(spacing: 0) {
            Text(verbatim: "\(palace)")
                .font(Z.display(size * 0.55))
                .foregroundColor(Z.text)
            Text(e.name(lang))
                .font(.system(size: (lang == .zh || lang == .ja) ? size * 0.2 : size * 0.15, weight: .heavy))
                .foregroundColor(e.color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(width: size, height: size)
        .background(CutCornerShape(tl: 0, tr: size * 0.22, br: 0, bl: size * 0.22).fill(Z.panel2))
        .overlay(CutCornerShape(tl: 0, tr: size * 0.22, br: 0, bl: size * 0.22)
            .stroke(highlight ? Z.lime : e.color.opacity(0.7), lineWidth: highlight ? 2.5 : 1.5))
    }
}

struct PillarChip: View {
    let label: String
    let value: Int
    var color: Color = Z.text
    var raw: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            Text(label).font(.system(size: 9, weight: .heavy)).foregroundColor(Z.dim).lineLimit(1).minimumScaleFactor(0.65)
            if let raw = raw {
                Text(verbatim: raw).font(Z.mono(9)).foregroundColor(Z.dim.opacity(0.8))
            }
            Text(verbatim: "\(value)").font(Z.display(26)).foregroundColor(color)
        }
        .frame(minWidth: 40)
        .padding(.vertical, 4)
        .padding(.horizontal, 4)
        .background(CutCornerShape(tl: 0, tr: 8, br: 0, bl: 8).fill(Z.panel2))
        .overlay(CutCornerShape(tl: 0, tr: 8, br: 0, bl: 8).stroke(Z.line, lineWidth: 1))
    }
}

// MARK: - 十二宮列表（一列一宮）

struct PalaceList: View {
    let rows: [PalaceRow]
    let lang: Lang
    var highlightIndex: Int? = nil
    var accent: Color = Z.lime
    var label: (Int) -> String? = { _ in nil }
    let onTap: (Int, PalaceRow) -> Void

    var body: some View {
        VStack(spacing: 8) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, r in
                Button {
                    Haptics.tap()
                    onTap(i, r)
                } label: {
                    RowLine(row: r, lang: lang, label: label(i), highlight: i == highlightIndex, accent: accent)
                }
                .buttonStyle(PressStyle())
                .popIn(Double(i) * 0.03)
            }
        }
    }
}

/// 列表中的一列（流年、月運、大運十二方面、引動）。
struct RowLine: View {
    let row: PalaceRow
    let lang: Lang
    /// 用哪一宮去讀（預設就是這一列的宮位）。
    var palace: Int? = nil
    var label: String? = nil
    var highlight = false
    var accent: Color = Z.lime

    var body: some View {
        let t = T(lang)
        let p = palace ?? row.palace
        HStack(spacing: 10) {
            PalaceMark(palace: p, lang: lang, size: 44, highlight: highlight)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    if let label = label {
                        Text(verbatim: label)
                            .font(Z.display(18))
                            .foregroundColor(highlight ? Z.ink : Z.text)
                            .padding(.horizontal, highlight ? 6 : 0)
                            .background(Parallelogram(slant: 4).fill(highlight ? accent : .clear))
                    }
                    Text(Palace.shortName(p, lang: lang))
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(Z.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Text(Palace.brief(p, lang: lang))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Z.dim)
                    .lineLimit(2)
            }
            Spacer(minLength: 4)
            VerdictBadge(reading: row.reading, lang: lang, scale: 0.8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            CutCornerShape(tl: 0, tr: 12, br: 0, bl: 12)
                .fill(highlight ? accent.opacity(0.10) : Z.panel.opacity(0.94))
        )
        .overlay(
            CutCornerShape(tl: 0, tr: 12, br: 0, bl: 12)
                .stroke(highlight ? accent : Z.line.opacity(0.6), lineWidth: highlight ? 1.5 : 1)
        )
        .contentShape(Rectangle())
    }
}

/// 「某一段時間走哪一宮」的摘要卡。
struct SummaryCard: View {
    let tag: String
    let title: String
    let caption: String?
    let row: PalaceRow
    let lang: Lang
    var accent: Color = Z.lime
    var palaceHint: String? = nil
    let onTap: () -> Void
    /// 點左邊宮位標記時要做的事（大運：開十二方面）。沒給就跟整張卡一樣。
    var onPalaceTap: (() -> Void)? = nil

    var body: some View {
        let t = T(lang)
        let vc = row.reading.verdict.color
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if !tag.isEmpty {
                    SkewTag(text: tag, bg: accent)
                }
                Text(verbatim: title).font(Z.heavy(15)).foregroundColor(Z.text).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                if let caption = caption {
                    Text(verbatim: caption).font(Z.mono(10)).foregroundColor(Z.dim).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            HStack(spacing: 12) {
                VStack(spacing: 3) {
                    PalaceMark(palace: row.palace, lang: lang, size: 52)
                    if let hint = palaceHint {
                        Text(hint)
                            .font(.system(size: 8, weight: .black))
                            .foregroundColor(Z.ink)
                            .padding(.horizontal, 4)
                            .background(Parallelogram(slant: 2).fill(accent))
                            .lineLimit(1)
                            .fixedSize()
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture {
                    Haptics.tap()
                    if let tap = onPalaceTap { tap() } else { onTap() }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(t.palaceNamed(row.palace))
                        .font(Z.heavy(16))
                        .foregroundColor(Z.text)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 4)
                VerdictBadge(reading: row.reading, lang: lang, scale: 1.0)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("\(t.effectWord) \(t.palaceNamed(row.reading.result))  ◂  \(t.causeWord) \(t.palaceNamed(row.reading.cause))")
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundColor(vc)
                    .fixedSize(horizontal: false, vertical: true)
                Text(Palace.brief(row.reading.result, lang: lang))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(Z.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Parallelogram(slant: 0).fill(vc.opacity(0.08)))
            .overlay(alignment: .leading) { Rectangle().fill(vc).frame(width: 3) }
        }
        .zPanel(vc)
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.tap()
            onTap()
        }
    }
}

/// 年份加減器。
struct YearStepper: View {
    @Binding var year: Int
    let title: String
    let lang: Lang
    var birthYear: Int? = nil

    private var thisYear: Int { Calendar(identifier: .gregorian).component(.year, from: Date()) }

    var body: some View {
        let t = T(lang)
        HStack(spacing: 10) {
            stepButton("chevron.left") { year -= 1 }
            VStack(spacing: 0) {
                Text(title).font(Z.mono(9)).foregroundColor(Z.dim).lineLimit(1)
                Text(verbatim: "\(year)").font(Z.display(34)).foregroundColor(Z.text)
                if let b = birthYear, year >= b {
                    Text(t("\(year - b)歳", "age \(year - b)", "\(year - b) años", "\(year - b) anni"))
                        .font(Z.mono(9))
                        .foregroundColor(Z.dim)
                }
            }
            .frame(maxWidth: .infinity)
            stepButton("chevron.right") { year += 1 }
        }
        .padding(10)
        .background(CutCornerShape.zzz(12).fill(Z.panel))
        .overlay(CutCornerShape.zzz(12).stroke(Z.line, lineWidth: 1.5))
        .overlay(alignment: .topTrailing) {
            if year != thisYear {
                Button {
                    Haptics.tap()
                    withAnimation { year = thisYear }
                } label: {
                    Text(t("回到今年", "NOW", "HOY", "OGGI"))
                        .font(.system(size: 11, weight: .black))
                        .foregroundColor(Z.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Parallelogram(slant: 4).fill(Z.yellow))
                }
                .offset(x: -6, y: -10)
            }
        }
    }

    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button {
            Haptics.tap()
            withAnimation(.easeInOut(duration: 0.15)) { action() }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .black))
                .foregroundColor(Z.paper)
                .frame(width: 42, height: 42)
                .background(Parallelogram(slant: 6).fill(Z.ink))
        }
        .buttonStyle(PressStyle())
    }
}

/// 分段切換（大運／流年／月運）。
struct ZSegment: View {
    let titles: [String]
    @Binding var selection: Int
    var accent: Color = Z.lime

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(titles.enumerated()), id: \.offset) { i, title in
                let on = i == selection
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selection = i }
                } label: {
                    Text(title)
                        .font(Z.heavy(14))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundColor(on ? Z.ink : Z.dim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Parallelogram(slant: 9).fill(on ? accent : Z.panel2))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

