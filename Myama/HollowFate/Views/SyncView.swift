import SwiftUI

/// 合盤：輸入對方的名字（名字合盤）或生日（生日合盤）。
struct SyncView: View {
    @EnvironmentObject var state: AppState
    let destiny: Destiny
    @State private var name = ""
    @State private var date = Calendar(identifier: .gregorian).date(from: DateComponents(year: 2000, month: 1, day: 1)) ?? Date()
    @State private var partner: Profile?
    /// 名字合盤的名字（有值時顯示名字合盤的結果）。
    @State private var nameSync: String?
    @State private var detail: DetailItem?
    @State private var editing = false

    private var hasResult: Bool { partner != nil || nameSync != nil }

    var body: some View {
        let t = state.t
        ScreenScaffold {
            ScreenHeader(en: "CO-OP SYNC", zh: t("合盤 · 雙人協同", "Synastry · two-player mode", "Sinastría · modo dúo", "Sinastria · modalità duo"),
                         code: "2P MODE", accent: Z.pink)

            if hasResult, !editing {
                Button {
                    Haptics.tap()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { editing = true }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.triangle.2.circlepath").font(.system(size: 12, weight: .black))
                        Text(t("更換合盤對象", "Change partner", "Cambiar persona", "Cambia persona")).font(Z.heavy(13))
                    }
                    .foregroundColor(Z.paper)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Parallelogram(slant: 6).fill(Z.ink))
                }
                .buttonStyle(PressStyle())
                if let p = partner {
                    SyncResult(me: state.owner, meDestiny: destiny, partner: p) { item in detail = item }
                        .id(p.id)
                } else if let n = nameSync {
                    NameSyncResult(name: n, destiny: destiny) { item in detail = item }
                        .id(n)
                }
            } else {
                // 名字合盤
                VStack(alignment: .leading, spacing: 14) {
                    SectionHeader(index: "P1", title: t("對方的名字", "Their name", "Su nombre", "Il suo nome"),
                                  en: "NAME SYNC", accent: Z.pink)
                    ZTextField(placeholder: t("英文字母", "English letters", "Letras inglesas", "Lettere inglesi"), text: $name)
                }
                .zPanel(Z.pink)

                ZButton(title: t("開始合盤", "Sync charts", "Combinar cartas", "Combina le carte"), color: Z.pink) {
                    guard !destiny.namePalaces(name).isEmpty else { return }
                    let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { nameSync = n; partner = nil; editing = false }
                }

                // 生日合盤（不需要名字）
                VStack(alignment: .leading, spacing: 14) {
                    SectionHeader(index: "P2", title: t("對方的出生資料", "The other person's birth details", "Datos de la otra persona", "Dati dell'altra persona"),
                                  en: "PARTNER DATA", accent: Z.pink)
                    BirthWheel(date: $date, lang: state.lang)
                }
                .zPanel(Z.pink)

                ZButton(title: t("開始合盤", "Sync charts", "Combinar cartas", "Combina le carte"), color: Z.pink) {
                    let p = Profile(name: "", date: date)
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { partner = p; nameSync = nil; editing = false }
                }
            }
        }
        .sheet(item: $detail) { item in
            DetailSheet(item: item).environmentObject(state)
        }
        .onAppear {
            // 截圖用的示範合盤對象（一般使用者不會觸發）
            if !hasResult, Demo.hasProfile {
                partner = Demo.partner
            }
        }
    }
}

/// 名字合盤的結果：名字裡每個字母對到本命盤的那一宮（點開看詳情與引動）。
struct NameSyncResult: View {
    @EnvironmentObject var state: AppState
    let name: String
    let destiny: Destiny
    let onOpen: (DetailItem) -> Void

    var body: some View {
        let t = state.t
        let lang = state.lang
        let items = destiny.namePalaces(name)
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(index: "01", title: t("名字合盤", "Name synastry", "Sinastría por nombre", "Sinastria per nome") + " · " + name,
                          en: "NAME SYNC", accent: Z.pink)
            VStack(spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    Button {
                        Haptics.tap()
                        onOpen(DetailItem(row: item.row,
                                          triggers: .natal(item.row, in: destiny),
                                          context: t("名字合盤", "Name synastry", "Sinastría por nombre", "Sinastria per nome") + " · \(item.letter)"))
                    } label: {
                        RowLine(row: item.row, lang: lang, label: String(item.letter), accent: Z.pink)
                    }
                    .buttonStyle(PressStyle())
                }
            }
            .zPanel(Z.pink)
            .popIn()
        }
    }
}

struct SyncResult: View {
    @EnvironmentObject var state: AppState
    let me: Profile?
    let meDestiny: Destiny
    let partner: Profile
    let onOpen: (DetailItem) -> Void

    var body: some View {
        let t = state.t
        let lang = state.lang
        let other = partner.destiny(anchor: state.yearAnchor)
        let syn = meDestiny.synastry(with: other)

        VStack(alignment: .leading, spacing: 18) {
            // VS 卡
            HStack(spacing: 0) {
                side(me?.displayName(lang) ?? "PROXY", meDestiny, Z.green, .leading)
                ZStack {
                    Parallelogram(slant: 10).fill(Z.pink).frame(width: 54, height: 40)
                    Text("VS").font(Z.display(28)).foregroundColor(Z.ink)
                }
                side(partner.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                     ? t("對方", "Partner", "Pareja", "Partner") : partner.displayName(lang),
                     other, Z.cyan, .trailing)
            }
            .padding(14)
            .background(CutCornerShape.zzz(20).fill(Z.panel))
            .overlay(HalftoneField(color: Z.pink.opacity(0.12), spacing: 9).clipShape(CutCornerShape.zzz(20)))
            .overlay(CutCornerShape.zzz(20).stroke(Z.pink.opacity(0.6), lineWidth: 1.5))
            .popIn()

            SectionHeader(index: "02", title: t("合盤十二宮", "The combined twelve palaces", "Los doce palacios combinados", "I dodici palazzi combinati"),
                          en: "CO-OP GRID", accent: Z.pink)
            PalaceList(rows: syn.chart, lang: lang) { _, r in
                onOpen(DetailItem(row: r, context: t("合盤", "Synastry", "Sinastría", "Sinastria")))
            }
        }
    }

    private func side(_ name: String, _ d: Destiny, _ color: Color, _ alignment: HorizontalAlignment) -> some View {
        let t = state.t
        let type = Enneagram.type(forLifeNumber: d.lifeNumber)
        return VStack(alignment: alignment, spacing: 4) {
            Text(name).font(Z.heavy(16)).foregroundColor(Z.text).lineLimit(1).minimumScaleFactor(0.7)
            Text(verbatim: String(format: "%04d.%02d.%02d", d.birth.year, d.birth.month, d.birth.day)).font(Z.mono(10)).foregroundColor(Z.dim)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(t.lifeNumber).font(.system(size: 10, weight: .heavy)).foregroundColor(Z.dim)
                Text(verbatim: "\(d.lifeNumber)").font(Z.display(34)).foregroundColor(color)
            }
            Text(Enneagram.name(type, lang: state.lang))
                .font(.system(size: 11, weight: .heavy))
                .foregroundColor(Z.text.opacity(0.8))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}

