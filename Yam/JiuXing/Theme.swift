import SwiftUI

// 視覺風格：明亮的街頭潮流感——米白底、黑色粗斜體、螢光黃綠標籤、黑框貼紙式徽章、橘色點綴

enum Theme {
    /// 螢光黃綠（只作底色，文字用黑）
    static let gold = Color(red: 0.82, green: 1.00, blue: 0.00)
    /// 亮橘（強調文字、按鈕與選取狀態）
    static let orange = Color(red: 0.98, green: 0.42, blue: 0.05)
    static let ink = Color(red: 0.07, green: 0.07, blue: 0.08)
    static let card = Color.white
    static let inner = Color(red: 0.95, green: 0.95, blue: 0.93)
    static let line = Color.black.opacity(0.08)
    static let bg = Color(red: 0.95, green: 0.95, blue: 0.92)

    static func color(_ v: Verdict) -> Color {
        switch v {
        case .good: return Color(hex: 0x21986C)
        case .bad: return Color(red: 0.93, green: 0.23, blue: 0.26)
        case .upright: return Color(red: 0.16, green: 0.46, blue: 0.96)
        }
    }

    /// 九型人格：每一型一個顏色（5 型為橙色）
    static func enneagram(_ n: Int) -> Color {
        let hex: [UInt32] = [0x8C2F39, 0xA8466B, 0x8A6A2F, 0x5B3F8C, 0xFA6B0D, 0x1F6E6B, 0x1F4E8C, 0x3D3B4F, 0x3E6B48]
        return Color(hex: hex[(n - 1) % 9])
    }

    static func enneagramText(_ n: Int) -> Color { n == 5 ? ink : .white }

    static func color(_ e: Element) -> Color {
        switch e {
        case .fire: return Color(hex: 0xA93226)
        case .metal: return Color(hex: 0x5D6D7E)
        case .water: return Color(hex: 0x1B4F72)
        case .wood: return Color(hex: 0x2E6F6B)
        case .earth: return Color(hex: 0x4B3F72)
        }
    }

    /// 數字：粗斜體
    static func rounded(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: .heavy).italic()
    }

    /// 標題：最粗斜體
    static func heading(_ size: CGFloat) -> Font {
        .system(size: size, weight: .black).italic()
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// 圓角方塊
struct TileShape: InsettableShape {
    var radius: CGFloat = 14
    var inset: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        RoundedRectangle(cornerRadius: max(radius - inset, 0), style: .continuous)
            .path(in: rect.insetBy(dx: inset, dy: inset))
    }

    func inset(by amount: CGFloat) -> TileShape {
        var s = self
        s.inset += amount
        return s
    }
}

/// 米白底，右上角淡淡的斜紋
struct StreetBackground: View {
    var body: some View {
        // 斜紋底預先畫成一張圖，所有頁面共用，切分頁時不用重畫
        Theme.bg
            .overlay(alignment: .topLeading) { Image(uiImage: Self.image) }
            .clipped()
            .ignoresSafeArea()
    }

    private static let image: UIImage = {
        let size = UIScreen.main.bounds.size
        let format = UIGraphicsImageRendererFormat.preferred()
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { r in
            let ctx = r.cgContext
            ctx.setFillColor(UIColor(Theme.bg).cgColor)
            ctx.fill(CGRect(origin: .zero, size: size))
            var x: CGFloat = size.width * 0.35
            while x < size.width + 320 {
                ctx.move(to: CGPoint(x: x, y: 0))
                ctx.addLine(to: CGPoint(x: x - 320, y: 320))
                x += 14
            }
            ctx.setStrokeColor(UIColor.black.withAlphaComponent(0.035).cgColor)
            ctx.setLineWidth(1.2)
            ctx.strokePath()
        }
    }()
}

extension View {
    func card(padding: CGFloat = 20) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CardBackground(radius: 24))
    }

    /// 黑框貼紙效果
    func sticker(_ radius: CGFloat = 12, width: CGFloat = 1.5) -> some View {
        overlay(TileShape(radius: radius).strokeBorder(Theme.ink, lineWidth: width))
    }
}

