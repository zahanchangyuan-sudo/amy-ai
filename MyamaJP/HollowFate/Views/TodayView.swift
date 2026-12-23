import SwiftUI

/// 今日：白天／晚上日運、當月月運、今年流年、當前大運。
struct TodayView: View {
    @EnvironmentObject var state: AppState
    let owner: Profile
    let destiny: Destiny
    @State private var date = Date()
    @State private var detail: DetailItem?
    @State private var aspectsPeriod: LuckPeriod?

    private var cal: Calendar { Calendar(identifier: .gregorian) }

    var body: some View {
        let t = state.t
        let lang = state.lang
        let c = cal.dateComponents([.year, .month, .day], from: date)
        let y = c.year ?? 2026, m = c.month ?? 1, d = c.day ?? 1
        let fortune = destiny.dayFortune(month: m, day: d)
        let yearRow = destiny.year(y)
        let monthRow = destiny.month(m, year: y).row
        let luck = destiny.luckPeriod(containing: y)
        let type = Enneagram.type(forLifeNumber: destiny.lifeNumber)
        let accent = Z.typeColor(type)

        ScreenScaffold {
            ScreenHeader(en: "今日", zh: t("今日運勢", "Today's reading", "Lectura de hoy", "Lettura di oggi"),
                         code: "NO.\(String(format: "%02d", type))", accent: accent)

            ProxyCard(owner: owner, destiny: destiny, year: y)
                .popIn()

            DateStrip(date: $date)

            DayNightCard(fortune: fortune, month: m, day: d)
                .popIn(0.04)

            SummaryCard(tag: t("月運", "MONTH", "MES", "MESE"),
                        title: t("\(m)月の月運", "\(t.month(m)) — monthly luck", "\(t.month(m)) — suerte mensual", "\(t.month(m)) — sorte mensile"),
                        caption: t("\(y)年\(m)月", "Month \(m) of \(y)", "Mes \(m) de \(y)", "Mese \(m) del \(y)"),
                        row: monthRow, lang: lang, accent: Z.cyan) {
                detail = DetailItem(row: monthRow, context: t("\(y)年\(m)月の月運", "\(t.month(m)) \(y)", "\(t.month(m)) \(y)", "\(t.month(m)) \(y)"))
            }
            .popIn(0.06)

            SummaryCard(tag: t("流年", "YEAR", "AÑO", "ANNO"),
                        title: t("\(y)年の流年", "\(y) — annual luck", "\(y) — suerte anual", "\(y) — sorte annuale"),
                        caption: t("整年的運勢", "The whole year", "Todo el año", "Tutto l'anno"),
                        row: yearRow, lang: lang, accent: Z.lime) {
                detail = DetailItem(row: yearRow, triggers: .yearNatal(y, in: destiny), context: t("\(y)年 流年", "\(y) annual", "\(y) anual", "\(y) annuale"))
            }
            .popIn(0.08)

            SummaryCard(tag: t("大運", "PILLAR", "PILAR", "PILASTRO"),
                        title: t("當前大運", "Current pillar", "Pilar actual", "Pilastro attuale"),
                        caption: "\(luck.span)",
                        row: luck.row, lang: lang, accent: Z.orange,
                        palaceHint: t("十二方面", "12の側面", "12 ASPECTOS", "12 ASPETTI")) {
                detail = DetailItem(row: luck.row, triggers: .luck(luck, in: destiny), context: t("大運 \(luck.span)", "Pillar \(luck.span)", "Pilar \(luck.span)", "Pilastro \(luck.span)"))
            } onPalaceTap: {
                aspectsPeriod = luck
            }
            .popIn(0.1)
        }
        .sheet(item: $detail) { item in
            DetailSheet(item: item).environmentObject(state)
        }
        .sheet(item: $aspectsPeriod) { p in
            LuckAspectsView(period: p, destiny: destiny).environmentObject(state)
        }
        .task {
            if Demo.sheet {
                try? await Task.sleep(nanoseconds: 600_000_000)
                detail = DetailItem(row: yearRow, triggers: .yearNatal(y, in: destiny), context: t("\(y)年 流年", "\(y) annual", "\(y) anual", "\(y) annuale"))
            } else if Demo.aspects {
                try? await Task.sleep(nanoseconds: 600_000_000)
                aspectsPeriod = luck
            }
        }
    }
}

/// 頂部的代理人卡：名字、生日、年齡、本命三柱、靈數。
struct ProxyCard: View {
    @EnvironmentObject var state: AppState
    let owner: Profile
    let destiny: Destiny
    let year: Int
    @State private var appear = false
    @State private var showType = false

