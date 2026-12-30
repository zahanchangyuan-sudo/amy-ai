import SwiftUI

private let calendar = Calendar(identifier: .gregorian)

private func components(_ date: Date) -> (year: Int, month: Int, day: Int) {
    let c = calendar.dateComponents([.year, .month, .day], from: date)
    return (c.year!, c.month!, c.day!)
}

private var currentYear: Int { components(Date()).year }

let defaultBirthStamp: Double =
    Calendar(identifier: .gregorian).date(from: DateComponents(year: 2000, month: 1, day: 1))!.timeIntervalSince1970

/// 截圖用啟動參數
enum DemoArgs {
    static func value(_ flag: String) -> String? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: flag), i + 1 < a.count else { return nil }
        return a[i + 1]
    }
}

/// 合過的人
struct MatchEntry: Codable, Hashable, Identifiable {
    var id: String { "\(name)|\(year)-\(month)-\(day)" }
    var name: String
    var year: Int
    var month: Int
    var day: Int
}

struct ContentView: View {
    @AppStorage("birth") private var birthStamp: Double = defaultBirthStamp
    @AppStorage("name") private var name = ""
    @AppStorage("hasBirth") private var hasBirth = false
    // 每次重新開啟 App 都從「今日」開始（不記住上次的分頁）；在後台切回來則維持原本的分頁
    @State private var tab = DemoArgs.value("-shot").flatMap(Int.init) ?? 0
    @AppStorage("lang") private var lang: Lang = .zh

    private var birth: Binding<Date> {
        Binding(get: { Date(timeIntervalSince1970: birthStamp) },
                set: { birthStamp = $0.timeIntervalSince1970 })
    }

    private var birthDate: Date { Date(timeIntervalSince1970: birthStamp) }

    private var needsOnboarding: Binding<Bool> {
        Binding(get: { !hasBirth }, set: { _ in })
    }

    var body: some View {
        TabView(selection: $tab) {
            NavigationStack { TodayView(birth: birthDate, name: name) }
                .tabItem { Label(lang.t("tab.today"), systemImage: "sun.horizon.fill") }
                .tag(0)
            NavigationStack { NatalView(birth: birthDate) }
                .tabItem { Label(lang.t("tab.chart"), systemImage: "circle.grid.3x3.fill") }
                .tag(1)
            NavigationStack { ForecastView(birth: birthDate) }
                .tabItem { Label(lang.t("tab.forecast"), systemImage: "chart.line.uptrend.xyaxis") }
                .tag(2)
            NavigationStack { MatchView(birth: birthDate) }
                .tabItem { Label(lang.t("tab.match"), systemImage: "person.2.fill") }
                .tag(3)
            SettingsView()
                .tabItem { Label(lang.t("tab.settings"), systemImage: "gearshape.fill") }
                .tag(4)
        }
        .tint(Theme.orange)
        .preferredColorScheme(.light)
        .environment(\.lang, lang)
        .environment(\.locale, lang.locale)
        .onChange(of: hasBirth) { if !$0 { tab = 0 } } // 清除資料後回到「今日」
        .sheet(isPresented: needsOnboarding) {
            ProfileEditor(name: $name, date: birth) { hasBirth = true }
                .environment(\.lang, lang)
                .preferredColorScheme(.light)
                .interactiveDismissDisabled()
        }
    }
}

// MARK: - 今日

struct TodayView: View {
    @Environment(\.lang) private var lang
    let birth: Date
    let name: String
    @State private var target = Date()
    @State private var detail: DetailItem?
    @State private var yearSheet: YearRef?
    @State private var periodSheet: PeriodRef?
    @State private var majorSheet: PeriodRef?
    @State private var calendarOpen = false
    @State private var calendarClosedAt = Date.distantPast

    /// 日曆開著、或剛關掉時，點卡片不開詳情（點外面關日曆那一下會穿透到下面的卡片）
    private var calendarBlocking: Bool {
        calendarOpen || Date().timeIntervalSince(calendarClosedAt) < 0.6 || DatePickerWatcher.popoverShowing
    }

    private func open(_ action: () -> Void) {
        guard !calendarBlocking else { return }
        action()
    }