/// 卡片底
struct CardBackground: View {
    var radius: CGFloat = 24
    var opacity: Double = 0.06
    var blur: CGFloat = 12
    var y: CGFloat = 4

    // 陰影預先畫成一張可拉伸的圖（九宮格），每張卡直接貼圖，捲動、切頁時完全不用即時算模糊
    var body: some View {
        let m = ShadowImage.margin(blur: blur, y: y)
        let cap = m + radius
        Image(uiImage: ShadowImage.image(radius: radius, blur: blur, y: y, opacity: opacity))
            .resizable(capInsets: EdgeInsets(top: cap, leading: cap, bottom: cap, trailing: cap), resizingMode: .stretch)
            .padding(-m)
    }
}

/// 卡片底圖快取：白色圓角板＋柔和陰影，每種尺寸只畫一次
private enum ShadowImage {
    private static var cache: [String: UIImage] = [:]

    static func margin(blur: CGFloat, y: CGFloat) -> CGFloat { blur * 2 + abs(y) }

    static func image(radius: CGFloat, blur: CGFloat, y: CGFloat, opacity: Double) -> UIImage {
        let key = "\(radius)|\(blur)|\(y)|\(opacity)"
        if let img = cache[key] { return img }
        let m = margin(blur: blur, y: y)
        let side = (m + radius) * 2 + 2
        let size = CGSize(width: side, height: side)
        let img = UIGraphicsImageRenderer(size: size).image { ctx in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: m, dy: m)
            let path = UIBezierPath(roundedRect: rect, cornerRadius: radius)
            ctx.cgContext.setShadow(offset: CGSize(width: 0, height: y), blur: blur * 2,
                                    color: UIColor.black.withAlphaComponent(opacity).cgColor)
            UIColor.white.setFill()
            path.fill()
        }
        cache[key] = img
        return img
    }
}

/// 螢光筆標籤：黑字配黃綠底，或反白
struct Marker: View {
    let text: String
    var dark = false

    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy).italic())
            .foregroundStyle(dark ? Theme.gold : Theme.ink)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(dark ? Theme.ink : Theme.gold, in: Capsule())
            .lineLimit(1)
            .minimumScaleFactor(0.55)
    }
}

/// 捲動頁面外框
struct Page<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                content
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 36)
        }
        .scrollIndicators(.hidden)
        .background(StreetBackground())
    }
}

struct SectionHeader: View {
    let title: String
    var trailing: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(title)
                .font(Theme.heading(24))
                .padding(.horizontal, 2)
                .background(alignment: .bottom) {
                    Theme.gold.frame(height: 9).offset(y: -2)
                }
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(.subheadline, design: .monospaced).weight(.bold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 14)
        .padding(.horizontal, 4)
    }
}

struct FooterNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 6)
    }
}

/// 宮位徽章：五行色圓角方塊，黑框
struct PalaceBadge: View {
    @Environment(\.lang) private var lang
    let palace: Int
    var size: CGFloat = 48
    var ringed = false

    var body: some View {
        let e = Element.of(palace)
        VStack(spacing: -2) {
            Text("\(palace)")
                .font(Theme.rounded(size * 0.42))
            Text(lang.element(e))
                .font(.system(size: size * 0.2, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 4)
        }
        .foregroundStyle(.white)
        .frame(width: size, height: size)
        .background(Theme.color(e), in: TileShape(radius: size * 0.3))
        .sticker(size * 0.3, width: 1.5)
        .padding(ringed ? 3 : 0)
        .background(ringed ? Theme.gold : .clear, in: TileShape(radius: size * 0.3 + 3))
    }
}

/// 判讀膠囊：好 8 因 12
struct VerdictPill: View {
    @Environment(\.lang) private var lang
    let reading: Reading

