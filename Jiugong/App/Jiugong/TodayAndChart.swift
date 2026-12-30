import SwiftUI
import JiugongCore

// MARK: - 今日

struct TodayView: View {
    let destiny: Destiny
    @State private var pick: RowPick?
    @State private var showSettings = false

    var body: some View {
        let t = Today.now()
        let dayP = destiny.dayPalace(month: t.m, day: t.d)
        let nightP = destiny.nightPalace(month: t.m, day: t.d)
        let yr = destiny.annual(t.y)
        let mo = destiny.month(t.m, of: t.y)
        let luck = destiny.luckPeriod(for: t.y)

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .top) {
                    PageHeader(title: "\(t.m)月\(t.d)日", sub: "星期\(t.weekdayText) · 靈數 \(destiny.lifeNumber) · \(destiny.base.text)")
                    Button { showSettings = true } label: {
                        Image(systemName: "slider.horizontal.3").font(.system(size: 17)).foregroundColor(Theme.mist)
                            .padding(10)
                    }
                    .padding(.top, 14)
                }

                HStack(spacing: 12) {
                    DayCard(symbol: "sun.max", title: "白晝", palace: dayP)
                    DayCard(symbol: "moon.stars", title: "夜晚", palace: nightP)
                }

                SectionTitle(title: "此　時", sub: "大運 · 流年 · 流月")
                VStack(spacing: 0) {
                    FlowRowButton(tag: "流年", label: "\(t.y)", row: yr) { pick = RowPick(title: "\(t.y) 流年", row: yr) }
                    Hairline()
                    FlowRowButton(tag: "流月", label: "\(t.m)月", row: mo) { pick = RowPick(title: "\(t.y)年\(t.m)月 流月", row: mo) }
                    Hairline()
                    FlowRowButton(tag: "大運", label: luck.span, row: luck.row) { pick = RowPick(title: "大運 \(luck.span)", row: luck.row) }
                }
                .card()

                SectionTitle(title: "今年的一句話")
                Text(Lore.explain(yr))
                    .font(Theme.serif(15))
                    .lineSpacing(6)
                    .foregroundColor(Theme.ivory)
                    .card()
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 30)
        }
        .background(Backdrop())
        .sheet(item: $pick) { RowDetail(pick: $0, destiny: destiny) }
        .sheet(isPresented: $showSettings) { SettingsView() }
    }
}

struct DayCard: View {
    let symbol: String
    let title: String
    let palace: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: symbol).font(.system(size: 14)).foregroundColor(Theme.gold)
                Text(title).font(Theme.serif(13)).tracking(3).foregroundColor(Theme.mist)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(palace)").font(Theme.serif(44, .light)).foregroundColor(Theme.ivory)
                Text("宮").font(Theme.serif(14)).foregroundColor(Theme.mist)
            }
            Text(Lore.name(palace)).font(Theme.serif(17, .medium)).foregroundColor(Theme.gold)
            Text(Lore.keywords(palace, 4).joined(separator: " · "))
                .font(.system(size: 11.5)).foregroundColor(Theme.mist).lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
    }
}

struct FlowRowButton: View {
    let tag: String
    let label: String
    let row: Row
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tag).font(Theme.serif(12)).tracking(2).foregroundColor(Theme.gold)
                    Text(label).font(.system(size: 11)).foregroundColor(Theme.mist)
                }
                .frame(width: 70, alignment: .leading)
                RowLine(row: row)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 命盤

struct ChartView: View {
    let destiny: Destiny
    @State private var pick: RowPick?

    var body: some View {
        let y = Today.now().y
        let cur = destiny.annual(y).palace

        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(title: "本命盤", sub: destiny.birth.text)
                WheelView(rows: destiny.natal, highlight: cur,
                          centerTop: destiny.base.text, centerBottom: "靈數 \(destiny.lifeNumber)") { r in
                    pick = RowPick(title: "本命 \(r.palace)宮", row: r)
                }
                .padding(.horizontal, 4)
                Legend()
                SectionTitle(title: "十二列", sub: "金框為今年所走")
                VStack(spacing: 0) {
                    ForEach(destiny.natal) { r in
                        Button { pick = RowPick(title: "本命 \(r.palace)宮", row: r) } label: {
                            RowLine(row: r, caption: "\(destiny.year(ofRow: r.index, near: y))")
                                .padding(.horizontal, 8)
                                .background(RoundedRectangle(cornerRadius: 12).stroke(Theme.gold.opacity(r.palace == cur ? 0.5 : 0), lineWidth: 0.8))
                        }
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
        .sheet(item: $pick) { RowDetail(pick: $0, destiny: destiny) }
    }
}

// MARK: - 詳情

struct RowDetail: View {
    let pick: RowPick
    let destiny: Destiny

    var body: some View {
        let r = pick.row
        let v = r.reading.verdict
        let echoes = destiny.triggered(by: r.palace).filter { $0.palace != r.palace }

        ZStack {
            Backdrop()
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    Capsule().fill(Theme.mist.opacity(0.4)).frame(width: 40, height: 4)
                        .frame(maxWidth: .infinity).padding(.top, 10)
                    Text(pick.title).font(Theme.serif(13)).tracking(3).foregroundColor(Theme.mist)
                    HStack(alignment: .center, spacing: 16) {
                        PalaceSeal(palace: r.palace, color: Theme.color(v), size: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(r.palace)宮 · \(Lore.name(r.palace))").font(Theme.serif(26, .medium)).foregroundColor(Theme.ivory)
                            Text("\(r.reading.text)　\(Lore.verdictMeaning(v))").font(.system(size: 13)).foregroundColor(Theme.color(v))
                        }
                    }

                    Text(Lore.explain(r)).font(Theme.serif(17)).lineSpacing(7).foregroundColor(Theme.ivory).card()

                    SectionTitle(title: "因　果　域")
                    VStack(alignment: .leading, spacing: 14) {
                        facet("因", r.reading.cause, "起因從這裡來")
                        Hairline()
                        facet("域", r.palace, "事情發生在這個領域")
                        Hairline()
                        facet("果", r.reading.result, "最後落在這裡（\(v.label)）")
                    }
                    .card()

                    if !echoes.isEmpty {
                        SectionTitle(title: "引　動", sub: "本命中因果落在\(r.palace)宮的列")
                        VStack(spacing: 0) {
                            ForEach(echoes) { e in
                                RowLine(row: e)
                                if e.id != echoes.last?.id { Hairline() }
                            }
                        }
                        .card()
                    }

                    Text(r.relationText).font(.system(size: 11)).foregroundColor(Theme.mist.opacity(0.8)).lineSpacing(3)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
    }

    private func facet(_ tag: String, _ p: Int, _ note: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Text(tag).font(Theme.serif(18, .medium)).foregroundColor(Theme.gold).frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Text("\(p)宮「\(Lore.name(p))」 — \(note)").font(Theme.serif(14)).foregroundColor(Theme.ivory)
                Text(Lore.keywords(p, 8).joined(separator: " · ")).font(.system(size: 11.5)).foregroundColor(Theme.mist)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