    var body: some View {
        let chart = Chart(date: birth)
        let t = components(target)
        let period = chart.majorPeriod(containing: t.year)
        let monthRow = chart.monthRows(year: t.year)[t.month - 1]
        let yearRow = chart.yearRow(t.year)
        let majorRow = chart.majorRow(containing: t.year)

        Page {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(name.isEmpty ? lang.t("unnamed") : name).font(Theme.heading(24))
                    Text("\(lang.date(birth))　\(lang.age(t.year - chart.birthYear))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("\(lang.typeLabel(chart.lifeNumber)) · \(lang.enneagramType(chart.lifeNumber).name)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(spacing: 0) {
                    Text(lang.t("lifeNumber")).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.55).padding(.horizontal, 6)
                    Text("\(chart.lifeNumber)").font(Theme.rounded(40))
                }
                .foregroundStyle(Theme.ink)
                .frame(width: 88, height: 88)
                .background(Theme.gold, in: TileShape(radius: 20))
                .sticker(20, width: 2)
            }
            .card(padding: 20)

            HStack {
                Text(lang.t("date")).font(.title3.weight(.medium))
                Spacer()
                DatePicker("", selection: $target, displayedComponents: .date)
                    .labelsHidden()
                    .background(DatePickerWatcher { opened in
                        calendarOpen = opened
                        if !opened { calendarClosedAt = Date() }
                    })
            }
            .card(padding: 20)

            HStack(alignment: .top, spacing: 12) {
                DayCard(icon: "sun.max.fill", title: lang.t("dayCard"),
                        palace: chart.dayPalace(month: t.month, day: t.day))
                DayCard(icon: "moon.stars.fill", title: lang.t("nightCard"),
                        palace: chart.nightPalace(month: t.month, day: t.day))
            }

            Button {
                open { detail = DetailItem(title: lang.monthFortuneTitle(t.month), palace: monthRow.palace, reading: monthRow.reading) }
            } label: {
                FortuneCard(title: lang.monthFortuneTitle(t.month), subtitle: lang.nthMonth(t.year, t.month), row: monthRow)
            }
            .buttonStyle(PressStyle(scale: 0.97))

            Button { open { yearSheet = YearRef(year: t.year) } } label: {
                FortuneCard(title: "\(lang.year(t.year)) · \(lang.t("seg.year"))",
                            subtitle: lang.age(t.year - chart.birthYear), row: yearRow)
            }
            .buttonStyle(PressStyle(scale: 0.97))

            FortuneCard(title: lang.t("majorOne"),
                        subtitle: "\(period.lowerBound) – \(period.upperBound)　\(lang.years(period.count))",
                        row: majorRow,
                        onBadge: { open { periodSheet = PeriodRef(period: period) } },
                        onPill: { open { majorSheet = PeriodRef(period: period) } })
        }
        .navigationTitle(lang.t("tab.today"))
        .sheet(item: $detail) { DetailSheet(item: $0).environment(\.lang, lang).presentationDragIndicator(.visible) }
        .sheet(item: $yearSheet) { YearSheet(birth: birth, year: $0.year).environment(\.lang, lang).presentationDragIndicator(.visible) }
        .sheet(item: $periodSheet) { AspectsSheet(birth: birth, period: $0.period).environment(\.lang, lang).presentationDragIndicator(.visible) }
        .sheet(item: $majorSheet) { MajorSheet(birth: birth, period: $0.period).environment(\.lang, lang).presentationDragIndicator(.visible) }
        .onAppear {
            switch DemoArgs.value("-sheet") {
            case "year": yearSheet = YearRef(year: t.year + 1)
            case "aspects": periodSheet = PeriodRef(period: period)
            default: break
            }
        }
    }
}

/// 放在 DatePicker 背後，找到它底下的 UIDatePicker，回報小日曆彈出／關閉（不改日曆外觀）
struct DatePickerWatcher: UIViewRepresentable {
    let onOpenChange: (Bool) -> Void

    func makeUIView(context: Context) -> Probe {
        let v = Probe()
        v.isUserInteractionEnabled = false
        v.coordinator = context.coordinator
        return v
    }

    func updateUIView(_ v: Probe, context: Context) {
        context.coordinator.onOpenChange = onOpenChange
    }

    func makeCoordinator() -> Coordinator { Coordinator(onOpenChange: onOpenChange) }

    /// 日曆彈窗還在畫面上（包括正在關閉的動畫中）
    static var popoverShowing: Bool {
        func presenting(_ vc: UIViewController?) -> Bool {
            guard let vc else { return false }
            return vc.presentedViewController != nil || vc.children.contains { presenting($0) }
        }
        return UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .contains { presenting($0.rootViewController) }
    }

    final class Coordinator: NSObject {
        var onOpenChange: (Bool) -> Void
        weak var picker: UIDatePicker?
        init(onOpenChange: @escaping (Bool) -> Void) { self.onOpenChange = onOpenChange }

        func attach(_ p: UIDatePicker) {
            guard picker !== p else { return }
            picker = p
            p.addTarget(self, action: #selector(began), for: .editingDidBegin)
            p.addTarget(self, action: #selector(ended), for: .editingDidEnd)
        }

        @objc func began() { onOpenChange(true) }
        @objc func ended() { onOpenChange(false) }
    }

    final class Probe: UIView {
        weak var coordinator: Coordinator?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            DispatchQueue.main.async { [weak self] in self?.findPicker() }
        }

        private func findPicker() {
            // 往上找幾層，找到離自己最近的 UIDatePicker
            var node: UIView? = superview
            for _ in 0..<12 {
                guard let n = node else { return }
                if let p = Self.search(n) {
                    coordinator?.attach(p)
                    return
                }
                node = n.superview
            }
        }

        private static func search(_ v: UIView) -> UIDatePicker? {
            if let p = v as? UIDatePicker { return p }
            for s in v.subviews {
                if let p = search(s) { return p }
            }
            return nil
        }
    }
}

struct DayCard: View {
    @Environment(\.lang) private var lang
    let icon: String
    let title: String
    let palace: Int

    // 只顯示，不能點（宮位含義到設定的「十二宮含義」看）
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(Theme.orange)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(palace)").font(Theme.rounded(52))
                Text(lang == .zh ? "宮" : lang.t("house"))
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            Text(ContentData.palaces[lang.index][palace - 1].0).font(Theme.heading(20)).lineLimit(2).minimumScaleFactor(0.65).fixedSize(horizontal: false, vertical: true)
            Text(lang.summary(palace, count: 4))
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2, reservesSpace: true)
        }
        .card(padding: 20)
    }
}

