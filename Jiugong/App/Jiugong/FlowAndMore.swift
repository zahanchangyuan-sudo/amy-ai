import SwiftUI
import JiugongCore

// MARK: - 運程：大運長河 + 選定年份的流年與十二流月

struct FlowView: View {
    let destiny: Destiny
    @State private var year = Today.now().y
    @State private var pick: RowPick?

    var body: some View {
        let periods = destiny.luckPeriods(count: 11)
        let luck = destiny.luckPeriod(for: year)
        let yr = destiny.annual(year)
        let months = destiny.monthChart(year)
        let nowY = Today.now().y, nowM = Today.now().m

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(title: "運程", sub: "大運九年一轉，流年十二年一輪")

                SectionTitle(title: "大　運")
                ScrollViewReader { proxy in
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(periods) { p in
                                let on = p.contains(year)
                                Button { withAnimation(.easeInOut) { year = p.start } } label: {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(p.span).font(Theme.serif(13, .medium)).foregroundColor(on ? Theme.bg0 : Theme.ivory)
                                        Text("\(p.row.palace)宮 \(Lore.name(p.row.palace))").font(.system(size: 11))
                                            .foregroundColor(on ? Theme.bg0.opacity(0.8) : Theme.mist)
                                        Text(p.row.reading.text).font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(on ? Theme.bg0 : Theme.color(p.row.reading.verdict))
                                    }
                                    .padding(.horizontal, 14).padding(.vertical, 12)
                                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(on ? Theme.gold : Color.white.opacity(0.035)))
                                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .stroke(Theme.gold.opacity(0.2), lineWidth: 0.8))
                                }
                                .buttonStyle(.plain)
                                .id(p.start)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .onAppear { proxy.scrollTo(luck.start, anchor: .center) }
                }

                HStack {
                    Button { year -= 1 } label: { Image(systemName: "chevron.left").padding(12) }
                    Spacer()
                    VStack(spacing: 2) {
                        Text("\(year)").font(Theme.serif(30, .light)).foregroundColor(Theme.ivory)
                        Text(year == nowY ? "今年" : "流年").font(.system(size: 11)).tracking(2).foregroundColor(Theme.mist)
                    }
                    Spacer()
                    Button { year += 1 } label: { Image(systemName: "chevron.right").padding(12) }
                }
                .foregroundColor(Theme.gold)
                .card()

                VStack(spacing: 0) {
                    FlowRowButton(tag: "大運", label: luck.span, row: luck.row) { pick = RowPick(title: "大運 \(luck.span)", row: luck.row) }
                    Hairline()
                    FlowRowButton(tag: "流年", label: "\(year)", row: yr) { pick = RowPick(title: "\(year) 流年", row: yr) }
                }
                .card()

                SectionTitle(title: "十二流月", sub: "\(luck.row.triple.text) ＋ \(yr.triple.text)")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(months) { r in
                        let m = r.index + 1
                        let now = year == nowY && m == nowM
                        Button { pick = RowPick(title: "\(year)年\(m)月 流月", row: r) } label: {
                            VStack(spacing: 5) {
                                Text("\(m)月").font(Theme.serif(12)).foregroundColor(now ? Theme.gold : Theme.mist)
                                Text("\(r.palace)宮").font(Theme.serif(19, .medium)).foregroundColor(Theme.ivory)
                                Text(Lore.name(r.palace)).font(.system(size: 11)).foregroundColor(Theme.mist)
                                Text(r.reading.text).font(.system(size: 11, weight: .semibold)).foregroundColor(Theme.color(r.reading.verdict))
                            }
                            .frame(maxWidth: .infinity).padding(.vertical, 12)
                            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(now ? 0.07 : 0.03)))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.gold.opacity(now ? 0.6 : 0.15), lineWidth: 0.8))
                        }
                        .buttonStyle(.plain)
                    }
                }

                let echoes = destiny.triggered(by: luck.row.palace)
                if !echoes.isEmpty {
                    SectionTitle(title: "大運引動", sub: "本命中因果落在\(luck.row.palace)宮的列")
                    VStack(spacing: 0) {
                        ForEach(echoes) { e in
                            Button { pick = RowPick(title: "大運引動 · 本命 \(e.palace)宮", row: e) } label: { RowLine(row: e) }
                                .buttonStyle(.plain)
                            if e.id != echoes.last?.id { Hairline() }
                        }
                    }
                    .card()
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Backdrop())
        .sheet(item: $pick) { RowDetail(pick: $0, destiny: destiny) }
    }
}