    var body: some View {
        VStack(alignment: .trailing, spacing: 3) {
            HStack(spacing: 5) {
                Text(lang.verdict(reading.verdict))
                Text("\(reading.result)")
                if lang == .zh {
                    Text(lang.t("causeShort")).fontWeight(.medium).opacity(0.85)
                    Text("\(reading.cause)")
                }
            }
            .font(.system(size: 14, weight: .heavy).italic())
            .foregroundStyle(.white)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Theme.color(reading.verdict), in: Capsule())
            if lang != .zh {
                Text("\(lang.t("causeShort")) \(reading.cause)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .fixedSize()
    }
}

/// 一列宮位：徽章、標籤、標題、關鍵詞摘要、判讀膠囊
struct PalaceRowView: View {
    @Environment(\.lang) private var lang
    let palace: Int
    var title: String? = nil
    var tag: String? = nil
    var reading: Reading? = nil
    var highlighted = false

    var body: some View {
        HStack(spacing: 14) {
            PalaceBadge(palace: palace, ringed: highlighted)
            VStack(alignment: .leading, spacing: 4) {
                if let tag {
                    Marker(text: tag, dark: !highlighted)
                }
                Text(title ?? lang.palaceTitle(palace))
                    .font(.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.65)
                    .fixedSize(horizontal: false, vertical: true)
                Text(lang.summary(palace, count: 3))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            .layoutPriority(1)
            Spacer(minLength: 6)
            if let reading {
                VerdictPill(reading: reading)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 13)
        .background(highlighted ? Theme.gold.opacity(0.22) : .clear)
        .contentShape(Rectangle())
    }
}

/// 圓角分組容器，列之間加分隔線
struct GroupedRows<Item, Row: View>: View {
    let items: [Item]
    let dividerInset: CGFloat
    let row: (Item) -> Row

    init(_ items: [Item], dividerInset: CGFloat = 78, @ViewBuilder row: @escaping (Item) -> Row) {
        self.items = items
        self.dividerInset = dividerInset
        self.row = row
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { i, item in
                row(item)
                if i < items.count - 1 {
                    Divider().padding(.horizontal, 20)
                }
            }
        }
        .background(Theme.card)
        .clipShape(TileShape(radius: 24))
        .background(CardBackground(radius: 24))
    }
}

/// 運勢卡：標題、副標、宮位、判讀、果與因、關鍵詞
struct FortuneCard: View {
    @Environment(\.lang) private var lang
    let title: String
    let subtitle: String
    let row: PalaceRow
    var highlighted = false
    var footer: String? = nil
    /// 設定後，左邊徽章與右邊判讀膠囊各自可以點
    var onBadge: (() -> Void)? = nil
    var onPill: (() -> Void)? = nil

    var body: some View {
        let r = row.reading
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(Theme.heading(20))
                    Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer()
                if highlighted {
                    Marker(text: "NOW")
                }
            }
            HStack(spacing: 14) {
                tappable(onBadge) { PalaceBadge(palace: row.palace) }
                Text(lang.palaceTitle(row.palace))
                    .font(.headline)
                    .lineLimit(2)
                    .minimumScaleFactor(0.65)
                    .layoutPriority(1)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 6)
                tappable(onPill) { VerdictPill(reading: r) }
            }
            Text("\(lang.t("resultShort")) \(lang.palaceTitle(r.result))　·　\(lang.t("cause")) \(lang.palaceTitle(r.cause))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Text(lang.summary(r.result, count: 4))
                .font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
            if let footer {
                HStack(spacing: 6) {
                    Text(footer).font(.subheadline.weight(.bold)).foregroundStyle(Theme.orange)
                    Image(systemName: "arrow.right").font(.caption.weight(.heavy)).foregroundStyle(Theme.orange)
                }
            }
        }
        .card(padding: 20)
        .overlay(
            TileShape(radius: 24).strokeBorder(Theme.ink, lineWidth: highlighted ? 2 : 0)
        )
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func tappable<V: View>(_ action: (() -> Void)?, @ViewBuilder _ content: () -> V) -> some View {
        if let action {
            Button(action: action) {
                content()
                    .padding(6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressStyle())
            .padding(-6)
        } else {
            content()
        }
    }
}

/// 按下時立即縮小回饋
struct PressStyle: ButtonStyle {
    var scale: CGFloat = 0.9

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.18, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - 詳細頁

struct DetailItem: Identifiable {
    let id = UUID()
    let title: String
    let palace: Int
    let reading: Reading
}

struct DetailSheet: View {
    let item: DetailItem

    var body: some View {
        ReadingDetail(tag: item.title, palace: item.palace, reading: item.reading)
    }
}

/// 宮位詳細頁：標頭、因 → 果、額外段落（引動）、果／因／發生在的含義
/// 以半高彈出，可往上滑看完整內容，右上角「完成」關閉
struct ReadingDetail<Extra: View>: View {
    @Environment(\.lang) private var lang
    let tag: String
    let palace: Int
    let reading: Reading
    let extra: Extra

    init(tag: String, palace: Int, reading: Reading, @ViewBuilder extra: () -> Extra) {
        self.tag = tag
        self.palace = palace
        self.reading = reading
        self.extra = extra()
    }

    var body: some View {
        NavigationStack {
            Page {
                HStack(spacing: 14) {
                    PalaceBadge(palace: palace, size: 56)
                    VStack(alignment: .leading, spacing: 5) {
                        Marker(text: tag, dark: true)
                        Text(lang.palaceTitle(palace))
                            .font(Theme.heading(22))
                            .lineLimit(2)
                            .minimumScaleFactor(0.6)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 6)
                    VerdictPill(reading: reading)
                }
                .card(padding: 18)

                CauseFlowCard(palace: palace, reading: reading)

                extra

                KeywordSection(title: "\(lang.t("resultShort")) — \(lang.palaceTitle(reading.result))",
                               note: lang.t("resultNote"), palace: reading.result)
                KeywordSection(title: "\(lang.t("cause")) — \(lang.palaceTitle(reading.cause))",
                               note: lang.t("causeNote"), palace: reading.cause)
                KeywordSection(title: "\(lang.t("selfPalace")) — \(lang.palace(palace))",
                               note: lang.t("selfNote"), palace: palace)
            }
            .navigationTitle("\(lang.palace(palace)) \(lang.readingText(reading))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { DoneButton() }
        }
        .presentationDetents([.medium, .large])
    }
}

extension ReadingDetail where Extra == EmptyView {
    init(tag: String, palace: Int, reading: Reading) {
        self.init(tag: tag, palace: palace, reading: reading) { EmptyView() }
    }
}

/// 彈出頁右上角的「完成」
struct DoneButton: ToolbarContent {
    @Environment(\.lang) private var lang
    @Environment(\.dismiss) private var dismiss

    var body: some ToolbarContent {
        ToolbarItem(placement: .confirmationAction) {
            Button(lang.t("done")) { dismiss() }.fontWeight(.semibold)
        }
    }
}

/// 因 → 果，發生在哪一宮
struct CauseFlowCard: View {
    @Environment(\.lang) private var lang
    let palace: Int
    let reading: Reading

    var body: some View {
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 8) {
                node(lang.t("cause"), reading.cause)
                Image(systemName: "arrow.right")
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(.secondary)
                    .padding(.top, 44)
                node(lang.t("resultShort"), reading.result)
            }
            Text(lang.happensIn(palace))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 20)
    }

    private func node(_ label: String, _ p: Int) -> some View {
        VStack(spacing: 8) {
            Text(label).font(.caption.weight(.bold)).foregroundStyle(.secondary)
            PalaceBadge(palace: p, size: 60)
            Text(ContentData.palaces[lang.index][p - 1].0)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.65)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 標題、說明與宮位關鍵詞
struct KeywordSection: View {
    @Environment(\.lang) private var lang
    let title: String
    let note: String
    let palace: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(Theme.heading(20))
            Text(note).font(.subheadline).foregroundStyle(.secondary)
            Text(lang.keywords(palace).joined(separator: lang.listSeparator))
                .font(.body)
                .lineSpacing(5)
                .padding(.top, 8)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card(padding: 20)
    }
}

struct MeaningCard: View {
    @Environment(\.lang) private var lang
    var label: String? = nil
    let palace: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                PalaceBadge(palace: palace, size: 44)
                VStack(alignment: .leading, spacing: 4) {
                    if let label {
                        Marker(text: label)
                    }
                    Text(lang.palaceTitle(palace)).font(.headline).lineLimit(2).minimumScaleFactor(0.65).fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Text(lang.element(Element.of(palace)))
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.secondary)
            }
            Text(lang.keywords(palace).joined(separator: lang.listSeparator))
                .font(.body)
                .foregroundStyle(.secondary)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }
}
