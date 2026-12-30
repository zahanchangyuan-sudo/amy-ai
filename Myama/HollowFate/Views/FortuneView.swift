import SwiftUI

/// 運程：大運／流年／月運。
struct FortuneView: View {
    @EnvironmentObject var state: AppState
    let destiny: Destiny
    @State private var seg = min(max(Demo.segment, 0), 2)
    @State private var year = Calendar(identifier: .gregorian).component(.year, from: Date())
    @State private var detail: DetailItem?
    @State private var aspectsPeriod: LuckPeriod?

    private var thisYear: Int { Calendar(identifier: .gregorian).component(.year, from: Date()) }

    var body: some View {
        let t = state.t
        ScreenScaffold {
            ScreenHeader(en: "FORTUNE", zh: t("運程 · 大運／流年／月運", "Pillars · annual · monthly", "Pilares · anual · mensual", "Pilastri · annuale · mensile"),
                         code: "RADAR", accent: Z.yellow)

            ZSegment(titles: [t("大運", "Pillars", "Pilares", "Pilastri"),
                              t("流年", "Annual", "Anual", "Annuale"),
                              t("月運", "Monthly", "Mensual", "Mensile")],
                     selection: $seg, accent: Z.yellow)

            Group {
                switch seg {
                case 0: luckSection
                case 1: yearSection
                default: monthSection
                }
            }
            .id(seg)
            .transition(.opacity)
        }
        .sheet(item: $detail) { item in
            DetailSheet(item: item).environmentObject(state)
        }
        .sheet(item: $aspectsPeriod) { p in
            LuckAspectsView(period: p, destiny: destiny).environmentObject(state)
        }
    }

    // MARK: 大運

    private var luckSection: some View {
        let t = state.t
        let periods = destiny.luckPeriods(count: 11)
        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(index: "C", title: t("一生大運", "A lifetime of Pillars", "Pilares de toda una vida", "Pilastri di tutta una vita"),
                              en: "LIFETIME TIMELINE", accent: Z.orange)
                LuckTimeline(periods: periods, birthYear: destiny.birth.year, currentYear: thisYear) { p in
                    detail = DetailItem(row: p.row, triggers: .luck(p, in: destiny), context: t("大運 \(p.span)", "Pillar \(p.span)", "Pilar \(p.span)", "Pilastro \(p.span)"))
                }
            }
            .zPanel(Z.orange)

            ForEach(Array(periods.enumerated()), id: \.offset) { i, p in
                let now = p.contains(thisYear)
                SummaryCard(tag: now ? t("目前", "NOW", "AHORA", "ORA") : "",
                            title: p.span,
                            caption: t("\(p.length)年", "\(p.length) yrs", "\(p.length) años", "\(p.length) anni"),
                            row: p.row, lang: state.lang, accent: now ? Z.lime : Z.orange,
                            palaceHint: t("十二方面", "12 ASPECTS", "12 ASPECTOS", "12 ASPETTI")) {
                    detail = DetailItem(row: p.row, triggers: .luck(p, in: destiny), context: t("大運 \(p.span)", "Pillar \(p.span)", "Pilar \(p.span)", "Pilastro \(p.span)"))
                } onPalaceTap: {
                    aspectsPeriod = p
                }
                .popIn(Double(min(i, 6)) * 0.04)
            }
        }
    }

    // MARK: 流年

    private var yearSection: some View {
        let t = state.t
        let start = year
        let highlight = (thisYear >= start && thisYear < start + 12) ? thisYear - start : nil
        return VStack(alignment: .leading, spacing: 12) {
            YearStepper(year: $year, title: t("由這一年起算十二年", "TWELVE YEARS FROM", "DOCE AÑOS DESDE", "DODICI ANNI DA"),
                        lang: state.lang, birthYear: destiny.birth.year)
            ForEach(0..<12, id: \.self) { k in
                let y = start + k
                let r = destiny.year(y)
                Button {
                    Haptics.tap()
                    detail = DetailItem(row: r, triggers: .yearNatal(y, in: destiny), context: t("\(y) 流年", "\(y) annual", "\(y) anual", "\(y) annuale"))
                } label: {
                    RowLine(row: r, lang: state.lang, label: "\(y)", highlight: k == highlight)
                }
                .buttonStyle(PressStyle())
                .popIn(Double(k) * 0.025)
            }
        }
    }

    // MARK: 月運

    private var monthSection: some View {
        let t = state.t
        let months = destiny.monthChart(year: year)
        let thisMonth = Calendar(identifier: .gregorian).component(.month, from: Date())
        let highlight = year == thisYear ? thisMonth - 1 : nil
        return VStack(alignment: .leading, spacing: 12) {
            YearStepper(year: $year, title: t("選擇年份", "YEAR", "AÑO", "ANNO"),
                        lang: state.lang, birthYear: destiny.birth.year)
            ForEach(months) { mo in
                Button {
                    Haptics.tap()
                    detail = DetailItem(row: mo.row, context: t("\(year)年\(mo.month)月 月運", "\(t.month(mo.month)) \(year)", "\(t.month(mo.month)) \(year)", "\(t.month(mo.month)) \(year)"))
                } label: {
                    RowLine(row: mo.row, lang: state.lang, label: t.month(mo.month), highlight: mo.month - 1 == highlight, accent: Z.cyan)
                }
                .buttonStyle(PressStyle())
                .popIn(Double(mo.month) * 0.025)
            }
        }
    }
}