// MARK: - 合盤

struct SynastryView: View {
    let destiny: Destiny
    @State private var other = BirthDate(year: 2000, month: 1, day: 1).date
    @State private var pick: RowPick?

    var body: some View {
        let them = Destiny(BirthDate(date: other))
        let c = destiny.composite(with: them)
        let good = c.rows.filter { $0.reading.verdict == .good }.count
        let bad = c.rows.filter { $0.reading.verdict == .bad }.count

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(title: "合盤", sub: "兩盤三柱相加，十二進制，成一新盤")

                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("我").font(Theme.serif(12)).foregroundColor(Theme.mist)
                        Text(destiny.base.text).font(Theme.serif(18)).foregroundColor(Theme.ivory)
                    }
                    Spacer()
                    Image(systemName: "plus").foregroundColor(Theme.gold)
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        DatePicker("對方", selection: $other, displayedComponents: .date)
                            .labelsHidden()
                            .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
                        Text(them.base.text).font(Theme.serif(18)).foregroundColor(Theme.ivory)
                    }
                }
                .card()

                WheelView(rows: c.rows, highlight: nil, centerTop: c.base.text, centerBottom: "靈數 \(c.lifeNumber)") { r in
                    pick = RowPick(title: "合盤 \(r.palace)宮", row: r)
                }
                .padding(.horizontal, 4)

                HStack(spacing: 0) {
                    stat("好", good, Theme.gold)
                    stat("正", 12 - good - bad, Theme.moon)
                    stat("壞", bad, Theme.ember)
                }
                .card()

                SectionTitle(title: "十二列")
                VStack(spacing: 0) {
                    ForEach(c.rows) { r in
                        Button { pick = RowPick(title: "合盤 \(r.palace)宮", row: r) } label: { RowLine(row: r) }
                            .buttonStyle(.plain)
                        if r.index < 11 { Hairline() }
                    }
                }
                .card()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Backdrop())
        .sheet(item: $pick) { p in
            RowDetail(pick: p, destiny: destiny)
        }
    }

    private func stat(_ label: String, _ n: Int, _ color: Color) -> some View {
        VStack(spacing: 4) {
            Text("\(n)").font(Theme.serif(26, .light)).foregroundColor(color)
            Text(label).font(.system(size: 11)).foregroundColor(Theme.mist)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - 宮義

struct LoreView: View {
    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(title: "宮義", sub: "十二宮與五行")

                VStack(alignment: .leading, spacing: 10) {
                    Text("如何讀一列").font(Theme.serif(16, .medium)).foregroundColor(Theme.gold)
                    Text("「P宮 壞R因C」讀作：C 宮的事，流入 P 宮的領域，結出 R 宮的壞果。\n年柱與月柱相生為好、同氣為正、相剋為壞。")
                        .font(Theme.serif(14)).lineSpacing(6).foregroundColor(Theme.ivory)
                }
                .card()

                ForEach(1...12, id: \.self) { p in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            PalaceSeal(palace: p, size: 38)
                            Text(Lore.name(p)).font(Theme.serif(19, .medium)).foregroundColor(Theme.ivory)
                            Spacer()
                            Text(Element.of(p).name).font(Theme.serif(15)).foregroundColor(Theme.gold)
                                .frame(width: 30, height: 30)
                                .overlay(Circle().stroke(Theme.gold.opacity(0.4), lineWidth: 0.7))
                        }
                        Text(Lore.keywords(p, 40).joined(separator: " · "))
                            .font(.system(size: 12.5)).lineSpacing(4).foregroundColor(Theme.mist)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(alignment: .top, spacing: 8) {
                            ForEach([Verdict.good, .neutral, .bad], id: \.self) { v in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(v.label).font(Theme.serif(12, .semibold)).foregroundColor(Theme.color(v))
                                    Text(Lore.outcome(p, v)).font(.system(size: 11)).foregroundColor(Theme.ivory.opacity(0.85))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }
                    .card()
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Backdrop())
    }
}