// MARK: - 命盤

struct InfoLine: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).fontWeight(.semibold)
        }
        .font(.body)
    }
}

struct EnneagramCard: View {
    @Environment(\.lang) private var lang
    let number: Int

    var body: some View {
        let e = lang.enneagramType(number)
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(lang.t("enneagram")).font(Theme.heading(20))
                Text(lang.typeLabel(number)).font(.subheadline).foregroundStyle(.secondary)
                Text(e.name).font(Theme.heading(28))
                Text(e.tagline).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(number)")
                .font(Theme.rounded(34))
                .foregroundStyle(Theme.enneagramText(number))
                .frame(width: 68, height: 68)
                .background(Theme.enneagram(number), in: TileShape(radius: 20))
        }
        .card(padding: 20)
        .contentShape(Rectangle())
    }
}

struct NatalView: View {
    @Environment(\.lang) private var lang
    let birth: Date
    @State private var yearSheet: YearRef?

    var body: some View {
        let chart = Chart(date: birth)
        let now = currentYear

        Page {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(lang.t("natal")).font(Theme.heading(20))
                    Text("\(lang.date(birth))　\(lang.age(now - chart.birthYear))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Divider()
                InfoLine(label: lang.t("lifeNumber"), value: "\(chart.lifeNumber)")
                InfoLine(label: lang.t("lifePalace"), value: lang.palaceTitle(chart.lifeNumber))
            }
            .card(padding: 20)

            NavigationLink { EnneagramDetailView(number: chart.lifeNumber) } label: {
                EnneagramCard(number: chart.lifeNumber)
            }
            .buttonStyle(PressStyle(scale: 0.97))

            SectionHeader(title: lang.t("twelve"))
            GroupedRows(chart.rows) { row in
                let y = chart.year(forRow: row.index, around: now)
                Button { yearSheet = YearRef(year: y) } label: {
                    PalaceRowView(palace: row.palace, tag: ContentData.palaces[lang.index][row.palace - 1].0,
                                  reading: row.reading)
                }
                .buttonStyle(PressStyle(scale: 0.97))
            }
            FooterNote(text: lang.t("tapHint"))
        }
        .navigationTitle(lang.t("tab.chart"))
        .sheet(item: $yearSheet) { YearSheet(birth: birth, year: $0.year, natal: true).environment(\.lang, lang).presentationDragIndicator(.visible) }
    }
}

// MARK: - 運程

struct YearStepper: View {
    @Environment(\.lang) private var lang
    let caption: String
    @Binding var year: Int
    let birthYear: Int

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(caption).font(.subheadline).foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text(lang.year(year)).font(Theme.rounded(30))
                    Text(lang.age(year - birthYear)).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Spacer()
            HStack(spacing: 0) {
                Button { year -= 1 } label: {
                    Image(systemName: "minus").frame(width: 52, height: 40)
                }
                Divider().frame(height: 22)
                Button { year += 1 } label: {
                    Image(systemName: "plus").frame(width: 52, height: 40)
                }
            }
            .font(.title3.weight(.medium))
            .background(Theme.inner, in: TileShape(radius: 20))
        }
        .card(padding: 18)
    }
}

struct ForecastView: View {
    @Environment(\.lang) private var lang
    let birth: Date
    @State private var segment = Int(DemoArgs.value("-seg") ?? "") ?? 0
    @State private var fromYear = currentYear
    @State private var monthYear = currentYear
    @State private var detail: DetailItem?
    @State private var yearSheet: YearRef?
    @State private var periodSheet: PeriodRef?
    @State private var majorSheet: PeriodRef?

    var body: some View {
        let chart = Chart(date: birth)

        Page {
            Picker("", selection: $segment) {
                Text(lang.t("seg.major")).tag(0)
                Text(lang.t("seg.year")).tag(1)
                Text(lang.t("seg.month")).tag(2)
            }
            .pickerStyle(.segmented)

            switch segment {
            case 0: majorSection(chart)
            case 1: yearSection(chart)
            default: monthSection(chart)
            }
        }
        .navigationTitle(lang.t("tab.forecast"))
        .sheet(item: $detail) { DetailSheet(item: $0).environment(\.lang, lang).presentationDragIndicator(.visible) }
        .sheet(item: $yearSheet) { YearSheet(birth: birth, year: $0.year).environment(\.lang, lang).presentationDragIndicator(.visible) }
        .sheet(item: $periodSheet) { AspectsSheet(birth: birth, period: $0.period).environment(\.lang, lang).presentationDragIndicator(.visible) }
        .sheet(item: $majorSheet) { MajorSheet(birth: birth, period: $0.period).environment(\.lang, lang).presentationDragIndicator(.visible) }
    }

