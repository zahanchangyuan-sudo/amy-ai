import SwiftUI

/// 一宮詳情（以 sheet 開啟，裡面可以再點進引動的宮位）。
struct DetailSheet: View {
    let item: DetailItem

    var body: some View {
        NavigationStack {
            RowDetailView(row: item.row, displayPalace: item.displayPalace,
                          triggers: item.triggers, context: item.context, isRoot: true)
        }
    }
}

/// 單列的完整判讀：宮位、三柱、好／正／壞、因 → 果、引動、各宮含義。
struct RowDetailView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    let row: PalaceRow
    var displayPalace: Int? = nil
    var triggers: TriggerList? = nil
    var context: String = ""
    var isRoot = false

    private var palace: Int { displayPalace ?? row.palace }

    var body: some View {
        let t = state.t
        let lang = state.lang
        let r = row.reading
        let vc = r.verdict.color
        ZStack {
            ZBackground(accent: vc)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top, spacing: 8) {
                        if !context.isEmpty {
                            SkewTag(text: context, bg: Z.ink, size: 12)
                        }
                        Spacer()
                        CloseButton(icon: isRoot ? "xmark" : "chevron.left") { dismiss() }
                    }

                    // 頂部：宮位大字、宮名、五行
                    HStack(alignment: .center, spacing: 10) {
                        ZStack {
                            Text(String(format: "%02d", palace)).font(Z.display(110)).foregroundColor(Z.pink.opacity(0.8)).offset(x: 5, y: 5)
                            Text(String(format: "%02d", palace)).font(Z.display(110)).foregroundColor(vc)
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            Text(Palace.shortName(palace, lang: lang))
                                .font(Z.heavy((lang == .zh || lang == .ja) ? 30 : 24))
                                .foregroundColor(Z.text)
                                .skew()
                                .minimumScaleFactor(0.6)
                                .lineLimit(2)
                            HStack(spacing: 6) {
                                ElementTag(element: Element.of(palace: palace), lang: lang)
                                Text(t.palace(palace)).font(Z.mono(11)).foregroundColor(Z.dim)
                            }
                        }
                    }
                    .popIn()

                    HStack {
                        VerdictBadge(reading: r, lang: lang, scale: 1.5)
                        Spacer()
                        if lang != .zh && lang != .ja {
                            Text(t.verdict(r.verdict).uppercased())
                                .font(Z.display(22))
                                .foregroundColor(vc)
                        }
                    }
                    .popIn(0.04)

                    CauseEffectFlow(row: row, palace: palace)
                        .popIn(0.07)

                    // 沒有引動就整張卡不顯示
                    if let triggers = triggers, !triggers.items.isEmpty {
                        TriggerCard(triggers: triggers)
                            .popIn(0.09)
                    }

                    meaning("02", "\(t.effectWord) — \(t.palaceNamed(r.result))",
                            t("事情呈現出來的樣子", "How it shows up", "Cómo se manifiesta", "Come si manifesta"),
                            r.result, vc)
                        .popIn(0.1)
                    meaning("03", "\(t.causeWord) — \(t.palaceNamed(r.cause))",
                            t("事情背後的起因", "What lies behind it", "Qué hay detrás", "Che cosa c'è dietro"),
                            r.cause, Z.cyan)
                        .popIn(0.12)
                    meaning("04", t("宮位本身", "The palace itself", "El palacio en sí", "Il palazzo in sé") + " — " + t.palace(palace),
                            t("這件事發生的場域", "The arena it plays out in", "El terreno donde ocurre", "L'ambito in cui si svolge"),
                            palace, Z.ink)
                        .popIn(0.14)
                }
                .padding(16)
                .padding(.bottom, 30)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func meaning(_ idx: String, _ title: String, _ sub: String, _ p: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(index: idx, title: title, en: sub, accent: color)
            KeywordChips(words: Palace.keywords(p, lang: state.lang), color: color)
        }
        .zPanel(color)
    }
}

/// 因 → 果 的小圖。
struct CauseEffectFlow: View {
    @EnvironmentObject var state: AppState
    let row: PalaceRow
    let palace: Int