    var body: some View {
        let t = state.t
        let lang = state.lang
        let type = Enneagram.type(forLifeNumber: destiny.lifeNumber)
        let accent = Z.typeColor(type)
        ZStack(alignment: .topLeading) {
            CutCornerShape.zzz(26)
                .fill(Z.panel)
                .shadow(color: Color.black.opacity(0.08), radius: 14, y: 5)
            GeometryReader { g in
                ZStack(alignment: .topLeading) {
                    Parallelogram(slant: 60)
                        .fill(LinearGradient(colors: [accent, accent.opacity(0.7)], startPoint: .top, endPoint: .bottom))
                        .frame(width: g.size.width * 0.46)
                        .offset(x: -36)
                    HalftoneField(color: Z.ink.opacity(0.25), spacing: 9, flip: true)
                        .frame(width: g.size.width * 0.42)
                }
            }
            .clipShape(CutCornerShape.zzz(26))

            ZStack {
                Text(verbatim: "\(destiny.lifeNumber)").font(Z.display(190)).foregroundColor(Z.pink.opacity(0.9)).offset(x: 7, y: 7)
                Text(verbatim: "\(destiny.lifeNumber)").font(Z.display(190)).foregroundColor(Z.ink)
            }
            .offset(x: 14, y: -22)
            .scaleEffect(appear ? 1 : 1.5, anchor: .bottomLeading)
            .opacity(appear ? 1 : 0)

            VStack(alignment: .trailing, spacing: 5) {
                SkewTag(text: t.lifeNumber.uppercased() + " \(destiny.lifeNumber)", bg: Z.ink)
                Text(owner.displayName(lang))
                    .font(Z.heavy(26))
                    .foregroundColor(Z.text)
                    .skew()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(t.date(destiny.birth) + "  ·  " + t("\(max(0, year - destiny.birth.year))歳", "age \(max(0, year - destiny.birth.year))",
                                                          "\(max(0, year - destiny.birth.year)) años", "\(max(0, year - destiny.birth.year)) anni"))
                    .font(Z.mono(11))
                    .foregroundColor(Z.dim)
                Spacer(minLength: 4)
                Text(Enneagram.label(type, lang: lang))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(Z.dim)
                Text(Enneagram.name(type, lang: lang))
                    .font(Z.heavy((lang == .zh || lang == .ja) ? 22 : 18))
                    .foregroundColor(accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(Enneagram.tagline(type, lang: lang))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Z.dim)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(16)
        }
        .frame(height: 220)
        .overlay(CutCornerShape.zzz(26).stroke(accent.opacity(0.6), lineWidth: 1.5))
        .contentShape(Rectangle())
        .onTapGesture {
            Haptics.tap()
            showType = true
        }
        .sheet(isPresented: $showType) {
            EnneagramDetailView(type: type).environmentObject(state)
        }
        .onAppear {
            withAnimation(.spring(response: 0.55, dampingFraction: 0.62).delay(0.1)) { appear = true }
        }
    }
}

struct DateStrip: View {
    @EnvironmentObject var state: AppState
    @Binding var date: Date
    private var cal: Calendar { Calendar(identifier: .gregorian) }

    var body: some View {
        HStack(spacing: 8) {
            stepButton("chevron.left") { shift(-1) }
            DatePicker("", selection: $date, displayedComponents: .date)
                .labelsHidden()
                .environment(\.locale, state.lang.locale)
                .environment(\.calendar, cal)
                .colorScheme(.light)
                .tint(Z.lime)
                .frame(maxWidth: .infinity)
            stepButton("chevron.right") { shift(1) }
        }
        .padding(8)
        .background(CutCornerShape.zzz(12).fill(Z.panel))
        .overlay(CutCornerShape.zzz(12).stroke(Z.line, lineWidth: 1.5))
        .overlay(alignment: .topTrailing) {
            if !cal.isDateInToday(date) {
                Button {
                    Haptics.tap()
                    withAnimation { date = Date() }
                } label: {
                    Text("今日")
                        .font(Z.display(13))
                        .foregroundColor(Z.ink)
                        .padding(.horizontal, 8)
                        .background(Parallelogram(slant: 4).fill(Z.yellow))
                }
                .offset(x: -6, y: -10)
            }
        }
    }

    private func shift(_ v: Int) {
        Haptics.tap()
        withAnimation(.easeInOut(duration: 0.2)) {
            date = cal.date(byAdding: .day, value: v, to: date) ?? date
        }
    }

    private func stepButton(_ icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .black))
                .foregroundColor(Z.paper)
                .frame(width: 34, height: 32)
                .background(Parallelogram(slant: 4).fill(Z.ink))
        }
        .buttonStyle(PressStyle())
    }
}

struct DayNightCard: View {
    @EnvironmentObject var state: AppState
    let fortune: DayFortune
    let month: Int
    let day: Int

    var body: some View {
        let t = state.t
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                SkewTag(text: t("日運", "DAILY", "DIARIO", "GIORNO"), bg: Z.ink, fg: Z.lime)
                Text(t("\(month)月\(day)日", "\(day) \(t.month(month))", "\(day) \(t.month(month))", "\(day) \(t.month(month))"))
                    .font(Z.heavy(14))
                    .foregroundColor(Z.ink)
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Z.lime)

            HStack(spacing: 0) {
                half(icon: "sun.max.fill", label: t("白天日運", "Daytime", "Día", "Giorno"), palace: fortune.dayPalace,
                     color: Z.yellow, bg: Z.panel2)
                Rectangle().fill(Z.line).frame(width: 1.5)
                half(icon: "moon.stars.fill", label: t("晚上日運", "Night", "Noche", "Notte"), palace: fortune.nightPalace,
                     color: Z.violet, bg: Color(hex: 0xF0EBFF))
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .clipShape(CutCornerShape.zzz(18))
        .overlay(CutCornerShape.zzz(18).stroke(Z.lime.opacity(0.6), lineWidth: 1.5))
    }

    private func half(icon: String, label: String, palace: Int, color: Color, bg: Color) -> some View {
        let lang = state.lang
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon).font(.system(size: 13, weight: .bold)).foregroundColor(color)
                Text(label).font(Z.heavy(12)).foregroundColor(Z.text).lineLimit(1).minimumScaleFactor(0.75)
            }
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(verbatim: "\(palace)")
                    .font(Z.display(64))
                    .foregroundColor(color)
                Text(state.t("宮", "PAL.", "PAL.", "PAL.")).font(Z.heavy(12)).foregroundColor(Z.dim)
            }
            .frame(height: 58)
            VStack(alignment: .leading, spacing: 4) {
                Text(Palace.shortName(palace, lang: lang))
                    .font(Z.heavy(14))
                    .foregroundColor(Z.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(Palace.brief(palace, lang: lang))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Z.dim)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(bg)
        .overlay(Scanlines(opacity: 0.15))
    }
}