    @ViewBuilder
    private func majorSection(_ chart: Chart) -> some View {
        let now = currentYear
        let periods = chart.majorPeriods(count: 10)

        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(lang.t("lifetime")).font(Theme.heading(20))
                Text(lang.t("lifetimeNote")).font(.subheadline).foregroundStyle(.secondary)
            }
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(alignment: .top, spacing: 8) {
                        ForEach(periods, id: \.lowerBound) { p in
                            Button { periodSheet = PeriodRef(period: p) } label: {
                                TimelineBlock(period: p, row: chart.yearRow(p.lowerBound),
                                              birthYear: chart.birthYear, current: p.contains(now))
                            }
                            .buttonStyle(PressStyle(scale: 0.97))
                            .id(p.lowerBound)
                        }
                    }
                    .padding(.vertical, 2)
                }
                .onAppear {
                    if let p = periods.first(where: { $0.contains(now) }) {
                        proxy.scrollTo(p.lowerBound, anchor: .center)
                    }
                }
            }
        }
        .card(padding: 20)

        ForEach(periods, id: \.lowerBound) { p in
            let row = chart.yearRow(p.lowerBound)
            FortuneCard(title: "\(p.lowerBound) – \(p.upperBound)",
                        subtitle: "\(lang.years(p.count))　\(lang.age(p.lowerBound - chart.birthYear))–\(lang.age(p.upperBound - chart.birthYear))",
                        row: row, highlighted: p.contains(now),
                        onBadge: { periodSheet = PeriodRef(period: p) },
                        onPill: { majorSheet = PeriodRef(period: p) })
        }
    }

    @ViewBuilder
    private func yearSection(_ chart: Chart) -> some View {
        YearStepper(caption: lang.t("fromYear"), year: $fromYear, birthYear: chart.birthYear)
        GroupedRows(Array(0..<12)) { i in
            let y = fromYear + i
            let row = chart.yearRow(y)
            Button { yearSheet = YearRef(year: y) } label: {
                PalaceRowView(palace: row.palace, tag: lang.year(y), reading: row.reading, highlighted: y == currentYear)
            }
            .buttonStyle(PressStyle(scale: 0.97))
        }
        FooterNote(text: lang.t("tapHint"))
    }

    @ViewBuilder
    private func monthSection(_ chart: Chart) -> some View {
        let today = components(Date())
        YearStepper(caption: lang.t("pickYear"), year: $monthYear, birthYear: chart.birthYear)
        GroupedRows(chart.monthRows(year: monthYear)) { row in
            let m = row.index + 1
            Button {
                detail = DetailItem(title: lang.monthFortuneTitle(m), palace: row.palace, reading: row.reading)
            } label: {
                PalaceRowView(palace: row.palace, tag: lang.month(m), reading: row.reading,
                              highlighted: monthYear == today.year && m == today.month)
            }
            .buttonStyle(PressStyle(scale: 0.97))
        }
        FooterNote(text: lang.t("tapHint"))
    }
}

struct TimelineBlock: View {
    @Environment(\.lang) private var lang
    let period: ClosedRange<Int>
    let row: PalaceRow
    let birthYear: Int
    let current: Bool

    var body: some View {
        let r = row.reading
        VStack(alignment: .leading, spacing: 6) {
            Text(String(period.lowerBound))
                .font(.caption.weight(.bold))
                .foregroundStyle(current ? Theme.orange : .secondary)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(r.result)").font(Theme.rounded(22))
                Text(lang.verdict(r.verdict))
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(width: CGFloat(period.count) * 20, height: 52, alignment: .leading)
            .background(Theme.color(r.verdict), in: TileShape(radius: 14))
            .overlay(
                TileShape(radius: 14)
                    .strokeBorder(Theme.ink, lineWidth: current ? 2.5 : 0)
            )
            Text(lang.age(period.lowerBound - birthYear) + "–" + lang.age(period.upperBound - birthYear))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: CGFloat(period.count) * 20, alignment: .leading)
        }
    }
}

// MARK: - 合盤

struct MatchView: View {
    @Environment(\.lang) private var lang
    let birth: Date
    @State private var name = ""
    @State private var year = 2000
    @State private var month = 1
    @State private var day = 1
    @State private var result: MatchEntry?
    @State private var nameResult: String?
    @FocusState private var nameFocused: Bool