    var body: some View {
        let t = state.t
        VStack(spacing: 12) {
            SectionHeader(index: "01", title: t("因 → 果", "Cause → Effect", "Causa → Efecto", "Causa → Effetto"),
                          en: "原因 ▸ 結果", accent: row.reading.verdict.color)
            HStack(alignment: .center, spacing: 8) {
                node(row.reading.cause, t.causeWord, Z.cyan)
                VStack(spacing: 6) {
                    // phase 3：可見區內恰 4 條完整斜紋，左右邊距各 5 對稱，
                    // 斜紋邊界不與裁切邊重合，避免右端抗鋸齒細殘線
                    HazardStripes(a: row.reading.verdict.color, b: .clear, width: 8, phase: 3)
                        .frame(width: 80, height: 14)
                        .clipShape(Parallelogram(slant: 14))
                    Image(systemName: "chevron.right.2")
                        .font(.system(size: 24, weight: .black))
                        .foregroundColor(row.reading.verdict.color)
                }
                .frame(width: 84)
                node(row.reading.result, t.effectWord, row.reading.verdict.color)
            }
            .frame(maxWidth: .infinity)
            Text(t("\(t.palaceNamed(palace))で起こる", "playing out in \(t.palaceNamed(palace))",
                   "ocurre en \(t.palaceNamed(palace))", "si svolge in \(t.palaceNamed(palace))"))
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Z.dim)
                .frame(maxWidth: .infinity)
                .multilineTextAlignment(.center)
        }
        .zPanel(row.reading.verdict.color)
    }

    private func node(_ p: Int, _ caption: String, _ color: Color) -> some View {
        VStack(spacing: 5) {
            Text(caption.uppercased())
                .font(.system(size: 10, weight: .black))
                .foregroundColor(Z.ink)
                .padding(.horizontal, 8)
                .background(Parallelogram(slant: 4).fill(color))
            PalaceMark(palace: p, lang: state.lang, size: 56)
            Text(Palace.shortName(p, lang: state.lang))
                .font(.system(size: 12, weight: .heavy))
                .foregroundColor(Z.text)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: 110)
        }
        .frame(maxWidth: .infinity)
    }
}

/// 引動的那幾宮。每一項可點開看那一宮的詳情。
struct TriggerCard: View {
    @EnvironmentObject var state: AppState
    let triggers: TriggerList

    var body: some View {
        let t = state.t
        let title: String = {
            switch triggers.kind {
            case .luckAspects:
                return t("引動大運", "Pillar aspects triggered", "Aspectos del pilar activados", "Aspetti del pilastro attivati")
            case .natal:
                return t("引動本命", "Natal palaces triggered", "Palacios natales activados", "Palazzi natali attivati")
            }
        }()
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "bolt.fill")
                    .font(.system(size: 14, weight: .black))
                    .foregroundColor(Z.ink)
                    .frame(width: 26, height: 26)
                    .background(Parallelogram(slant: 4).fill(Z.orange))
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(Z.heavy(16)).foregroundColor(Z.text)
                    Text(verbatim: triggers.span ?? "トリガー").font(Z.mono(9)).foregroundColor(Z.orange)
                }
                Spacer()
            }
            ForEach(Array(triggers.items.enumerated()), id: \.offset) { _, item in
                NavigationLink {
                    RowDetailView(row: item.row, displayPalace: item.palace, context: title)
                } label: {
                    RowLine(row: item.row, lang: state.lang, palace: item.palace, accent: Z.orange)
                }
                .buttonStyle(PressStyle())
            }
        }
        .zPanel(Z.orange)
    }
}

// MARK: - 九型人格

