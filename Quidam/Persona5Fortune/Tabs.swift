import SwiftUI

// MARK: - 今天

struct TodayTab: View {
    @EnvironmentObject private var store: Store
    @State private var detail: RowDetail?
    @State private var date = Date()
    @State private var showCalendar = false

    private var t: (year: Int, month: Int, day: Int) {
        let c = Today.gregorian.dateComponents([.year, .month, .day], from: date)
        return (c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }

    private var isToday: Bool { Calendar.current.isDateInToday(date) }

    var body: some View {
        ScrollView(showsIndicators: false) {
            if let d = store.destiny {
                let t = self.t
                let f = d.dayFortune(month: t.month, day: t.day)
                let mo = d.month(t.month, year: t.year).row
                let yr = d.year(t.year)
                let luck = d.luckPeriod(containing: t.year)

                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top) {
                        ZHeader(title: "\(greeting)\(L("，", ", ", ", ", ", "))\(store.displayName)",
                                subtitle: isToday ? "TODAY · \(t.month)/\(t.day)" : "DATE · \(String(t.year))/\(t.month)/\(t.day)")
                        calendarButton(t)
                    }

                    // 今日：日宮為主角
                    TVScreen {
                        VStack(spacing: 14) {
                            Text((isToday ? L("今天", "Today", "Hoy", "Oggi") : Words.shortDate(t.month, t.day)) + " · " + L("日宮", "Day palace", "Palacio del día", "Palazzo del giorno"))
                                .font(Z.mono(12))
                                .foregroundColor(Z.lime)
                            TopicBadge(palace: f.dayPalace, size: 76)
                            Text("\(f.dayPalace) \(Palace.name(f.dayPalace))")
                                .font(Z.title(38))
                                .foregroundColor(Z.text)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                            Text(Topic.title(f.dayPalace))
                                .font(Z.title(15))
                                .foregroundColor(Z.lime)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            Text(L("容易碰到：", "Likely to meet: ", "Es probable encontrar: ", "Probabile incontrare: ") + Topic.hint(f.dayPalace))
                                .font(Z.body(15))
                                .foregroundColor(Z.dim)
                                .multilineTextAlignment(.center)
                        }
                    }

                    ZCard(tag: L("晚上・夜宮", "Night palace", "Palacio de la noche", "Palazzo della notte"), tagColor: Z.cyan, accent: Z.cyan) {
                        HStack(spacing: 12) {
                            TopicBadge(palace: f.nightPalace, size: 40)
                            VStack(alignment: .leading, spacing: 2) {
                                let pName = Palace.name(f.nightPalace)
                                let tTitle = Topic.title(f.nightPalace)
                                let nightHead = tTitle.hasPrefix(pName + " · ") ? "\(f.nightPalace) \(tTitle)" : "\(f.nightPalace) \(pName) · \(tTitle)"
                                Text(nightHead)
                                    .font(Z.title(18))
                                    .foregroundColor(Z.text)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.62)
                                Text(Topic.hint(f.nightPalace))
                                    .font(Z.body(13))
                                    .foregroundColor(Z.dim)
                            }
                        }
                    }

                    summaryCard(Words.monthly, Words.yearMonth(t.year, t.month), mo, Z.lime) {
                        detail = RowDetail(title: "\(Words.yearMonth(t.year, t.month)) · \(Words.monthly)", row: mo)
                    }
                    summaryCard(Words.annual, Words.year(t.year), yr, Z.orange) {
                        detail = RowDetail(title: "\(Words.year(t.year)) · \(Words.annual)", row: yr, sections: Triggers.year(d, t.year))
                    }
                    summaryCard(Words.luckPillar, luck.span, luck.row, Z.pink) {
                        detail = RowDetail(title: "\(luck.span) · \(Words.luckPillar)", row: luck.row, sections: Triggers.luck(d, luck))
                    }
                }
                .padding(20)
                .padding(.bottom, 96)
            }
        }
        .scrollIndicators(.hidden)
        .sheet(item: $detail) { DetailSheet(detail: $0) }
        .sheet(isPresented: $showCalendar) { calendarSheet }
    }

    private func calendarButton(_ t: (year: Int, month: Int, day: Int)) -> some View {
        Button {
            Z.haptic(.light)
            showCalendar = true
        } label: {
            VStack(spacing: 2) {
                Image(systemName: "calendar")
                    .font(.system(size: 22, weight: .black))
                Text("\(t.month)/\(t.day)")
                    .font(Z.title(13))
            }
            .foregroundColor(.black)
            .frame(width: 64, height: 64)
            .background(RoundedRectangle(cornerRadius: 16).fill(Z.lime))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black, lineWidth: 3))
        }
        .buttonStyle(.plain)
        .padding(.top, 14)
        .accessibilityLabel(L("選擇日期", "Choose date", "Elegir fecha", "Scegli data"))
    }

    private var calendarSheet: some View {
        ZStack {
            ZBackground()
            VStack(spacing: 18) {
                Text(L("選擇日期", "Choose date", "Elegir fecha", "Scegli data"))
                    .font(Z.title(24))
                    .foregroundColor(Z.text)
                DatePicker("", selection: $date, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(Z.lime)
                    .environment(\.locale, Lang.current.locale)
                    .padding(8)
                    .background(RoundedRectangle(cornerRadius: 18).fill(Z.panel))
                HStack(spacing: 12) {
                    Button(L("回到今天", "Today", "Hoy", "Oggi")) {
                        Z.haptic(.light)
                        date = Date()
                        showCalendar = false
                    }
                    .buttonStyle(ZButtonStyle(color: Z.cyan))
                    Button(L("完成", "Done", "Listo", "Fatto")) {
                        Z.haptic(.light)
                        showCalendar = false
                    }
                    .buttonStyle(ZButtonStyle())
                }
                Spacer()
            }
            .padding(20)
        }
        .preferredColorScheme(.dark)
    }

    private var greeting: String {
        let h = Calendar.current.component(.hour, from: Date())
        switch h {
        case 5..<12: return L("早安", "Good morning", "Buenos días", "Buongiorno")
        case 12..<18: return L("午安", "Good afternoon", "Buenas tardes", "Buon pomeriggio")
        default: return L("晚安", "Good evening", "Buenas noches", "Buonasera")
        }
    }

    private func summaryCard(_ tag: String, _ when: String, _ row: PalaceRow, _ color: Color, tap: @escaping () -> Void) -> some View {
        Button {
            Z.haptic(.light)
            tap()
        } label: {
            ZCard(tag: tag, tagColor: color, accent: color) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(when)
                            .font(Z.mono(12))
                            .foregroundColor(Z.dim)
                        Text("\(Words.palace(row.palace)) · \(Palace.name(row.palace))")
                            .font(Z.title(20))
                            .foregroundColor(Z.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    Spacer(minLength: 6)
                    ReadingTag(reading: row.reading, big: Lang.current == .zh)
                }
                CauseLine(reading: row.reading)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 運勢

struct LuckTab: View {
    @EnvironmentObject private var store: Store
    @Binding var mode: Int
    @Binding var year: Int
    @Binding var annualStart: Int
    @State private var detail: RowDetail?

    var body: some View {
        ScrollView(showsIndicators: false) {
            if let d = store.destiny {
                VStack(alignment: .leading, spacing: 18) {
                    ZHeader(title: L("運勢", "Luck", "Suerte", "Sorte"), subtitle: "\(Words.monthly) · \(Words.annual) · \(Words.luckPillar)")
                    ZSegments(items: [(0, Words.monthly), (1, Words.annual), (2, Words.luckPillar)], selection: $mode)

                    switch mode {
                    case 0: months(d)
                    case 1: years(d)
                    default: decades(d)
                    }
                }
                .padding(20)
                .padding(.bottom, 96)
            }
        }
        .scrollIndicators(.hidden)
        .sheet(item: $detail) { DetailSheet(detail: $0) }
    }

    @ViewBuilder
    private func months(_ d: Destiny) -> some View {
        YearSwitcher(year: $year)
        let now = Today.components
        ForEach(d.monthChart(year: year)) { m in
            SimpleRow(label: Words.monthShort(m.month), row: m.row, palace: m.row.palace,
                      highlight: year == now.year && m.month == now.month) {
                detail = RowDetail(title: "\(Words.yearMonth(year, m.month)) · \(Words.monthly)", row: m.row)
            }
        }
    }

    @ViewBuilder
    private func years(_ d: Destiny) -> some View {
        let now = Today.components.year
        YearSwitcher(year: $annualStart)
        ForEach(0..<12, id: \.self) { i in
            let y = annualStart + i
            let r = d.year(y)
            SimpleRow(label: String(y), row: r, palace: r.palace, highlight: y == now) {
                detail = RowDetail(title: "\(Words.year(y)) · \(Words.annual)", row: r, sections: Triggers.year(d, y))
            }
        }
    }

    @ViewBuilder
    private func decades(_ d: Destiny) -> some View {
        let now = Today.components.year
        ForEach(d.luckPeriods(count: 10)) { p in
            SimpleRow(label: p.span, row: p.row, palace: p.row.palace, highlight: p.contains(now)) {
                detail = RowDetail(title: "\(p.span) · \(Words.luckPillar)", row: p.row, sections: Triggers.luck(d, p))
            }
        }
    }
}

// MARK: - 命盤

struct ChartTab: View {
    @EnvironmentObject private var store: Store
    @State private var detail: RowDetail?
    @State private var showMore = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            if let d = store.destiny {
                let type = Enneagram.type(forLifeNumber: d.lifeNumber)

                VStack(alignment: .leading, spacing: 18) {
                    ZHeader(title: L("我的命盤", "My chart", "Mi carta", "La mia carta"), subtitle: "NATAL CHART")

                    TVScreen(glow: Z.orange) {
                        VStack(spacing: 10) {
                            Text(L("你的性格", "Your type", "Tu tipo", "Il tuo tipo"))
                                .font(Z.mono(12))
                                .foregroundColor(Z.orange)
                            Text(Enneagram.name(type))
                                .font(Z.title(32))
                                .foregroundColor(Z.text)
                                .multilineTextAlignment(.center)
                                .lineLimit(1)
                                .minimumScaleFactor(0.55)
                            Text(Enneagram.tagline(type))
                                .font(Z.body(15))
                                .foregroundColor(Z.lime)
                                .multilineTextAlignment(.center)
                        }
                    }

                    ZCard(tag: L("性格說明", "About your type", "Sobre tu tipo", "Il tuo tipo"), tagColor: Z.orange, accent: Z.orange) {
                        Text(Enneagram.summary(type))
                            .font(Z.body(14))
                            .foregroundColor(Z.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Button {
                            Z.haptic(.light)
                            withAnimation(.easeOut(duration: 0.2)) { showMore.toggle() }
                        } label: {
                            Text(showMore ? L("收起 ▲", "Less ▲", "Menos ▲", "Meno ▲") : L("看完整性格分析 ▼", "Full analysis ▼", "Análisis completo ▼", "Analisi completa ▼"))
                                .font(Z.title(13))
                                .foregroundColor(Z.orange)
                        }
                        if showMore {
                            let sections = Enneagram.sections(type)
                            ForEach(0..<sections.count, id: \.self) { i in
                                Text(Enneagram.sectionTitles[i])
                                    .font(Z.title(15))
                                    .foregroundColor(Z.lime)
                                    .padding(.top, 6)
                                ForEach(0..<sections[i].count, id: \.self) { j in
                                    Text("• \(sections[i][j])")
                                        .font(Z.body(13))
                                        .foregroundColor(Z.dim)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }

                    Text(L("本命十二宮", "The twelve palaces", "Los doce palacios", "I dodici palazzi"))
                        .font(Z.title(20))
                        .foregroundColor(Z.text)

                    ForEach(d.natalChart) { r in
                        SimpleRow(label: "\(r.palace) \(Palace.name(r.palace))", row: r) {
                            detail = RowDetail(title: "\(Words.palace(r.palace)) · \(Palace.name(r.palace))", row: r, sections: Triggers.natal(d, r))
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 96)
            }
        }
        .scrollIndicators(.hidden)
        .sheet(item: $detail) { DetailSheet(detail: $0) }
    }
}

// MARK: - 合盤

/// 輕量參考盒：打字時不觸發整個合盤頁與下方生日滾輪重繪
private final class NameHolder {
    var text: String = ""
}

private struct NameInputCard: View {
    let holder: NameHolder
    let onSubmitName: (String) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        ZCard(tag: L("對方的名字", "Their name", "Su nombre", "Il suo nome"), tagColor: Z.cyan, accent: Z.cyan) {
            TextField("", text: $text)
                .font(Z.title(20))
                .foregroundColor(.black)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                .focused($focused)
                .submitLabel(.done)
                .onChange(of: text) { holder.text = $0 }
                .onSubmit { focused = false }
            Button {
                focused = false
                let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                let hasLetter = trimmed.unicodeScalars.contains { ($0.value >= 65 && $0.value <= 90) || ($0.value >= 97 && $0.value <= 122) }
                guard hasLetter else { return }
                Z.success()
                onSubmitName(trimmed)
            } label: {
                Text(L("開始合盤  ▶", "Combine  ▶", "Combinar  ▶", "Combina  ▶"))
            }
            .buttonStyle(ZButtonStyle(color: Z.lime))
        }
        .onAppear {
            if text != holder.text { text = holder.text }
        }
    }
}

private struct BirthInputSection: View {
    let holder: NameHolder
    let onSubmitPerson: (Person) -> Void
    @State private var birth = Date(timeIntervalSince1970: 946_684_800)

    var body: some View {
        VStack(spacing: 18) {
            ZCard(tag: L("對方的生日", "Their birthday", "Su fecha de nacimiento", "La sua data di nascita"), tagColor: Z.lime, accent: Z.lime) {
                BirthPicker(date: $birth)
            }

            Button {
                let n = holder.text.trimmingCharacters(in: .whitespacesAndNewlines)
                let p = Person(name: n.isEmpty ? L("對方", "Them", "Otra persona", "L'altra persona") : n, birth: BirthDate(from: birth))
                Z.success()
                onSubmitPerson(p)
            } label: {
                Text(L("開始合盤  ▶", "Combine  ▶", "Combinar  ▶", "Combina  ▶"))
            }
            .buttonStyle(ZButtonStyle(color: Z.cyan))
        }
    }
}

struct MatchTab: View {
    @EnvironmentObject private var store: Store
    @State private var holder = NameHolder()
    @State private var current: Person?
    @State private var nameMatch: String?
    @State private var detail: RowDetail?

    var body: some View {
        ScrollView(showsIndicators: false) {
            if let me = store.destiny {
                VStack(alignment: .leading, spacing: 18) {
                    ZHeader(title: L("合盤", "Synastry", "Sinastría", "Sinastria"), subtitle: "SYNASTRY")

                    if let n = nameMatch {
                        nameResult(me, n)
                        Button(L("換一個名字", "Try another name", "Otro nombre", "Un altro nome")) {
                            Z.haptic(.light)
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) { nameMatch = nil }
                        }
                        .buttonStyle(ZButtonStyle(color: Z.cyan))
                    } else if let p = current {
                        result(me, p)
                        Button(L("重新合盤", "Combine again", "Combinar de nuevo", "Combina di nuovo")) {
                            Z.haptic(.light)
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.82)) { current = nil }
                        }
                        .buttonStyle(ZButtonStyle(color: Z.cyan))
                    } else {
                        NameInputCard(holder: holder) { target in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) { nameMatch = target }
                        }
                        BirthInputSection(holder: holder) { person in
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) { current = person }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 96)
            }
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .sheet(item: $detail) { DetailSheet(detail: $0) }
    }

    @ViewBuilder
    private func nameResult(_ me: Destiny, _ target: String) -> some View {
        let items = me.nameLetterRows(target)
        NameSynastryBar(lifeNumber: me.lifeNumber, name: target, count: items.count)

        ForEach(items) { item in
            let r = item.row
            NameMatchRow(letter: item.letter, row: r) {
                detail = RowDetail(title: "\(item.letter) · \(Words.palace(r.palace)) · \(Palace.name(r.palace))",
                                   row: r, sections: Triggers.natal(me, r))
            }
        }
    }

    @ViewBuilder
    private func result(_ me: Destiny, _ p: Person) -> some View {
        let other = Destiny(birth: p.birth, anchor: store.anchor)
        let s = me.synastry(with: other)
        BirthSynastryBar(myNumber: me.lifeNumber,
                         names: "\(store.displayName) & \(p.name)",
                         theirNumber: other.lifeNumber)

        HStack(spacing: 10) {
            Text("// 12 PALACES")
                .font(Z.mono(11))
                .foregroundColor(Z.lime)
            HazardStripes(color: Z.lime, stripe: 8)
                .frame(height: 6)
                .clipShape(Capsule())
        }

        ForEach(s.chart) { r in
            SimpleRow(label: "\(r.palace) \(Palace.name(r.palace))", row: r) {
                detail = RowDetail(title: "\(L("合盤", "Synastry", "Sinastría", "Sinastria")) · \(Words.palace(r.palace)) · \(Palace.name(r.palace))", row: r)
            }
        }
    }
}

// MARK: - 我

/// 獨立成子視圖：搜尋打字只重繪詞典卡片，不影響整頁「我」
private struct PalaceDictionaryCard: View {
    @State private var query = ""

    var body: some View {
        let q = query.trimmingCharacters(in: .whitespaces)
        let list = (1...12).filter { p in
            q.isEmpty
                || Topic.title(p).localizedCaseInsensitiveContains(q)
                || Palace.text(p).localizedCaseInsensitiveContains(q)
        }
        ZCard(tag: L("十二宮含義", "Meanings of the twelve palaces", "Significados de los doce palacios", "Significati dei dodici palazzi"), tagColor: Z.lime, accent: Z.lime) {
            HStack {
                Image(systemName: "magnifyingglass").foregroundColor(.black)
                TextField("", text: $query, prompt: Text(L("搜尋含義", "Search meanings", "Buscar significados", "Cerca significati")).foregroundColor(.gray))
                    .font(Z.body(15))
                    .foregroundColor(.black)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))

            VStack(alignment: .leading, spacing: 10) {
                ForEach(list, id: \.self) { p in
                    HStack(alignment: .top, spacing: 10) {
                        TopicBadge(palace: p, size: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(Topic.title(p)).font(Z.title(15)).foregroundColor(Z.text)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(Palace.text(p)).font(Z.body(12)).foregroundColor(Z.dim)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.vertical, 2)
                }
            }
            if list.isEmpty {
                Text(L("找不到「\(q)」", "No match for “\(q)”", "Sin resultados para «\(q)»", "Nessun risultato per «\(q)»")).font(Z.body(13)).foregroundColor(Z.dim)
            }
        }
    }
}

struct MeTab: View {
    @EnvironmentObject private var store: Store
    @State private var name = ""
    @State private var birth = Date()
    @State private var showProfileEdit = false
    @State private var confirmReset = false
    @State private var showAdvanced = false
    @FocusState private var editFocused: Bool

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .top) {
                    ZHeader(title: L("我的資料", "My profile", "Mi perfil", "Il mio profilo"), subtitle: "PROXY PROFILE")
                    Button {
                        Z.haptic(.light)
                        name = store.owner?.name ?? ""
                        birth = store.owner?.birth.date ?? Date()
                        showProfileEdit = true
                    } label: {
                        Image(systemName: "calendar")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.black)
                            .frame(width: 58, height: 58)
                            .background(RoundedRectangle(cornerRadius: 16).fill(Z.lime))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.black, lineWidth: 3))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 14)
                    .accessibilityLabel(L("修改資料", "Edit profile", "Editar perfil", "Modifica profilo"))
                }

                ZCard(tag: L("語言", "Language", "Idioma", "Lingua"), tagColor: Z.cyan, accent: Z.cyan) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(Lang.allCases, id: \.self) { l in
                            Button {
                                guard store.lang != l else { return }
                                Z.haptic(.light)
                                store.lang = l
                            } label: {
                                Text(l.title)
                                    .font(Z.title(16))
                                    .foregroundColor(store.lang == l ? .black : Z.text)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 12).fill(store.lang == l ? Z.lime : Z.panel2))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.black, lineWidth: 2))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                PalaceDictionaryCard()

                Button {
                    Z.haptic(.light)
                    withAnimation(.easeOut(duration: 0.2)) { showAdvanced.toggle() }
                } label: {
                    Text(L("進階設定", "Advanced", "Avanzado", "Avanzate") + (showAdvanced ? " ▲" : " ▼"))
                        .font(Z.title(14))
                        .foregroundColor(Z.dim)
                }
                if showAdvanced {
                    Button(L("清除全部資料", "Clear all data", "Borrar todos los datos", "Cancella tutti i dati")) { confirmReset = true }
                        .buttonStyle(ZButtonStyle(color: Z.orange))
                }

                Text(L("算法：九型十二宮（Nine & Twelve）。僅供娛樂參考。", "Method: Nine & Twelve. For entertainment only.",
                       "Método: Nueve y Doce. Solo para entretenimiento.", "Metodo: Nove e Dodici. Solo per intrattenimento."))
                    .font(Z.body(11))
                    .foregroundColor(Z.dim)
                    .frame(maxWidth: .infinity)
            }
            .padding(20)
            .padding(.bottom, 96)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .sheet(isPresented: $showProfileEdit) { profileEditSheet }
        .alert(L("清除全部資料？", "Clear all data?", "¿Borrar todos los datos?", "Cancellare tutti i dati?"), isPresented: $confirmReset) {
            Button(L("清除", "Clear", "Borrar", "Cancella"), role: .destructive) { store.reset() }
            Button(L("取消", "Cancel", "Cancelar", "Annulla"), role: .cancel) {}
        } message: {
            Text(L("你的資料都會被刪除，無法復原。", "Your birth details will be deleted. This cannot be undone.",
                   "Se borrarán tus datos de nacimiento. No se puede deshacer.",
                   "I tuoi dati di nascita verranno eliminati. Non si può annullare."))
        }
        .onAppear {
            name = store.owner?.name ?? ""
            birth = store.owner?.birth.date ?? Date()
        }
    }

    private var profileEditSheet: some View {
        ZStack {
            ZBackground()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("// CODENAME")
                            .font(Z.mono(12))
                            .foregroundColor(Z.lime)
                        TextField("", text: $name)
                            .font(Z.title(26))
                            .foregroundColor(Z.text)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(CutCorner(cut: 14).fill(Color.black))
                            .overlay(CutCorner(cut: 14).stroke(Z.lime, lineWidth: 2))
                            .focused($editFocused)
                            .submitLabel(.done)
                            .onSubmit { editFocused = false }
                        HazardStripes(color: Z.lime)
                            .frame(width: 120, height: 8)
                            .clipShape(Capsule())
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("// DATE OF BIRTH")
                            .font(Z.mono(12))
                            .foregroundColor(Z.orange)
                        Text(BirthDate(from: birth).display)
                            .font(Z.title(28))
                            .foregroundColor(Z.text)
                        HazardStripes(color: Z.orange)
                            .frame(width: 120, height: 8)
                            .clipShape(Capsule())
                    }

                    BirthPicker(date: $birth)
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 18).fill(Z.panel))

                    HStack(spacing: 14) {
                        Button(L("取消", "Cancel", "Cancelar", "Annulla")) {
                            editFocused = false
                            Z.haptic(.light)
                            showProfileEdit = false
                        }
                        .buttonStyle(ZButtonStyle(color: Z.cyan))

                        Button(L("儲存", "Save", "Guardar", "Salva")) {
                            editFocused = false
                            let n = name.trimmingCharacters(in: .whitespaces)
                            store.owner = Person(id: store.owner?.id ?? UUID(),
                                                 name: n.isEmpty ? L("你", "You", "Tú", "Tu") : n,
                                                 birth: BirthDate(from: birth))
                            Z.success()
                            showProfileEdit = false
                        }
                        .buttonStyle(ZButtonStyle(color: Z.lime))
                    }
                }
                .padding(20)
                .padding(.top, 16)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
        .preferredColorScheme(.dark)
    }
}