    /// 立刻收起鍵盤（離開前先收，回來時就沒有可以恢復的輸入框）
    private func hideKeyboard() {
        nameFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private var birthRange: ClosedRange<Date> {
        calendar.date(from: DateComponents(year: 1900, month: 1, day: 1))!...Date()
    }

    /// 年月日三個值與日期滾輪互轉
    private var partnerDate: Binding<Date> {
        Binding(
            get: { calendar.date(from: DateComponents(year: year, month: month, day: min(day, daysInMonth)))! },
            set: {
                let c = calendar.dateComponents([.year, .month, .day], from: $0)
                year = c.year!; month = c.month!; day = c.day!
            })
    }

    private var daysInMonth: Int {
        let d = calendar.date(from: DateComponents(year: year, month: month))!
        return calendar.range(of: .day, in: .month, for: d)!.count
    }

    var body: some View {
        // 名字合盤：只用英文字母，不需要生日
        let hasLetters = name.unicodeScalars.contains { $0.isASCII && CharacterSet.letters.contains($0) }

        Page {
            // 對方的名字 → 名字合盤
            VStack(alignment: .leading, spacing: 14) {
                MatchLabel(text: lang.t("partnerData"))
                TextField("", text: $name)
                    .focused($nameFocused)
                    .font(.system(size: 20, weight: .heavy))
                    .tint(Theme.orange)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .background(Theme.inner, in: TileShape(radius: 20))
                MatchButton(title: lang.t("nameMatch")) {
                    guard hasLetters else { return }
                    hideKeyboard()
                    nameResult = name.trimmingCharacters(in: .whitespaces)
                }
            }
            .card(padding: 20)

            // 對方的生日 → 生日合盤（不需要名字）
            VStack(alignment: .leading, spacing: 14) {
                MatchLabel(text: lang.t("partnerBirth"))
                // 系統的日期滾輪：月、日會循環（12月上面接 1月），年份由小到大，一條選取框
                DatePicker("", selection: partnerDate, in: birthRange, displayedComponents: .date)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .background(Theme.inner, in: TileShape(radius: 20))

                // 生日合盤（不需要名字），和上面名字卡的按鈕一樣放在卡片裡
                MatchButton(title: lang.t("nameMatch")) {
                    hideKeyboard()
                    result = MatchEntry(name: name.trimmingCharacters(in: .whitespaces), year: year, month: month,
                                        day: min(day, daysInMonth))
                }
            }
            .card(padding: 20)

            // 讓最後一張卡能完整捲到分頁列上方
            Color.clear.frame(height: 56)
        }
        .navigationTitle(lang.t("tab.match"))
        .navigationDestination(isPresented: Binding(get: { result != nil }, set: { if !$0 { result = nil } })) {
            if let result {
                MatchResultView(birth: birth, entry: result)
            }
        }
        // 從結果頁「重新合盤」回來時，不要自動叫出鍵盤
        .onAppear { hideKeyboard() }
        .navigationDestination(isPresented: Binding(get: { nameResult != nil }, set: { if !$0 { nameResult = nil } })) {
            if let nameResult {
                NameResultView(birth: birth, name: nameResult)
            }
        }
    }
}

/// 名字合盤結果：每個字母對到本命盤的一宮，下面列出該宮的本命引動
struct NameResultView: View {
    @Environment(\.lang) private var lang
    let birth: Date
    let name: String
    @Environment(\.dismiss) private var dismiss
    @State private var selected: PalaceRow?

    var body: some View {
        let chart = Chart(date: birth)
        let letters = chart.letterRows(name)

        Page {
            Text(name).font(Theme.heading(24))
                .card(padding: 20)

            ForEach(Array(letters.enumerated()), id: \.offset) { _, l in
                // 點開和命盤一樣：本命詳情＋本命引動
                Button { selected = l.row } label: { AspectCard(aspect: l.row) }
                    .buttonStyle(PressStyle(scale: 0.97))
            }

            // 沒有返回鍵，用「重新合盤」回到合盤頁
            MatchButton(title: lang.t("rematch")) { dismiss() }
            Color.clear.frame(height: 56)
        }
        .navigationTitle(lang.t("nameMatchTitle"))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .sheet(item: $selected) { row in
            let active = chart.activatedInNatal(row)
            ReadingDetail(tag: lang.t("natal"), palace: row.palace, reading: row.reading) {
                if !active.isEmpty {
                    SectionHeader(title: lang.t("natalActivation"))
                    AspectList(items: active, tag: lang.t("natal"))
                }
            }
            .environment(\.lang, lang)
            .presentationDragIndicator(.visible)
        }
    }
}

/// 合盤頁的小標籤（黃綠底膠囊）
struct MatchLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 16, weight: .heavy))
            .foregroundStyle(Theme.gold)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Theme.ink, in: Capsule())
    }
}

/// 合盤頁的「開始合盤」按鈕：黃綠底黑字（和黑底黃綠字的小標籤對調）
struct MatchButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: .heavy).italic())
                .foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(Theme.gold, in: TileShape(radius: 14))
                .sticker(14, width: 2)
        }
        .buttonStyle(PressStyle(scale: 0.97))
    }
}

struct MatchResultView: View {
    @Environment(\.lang) private var lang
    let birth: Date
    let entry: MatchEntry
    @Environment(\.dismiss) private var dismiss
    @State private var detail: DetailItem?

    var body: some View {
        let me = Chart(date: birth)
        let other = Chart(year: entry.year, month: entry.month, day: entry.day)
        let match = MatchChart(me, other)

        Page {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(entry.name.isEmpty ? lang.t("unnamed") : entry.name).font(Theme.heading(24))
                    Text(lang.date(calendar.date(from: DateComponents(year: entry.year, month: entry.month, day: entry.day))!))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(spacing: 0) {
                    Text(lang.t("lifeNumber")).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.55).padding(.horizontal, 6)
                    // 顯示對方自己的靈數（不是合盤靈數）
                    Text("\(other.lifeNumber)").font(Theme.rounded(40))
                }
                .foregroundStyle(Theme.ink)
                .frame(width: 88, height: 88)
                .background(Theme.gold, in: TileShape(radius: 20))
                .sticker(20, width: 2)
            }
            .card(padding: 20)

            SectionHeader(title: lang.t("matchChart"))
            GroupedRows(match.rows) { row in
                Button {
                    detail = DetailItem(title: lang.t("tab.match"), palace: row.palace, reading: row.reading)
                } label: {
                    PalaceRowView(palace: row.palace, reading: row.reading)
                }
                .buttonStyle(PressStyle(scale: 0.97))
            }
            FooterNote(text: lang.t("tapHint"))