/// 一生大運的橫向時間軸。每段寬度與年數成比例，顏色是該段的判定。
struct LuckTimeline: View {
    @EnvironmentObject var state: AppState
    let periods: [LuckPeriod]
    let birthYear: Int
    let currentYear: Int
    let onTap: (LuckPeriod) -> Void

    private let unit: CGFloat = 15

    var body: some View {
        let t = state.t
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 6) {
                    ForEach(periods) { p in
                        let now = p.contains(currentYear)
                        let startAge = max(0, p.startYear - birthYear)
                        let endAge = max(0, p.endYear - birthYear)
                        Button {
                            Haptics.tap()
                            onTap(p)
                        } label: {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(verbatim: "\(p.startYear)")
                                    .font(Z.mono(10, now ? .heavy : .medium))
                                    .foregroundColor(now ? Z.green : Z.dim)
                                ZStack(alignment: .leading) {
                                    Parallelogram(slant: 8)
                                        .fill(p.row.reading.verdict.color)
                                        .frame(height: 48)
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(verbatim: "\(p.row.palace)")
                                            .font(Z.display(24))
                                        Text(p.row.reading.verdict.glyph(state.lang))
                                            .font(.system(size: 10, weight: .black))
                                    }
                                    .foregroundColor(Z.ink)
                                    .padding(.horizontal, 12)
                                }
                                .overlay(Parallelogram(slant: 8).stroke(now ? Z.ink : .clear, lineWidth: 3))
                                Text(t("\(startAge)–\(endAge)歲", "age \(startAge)–\(endAge)", "\(startAge)–\(endAge) años", "\(startAge)–\(endAge) anni"))
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundColor(Z.dim)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .frame(width: max(56, CGFloat(p.length) * unit))
                        }
                        .buttonStyle(PressStyle())
                        .id(p.startYear)
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 2)
            }
            .onAppear {
                if let now = periods.first(where: { $0.contains(currentYear) }) {
                    proxy.scrollTo(now.startYear, anchor: .center)
                }
            }
        }
    }
}

/// 一段大運的十二個方面：以該大運最後一年的年運為第一宮，往下接滿十二宮。
struct LuckAspectsView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) private var dismiss
    let period: LuckPeriod
    let destiny: Destiny

    var body: some View {
        let t = state.t
        let aspects = destiny.luckAspects(containing: period.startYear)
        NavigationStack {
            ZStack {
                ZBackground(accent: Z.orange)
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .top) {
                            ScreenHeader(en: "12 ASPECTS", zh: t("大運十二方面", "Twelve aspects", "Los doce aspectos", "I dodici aspetti"),
                                         code: period.span, accent: Z.orange)
                            Spacer()
                            CloseButton { dismiss() }
                        }

                        NavigationLink {
                            RowDetailView(row: period.row, triggers: .luck(period, in: destiny),
                                          context: t("大運 \(period.span)", "Pillar \(period.span)", "Pilar \(period.span)", "Pilastro \(period.span)"))
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(t("這一段大運的十二個方面", "The twelve aspects of this pillar", "Los doce aspectos de este pilar", "I dodici aspetti di questo pilastro"))
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(Z.dim)
                                RowLine(row: period.row, lang: state.lang, label: period.span, highlight: true, accent: Z.orange)
                            }
                            .zPanel(Z.orange)
                        }
                        .buttonStyle(PressStyle())

                        ForEach(aspects) { a in
                            NavigationLink {
                                RowDetailView(row: a.row, displayPalace: a.aspect,
                                              context: t("第\(a.aspect)個方面", "Aspect \(a.aspect)", "Aspecto \(a.aspect)", "Aspetto \(a.aspect)"))
                            } label: {
                                RowLine(row: a.row, lang: state.lang, palace: a.aspect, accent: Z.orange)
                            }
                            .buttonStyle(PressStyle())
                            .popIn(Double(a.aspect) * 0.03)
                        }
                    }
                    .padding(16)
                    .padding(.bottom, 30)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