struct EnneagramDetailView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    @State var type: Int

    var body: some View {
        let lang = state.lang
        let t = state.t
        let accent = Z.typeColor(type)
        ZStack {
            ZBackground(accent: accent)
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        SkewTag(text: "エニアグラム", bg: Z.ink)
                        Spacer()
                        CloseButton { dismiss() }
                    }
                    HStack(alignment: .center, spacing: 14) {
                        ZStack {
                            Text(verbatim: "\(type)").font(Z.display(160)).foregroundColor(Z.pink).offset(x: 7, y: 7)
                            Text(verbatim: "\(type)").font(Z.display(160)).foregroundColor(accent)
                        }
                        .frame(height: 150)
                        VStack(alignment: .leading, spacing: 6) {
                            SkewTag(text: Enneagram.label(type, lang: lang), bg: accent)
                            Text(Enneagram.name(type, lang: lang))
                                .font(Z.heavy((lang == .zh || lang == .ja) ? 30 : 24))
                                .foregroundColor(Z.text)
                                .skew()
                                .minimumScaleFactor(0.6)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(Enneagram.tagline(type, lang: lang))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(accent)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .popIn()

                    // 九型切換
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(1...Enneagram.count, id: \.self) { n in
                                Button {
                                    Haptics.tap()
                                    withAnimation(.easeInOut(duration: 0.2)) { type = n }
                                } label: {
                                    Text(verbatim: "\(n)")
                                        .font(Z.display(22))
                                        .foregroundColor(n == type ? Z.ink : Z.typeColor(n))
                                        .frame(width: 38, height: 38)
                                        .background(Parallelogram(slant: 6).fill(n == type ? Z.typeColor(n) : Z.panel2))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(index: "00", title: t("人格概述", "Overview", "Resumen", "Panoramica"), en: "概要", accent: accent)
                        Text(Enneagram.summary(type, lang: lang))
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(Z.text.opacity(0.92))
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .zPanel(accent)

                    ForEach(0..<Enneagram.sectionCount, id: \.self) { i in
                        let color = sectionColor(i, accent)
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(index: String(format: "%02d", i + 1),
                                          title: Enneagram.sectionTitle(i, lang: lang),
                                          en: "ファイル \(type)-\(i + 1)", accent: color)
                            ForEach(Array(Enneagram.section(type, i, lang: lang).enumerated()), id: \.offset) { k, line in
                                HStack(alignment: .top, spacing: 10) {
                                    Text(String(format: "%02d", k + 1))
                                        .font(Z.display(18))
                                        .foregroundColor(color)
                                        .frame(width: 24, alignment: .leading)
                                    Text(line)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(Z.text.opacity(0.9))
                                        .lineSpacing(4)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        .zPanel(color)
                    }
                }
                .id(type)
                .padding(16)
                .padding(.bottom, 30)
            }
        }
    }

    /// 段落的強調色：成長偏綠、壓力與不健康偏粉紅，其餘用該型代表色。
    private func sectionColor(_ i: Int, _ accent: Color) -> Color {
        let title = Enneagram.sectionTitle(i, lang: .zh)
        if title.contains("不健康") || title.contains("壓力") { return Z.pink }
        if title.contains("健康") || title.contains("提升") || title.contains("安定") { return Z.lime }
        return accent
    }
}

/// 命盤／今日頁上的九型人格入口。
struct EnneagramCard: View {
    @EnvironmentObject var state: AppState
    let lifeNumber: Int
    @State private var showing = false

    var body: some View {
        let lang = state.lang
        let t = state.t
        let type = Enneagram.type(forLifeNumber: lifeNumber)
        let accent = Z.typeColor(type)
        Button {
            Haptics.tap()
            showing = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Text(verbatim: "\(type)").font(Z.display(96)).foregroundColor(Z.pink).offset(x: 5, y: 5)
                    Text(verbatim: "\(type)").font(Z.display(96)).foregroundColor(accent)
                }
                .frame(width: 64, height: 96)
                VStack(alignment: .leading, spacing: 5) {
                    SkewTag(text: t("九型人格", "ENNEAGRAM", "ENEAGRAMA", "ENNEAGRAMMA") + " · " + Enneagram.label(type, lang: lang), bg: Z.ink)
                    Text(Enneagram.name(type, lang: lang))
                        .font(Z.heavy((lang == .zh || lang == .ja) ? 26 : 20))
                        .foregroundColor(Z.text)
                        .skew()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(Enneagram.tagline(type, lang: lang))
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(accent)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .zPanel(accent)
        }
        .buttonStyle(PressStyle())
        .sheet(isPresented: $showing) {
            EnneagramDetailView(type: type)
                .environmentObject(state)
        }
    }
}