            // 沒有返回鍵，用「重新合盤」回到合盤頁
            MatchButton(title: lang.t("rematch")) { dismiss() }
            Color.clear.frame(height: 56)
        }
        .navigationTitle(lang.t("tab.match"))
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .sheet(item: $detail) { DetailSheet(item: $0).environment(\.lang, lang).presentationDragIndicator(.visible) }
    }
}

// MARK: - 設定

struct ProfileEditor: View {
    @Environment(\.lang) private var lang
    @Binding var name: String
    @Binding var date: Date
    let onDone: () -> Void

    var body: some View {
        let chart = Chart(date: date)
        let n = chart.lifeNumber

        NavigationStack {
            Page {
                SectionHeader(title: lang.t("name"))
                TextField(lang.t("namePlaceholder"), text: $name)
                    .font(.system(size: 20, weight: .heavy))
                    .tint(Theme.orange)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 18)
                    .background(CardBackground(radius: 24))

                SectionHeader(title: lang.t("birthday"))
                DatePicker(lang.t("birthday"), selection: $date, in: ...Date(), displayedComponents: .date)
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .frame(maxWidth: .infinity)
                    .background {
                        TileShape(radius: 12)
                            .fill(Theme.gold)
                            .frame(height: 36)
                            .padding(.horizontal, 14)
                    }
                    .padding(.vertical, 8)
                    .background(CardBackground(radius: 24))

                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(lang.typeLabel(n)) · \(lang.enneagramType(n).name)")
                            .font(Theme.heading(18))
                            .lineLimit(2)
                            .minimumScaleFactor(0.65)
                            .fixedSize(horizontal: false, vertical: true)
                        Text("\(lang.t("lifePalace")) \(lang.palaceTitle(n))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    VStack(spacing: 0) {
                        Text(lang.t("lifeNumber")).font(.caption2.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 4)
                        Text("\(n)").font(Theme.rounded(28))
                    }
                    .foregroundStyle(Theme.ink)
                    .frame(width: 62, height: 62)
                    .background(Theme.gold, in: TileShape(radius: 18))
                    .sticker(18, width: 2)
                }
                .card(padding: 18)
                .padding(.top, 6)
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: onDone) {
                    Text(lang.t("save"))
                        .font(.system(size: 17, weight: .heavy).italic())
                        .foregroundStyle(Theme.gold)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.ink, in: TileShape(radius: 14))
                }
                .buttonStyle(PressStyle(scale: 0.97))
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .navigationTitle(lang.t("profileEdit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(lang.t("done"), action: onDone).fontWeight(.semibold)
                }
            }
        }
        .environment(\.locale, lang.locale)
    }
}

struct SettingsView: View {
    enum Route: Hashable { case meanings }

    // 自己讀寫儲存值，不從 ContentView 傳 Binding，切分頁時才能跳過這頁
    @AppStorage("birth") private var birthStamp: Double = defaultBirthStamp
    @AppStorage("name") private var name = ""
    @AppStorage("lang") private var lang: Lang = .zh
    @AppStorage("hasBirth") private var hasBirth = false
    @State private var path: [Route] = SettingsView.initialPath()
    @State private var editing = false
    @State private var confirmingClear = false

    private var birth: Date { Date(timeIntervalSince1970: birthStamp) }

    private var birthBinding: Binding<Date> {
        Binding(get: { Date(timeIntervalSince1970: birthStamp) },
                set: { birthStamp = $0.timeIntervalSince1970 })
    }

    static func initialPath() -> [Route] {
        switch DemoArgs.value("-push") {
        case "meanings": return [.meanings]
        default: return []
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            Page {
                let chart = Chart(date: birth)
                VStack(spacing: 18) {
                    HStack(alignment: .center, spacing: 14) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(name.isEmpty ? lang.t("unnamed") : name).font(Theme.heading(24))
                            Text("\(lang.date(birth))　\(lang.age(currentYear - chart.birthYear))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text("\(lang.typeLabel(chart.lifeNumber)) · \(lang.enneagramType(chart.lifeNumber).name)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(spacing: 0) {
                            Text(lang.t("lifeNumber")).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.55).padding(.horizontal, 6)
                            Text("\(chart.lifeNumber)").font(Theme.rounded(40))
                        }
                        .foregroundStyle(Theme.ink)
                        .frame(width: 84, height: 84)
                        .background(Theme.gold, in: TileShape(radius: 20))
                        .sticker(20, width: 2)
                    }
                    Button { editing = true } label: {
                        Text(lang.t("editBirth"))
                            .font(.system(size: 16, weight: .heavy).italic())
                            .foregroundStyle(Theme.gold)
                            .frame(maxWidth: .infinity, minHeight: 46)
                            .background(Theme.ink, in: TileShape(radius: 14))
                    }
                    .buttonStyle(PressStyle(scale: 0.97))
                }
                .card(padding: 20)

                SectionHeader(title: lang.t("preferences"))
                VStack(spacing: 0) {
                    PrefRow(title: lang.t("language")) {
                        Menu {
                            Picker(lang.t("language"), selection: $lang) {
                                ForEach(Lang.allCases) { l in
                                    Text(l.displayName).tag(l)
                                }
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Text(lang.displayName)
                                Image(systemName: "chevron.down").font(.system(size: 10, weight: .heavy))
                            }
                            .font(.system(size: 14, weight: .heavy).italic())
                            .foregroundStyle(Theme.gold)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Theme.ink, in: Capsule())
                        }
                    }
                    Divider().padding(.leading, 20)
                    NavigationLink(value: Route.meanings) {
                        PrefRow(title: lang.t("meanings")) {
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .heavy))
                                .foregroundStyle(Theme.ink)
                        }
                    }
                    .buttonStyle(PressStyle(scale: 0.98))
                    Divider().padding(.leading, 20)
                    PrefRow(title: lang.t("membership")) {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 20))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Theme.color(.good))
                            Text(lang.t("fullVersion"))
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(Theme.ink)
                        }
                    }
                }
                .background(CardBackground(radius: 24))

                SectionHeader(title: lang.t("storage"))
                Button { confirmingClear = true } label: {
                    Text(lang.t("clearAll"))
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Theme.color(.bad))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 18)
                        .background(CardBackground(radius: 24))
                }
                .buttonStyle(PressStyle(scale: 0.98))
                FooterNote(text: lang.t("privacyNote"))
            }
            .navigationTitle(lang.t("tab.settings"))
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .meanings: MeaningsView()
                }
            }
            .sheet(isPresented: $editing) {
                ProfileEditor(name: $name, date: birthBinding) { editing = false }
                    .environment(\.lang, lang)
            }
            .confirmationDialog(lang.t("clearConfirm"), isPresented: $confirmingClear, titleVisibility: .visible) {
                Button(lang.t("clearAll"), role: .destructive) {
                    name = ""
                    birthStamp = defaultBirthStamp
                    // 等確認框收起來再回到輸入生日的畫面；同時收起時彈窗會被系統略過
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { hasBirth = false }
                }
                Button(lang.t("cancel"), role: .cancel) {}
            }
        }
    }
}

/// 偏好設定一列：標題、右側控制
struct PrefRow<Trailing: View>: View {
    let title: String
    let trailing: Trailing

    init(title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 14) {
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 20)
        .frame(minHeight: 60)
        .contentShape(Rectangle())
    }
}

struct MeaningsView: View {
    @Environment(\.lang) private var lang

    var body: some View {
        Page {
            GroupedRows(Array(1...12), dividerInset: 20) { p in
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 14) {
                        PalaceBadge(palace: p, size: 48)
                        Text(lang.palaceTitle(p)).font(Theme.heading(20))
                        Spacer()
                        Text(lang.element(Element.of(p)))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(Theme.color(Element.of(p)))
                    }
                    Text(lang.keywords(p).joined(separator: lang.listSeparator))
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
            }
        }
        .navigationTitle(lang.t("meanings"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 九型人格

struct EnneagramDetailView: View {
    @Environment(\.lang) private var lang
    let number: Int

    var body: some View {
        let e = lang.enneagramType(number)
        Page {
            VStack(spacing: 10) {
                Text("\(number)")
                    .font(Theme.rounded(40))
                    .foregroundStyle(Theme.enneagramText(number))
                    .frame(width: 84, height: 84)
                    .background(Theme.enneagram(number), in: TileShape(radius: 20))
                Text(lang.typeLabel(number)).font(.subheadline).foregroundStyle(.secondary)
                Text(e.name).font(Theme.heading(34))
                Text(e.tagline)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .card(padding: 24)

            TextCard(title: lang.t("overview"), text: e.overview)
            TextCard(title: lang.t("background"), text: e.background)
            TextCard(title: lang.t("behavior"), text: e.behavior)
            DirectionCard(icon: "arrow.up.right.circle.fill", color: Theme.color(.good),
                          title: lang.t("growth"), target: e.growthType, text: e.growth)
            DirectionCard(icon: "arrow.down.right.circle.fill", color: Theme.color(.bad),
                          title: lang.t("stress"), target: e.stressType, text: e.stress)
            TraitCard(title: lang.t("healthy"), color: Theme.color(.good), items: e.healthy)
            TraitCard(title: lang.t("average"), color: Theme.orange, items: e.average)
            TraitCard(title: lang.t("unhealthy"), color: Theme.color(.bad), items: e.unhealthy)
        }
        .navigationTitle(lang.typeLabel(number))
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct TextCard: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline)
            Text(text)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }
}

struct DirectionCard: View {
    @Environment(\.lang) private var lang
    let icon: String
    let color: Color
    let title: String
    let target: Int
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(color)
            Text("\(lang.t("towards")) \(lang.typeLabel(target)) · \(lang.enneagramType(target).name)")
                .font(.subheadline.weight(.semibold))
            Text(text)
                .font(.body)
                .foregroundStyle(.secondary)
                .lineSpacing(5)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }
}

struct TraitCard: View {
    let title: String
    let color: Color
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.headline).foregroundStyle(color)
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Rectangle().fill(color).frame(width: 6, height: 6).rotationEffect(.degrees(45))
                    Text(item)
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .card()
    }
}

// MARK: - 流年引動與大運十二方面

struct YearRef: Identifiable {
    let id = UUID()
    let year: Int
}

struct PeriodRef: Identifiable {
    let id = UUID()
    let period: ClosedRange<Int>
}

/// 流年詳細：判讀、引動的大運方面、果／因／發生在
/// 從命盤點進來（natal）時只看本命宮位，不顯示流年引動
struct YearSheet: View {
    @Environment(\.lang) private var lang
    let birth: Date
    let year: Int
    var natal = false

    var body: some View {
        let chart = Chart(date: birth)
        let row = chart.yearRow(year)
        // 命盤點宮：本命引動；流年點年：只顯示流年引動本命（果或因等於流年宮位的本命宮位）
        let active = natal ? chart.activatedInNatal(row) : chart.activatedNatalByYear(year)
        let tag = natal ? lang.t("natal") : "\(lang.year(year)) · \(lang.t("seg.year"))"

        ReadingDetail(tag: tag, palace: row.palace, reading: row.reading) {
            if !active.isEmpty {
                SectionHeader(title: lang.t(natal ? "natalActivation" : "yearNatalActivation"))
                AspectList(items: active, tag: lang.t("natal"))
            }
        }
    }
}

/// 一組方面卡片，點任一張彈出該宮的詳情（果／因／發生在）
struct AspectList: View {
    @Environment(\.lang) private var lang
    let items: [PalaceRow]
    let tag: String
    var isActive: (PalaceRow) -> Bool = { _ in true }
    @State private var selected: PalaceRow?

    var body: some View {
        VStack(spacing: 16) {
            ForEach(items) { a in
                Button { selected = a } label: {
                    AspectCard(aspect: a, active: isActive(a))
                }
                .buttonStyle(PressStyle(scale: 0.97))
            }
        }
        .sheet(item: $selected) { a in
            ReadingDetail(tag: tag, palace: a.palace, reading: a.reading)
                .environment(\.lang, lang)
                .presentationDragIndicator(.visible)
        }
    }
}

/// 大運十二方面中的一個方面
struct AspectCard: View {
    @Environment(\.lang) private var lang
    let aspect: PalaceRow
    var active = false

    var body: some View {
        let r = aspect.reading
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 14) {
                PalaceBadge(palace: aspect.palace, ringed: active)
                VStack(alignment: .leading, spacing: 4) {
                    if active {
                        Marker(text: lang.t("activeTag"))
                    }
                    Text(lang.palaceTitle(aspect.palace)).font(.headline).lineLimit(2).minimumScaleFactor(0.6).fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                VerdictPill(reading: r)
            }
            Text(lang.summary(aspect.palace, count: 4))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("\(lang.t("resultShort")) \(lang.palaceTitle(r.result))　·　\(lang.t("cause")) \(lang.palaceTitle(r.cause))")
                .font(.footnote.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .card(padding: 18)
        .overlay(TileShape(radius: 24).strokeBorder(Theme.ink, lineWidth: active ? 2 : 0))
    }
}

struct AspectsPage: View {
    @Environment(\.lang) private var lang
    let birth: Date
    let period: ClosedRange<Int>
    var activeCause: Int? = nil
    @State private var showingMajor = false

    var body: some View {
        let chart = Chart(date: birth)
        Page {
            let majorRow = chart.yearRow(period.lowerBound)
            // 點上方大運卡：大運詳情＋大運引動
            Button { showingMajor = true } label: {
                FortuneCard(title: "\(period.lowerBound) – \(period.upperBound)",
                            subtitle: lang.t("aspectsNote"), row: majorRow)
            }
            .buttonStyle(PressStyle(scale: 0.97))

            // 大運引動（本命盤），有才顯示
            let natal = chart.activatedByMajor(period)
            if !natal.isEmpty {
                SectionHeader(title: lang.t("majorActivation"))
                AspectList(items: natal, tag: lang.t("natal"))
            }

            SectionHeader(title: lang.t("aspects"))
            AspectList(items: chart.aspects(of: period), tag: lang.t("aspects")) { a in activeCause.map { a.reading.involves($0) } ?? false }
        }
        .navigationTitle(lang.t("aspects"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingMajor) {
            MajorSheet(birth: birth, period: period)
                .environment(\.lang, lang)
                .presentationDragIndicator(.visible)
        }
    }
}

/// 大運詳情：大運引動（本命盤）、果／因／發生在
struct MajorSheet: View {
    @Environment(\.lang) private var lang
    let birth: Date
    let period: ClosedRange<Int>

    var body: some View {
        let chart = Chart(date: birth)
        let row = chart.yearRow(period.lowerBound)
        let natal = chart.activatedByMajor(period)

        ReadingDetail(tag: "\(period.lowerBound)–\(period.upperBound) · \(lang.t("majorOne"))",
                      palace: row.palace, reading: row.reading) {
            if !natal.isEmpty {
                SectionHeader(title: lang.t("majorActivation"))
                AspectList(items: natal, tag: lang.t("natal"))
            }
        }
    }
}

struct AspectsSheet: View {
    @Environment(\.lang) private var lang
    @Environment(\.dismiss) private var dismiss
    let birth: Date
    let period: ClosedRange<Int>

    var body: some View {
        NavigationStack {
            AspectsPage(birth: birth, period: period)
                .toolbar { DoneButton() }
        }
        .presentationDetents([.medium, .large])
    }
}
