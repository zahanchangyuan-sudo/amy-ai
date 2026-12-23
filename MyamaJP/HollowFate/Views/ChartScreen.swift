import SwiftUI

/// 命盤：本命三柱、九型人格、十二宮電視牆、十二宮含義。
struct ChartScreen: View {
    @EnvironmentObject var state: AppState
    let owner: Profile
    let destiny: Destiny
    @State private var detail: DetailItem?

    var body: some View {
        let t = state.t
        let lang = state.lang
        let accent = Z.typeColor(Enneagram.type(forLifeNumber: destiny.lifeNumber))
        let b = destiny.birth
        ScreenScaffold {
            ScreenHeader(en: "命盤", zh: t("本命十二宮盤", "The natal chart", "La carta natal", "La carta natale"),
                         code: "", accent: accent)

            HStack(spacing: 0) {
                stat(t.lifeNumber, "\(destiny.lifeNumber)", accent)
                divider
                stat(t.lifePalace, Palace.shortName(destiny.lifeNumber, lang: lang), Z.text)
                divider
                stat(t("生日", "Born", "Nacimiento", "Nascita"), String(format: "%04d.%02d.%02d", b.year, b.month, b.day), Z.text)
            }
            .padding(.vertical, 14)
            .background(CutCornerShape.zzz(16).fill(Z.panel.opacity(0.94)))
            .overlay(CutCornerShape.zzz(16).stroke(Z.line.opacity(0.7), lineWidth: 1))
            .overlay(alignment: .topLeading) { Rectangle().fill(accent).frame(width: 34, height: 4) }
            .popIn()

            EnneagramCard(lifeNumber: destiny.lifeNumber)
                .popIn(0.04)

            HStack {
                SectionHeader(index: "", title: t("十二宮盤", "The twelve palaces", "Los doce palacios", "I dodici palazzi"),
                              en: "", accent: accent)
                HStack(spacing: 8) {
                    legend(.good)
                    legend(.neutral)
                    legend(.bad)
                }
                .fixedSize()
            }
            PalaceList(rows: destiny.natalChart, lang: lang, accent: accent) { _, r in
                detail = DetailItem(row: r, triggers: .natal(r, in: destiny), context: t("本命", "Natal", "Natal", "Natale"))
            }
        }
        .sheet(item: $detail) { item in
            DetailSheet(item: item).environmentObject(state)
        }
    }

    private var divider: some View {
        Rectangle().fill(Z.line).frame(width: 1, height: 40)
    }

    private func stat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label).font(.system(size: 11, weight: .bold)).foregroundColor(Z.dim).lineLimit(1).minimumScaleFactor(0.7)
            Text(verbatim: value)
                .font(value.count <= 2 ? Z.display(36) : Z.heavy(20))
                .foregroundColor(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(height: 40)
        }
        .frame(maxWidth: .infinity)
    }

    private func legend(_ v: Verdict) -> some View {
        HStack(spacing: 4) {
            Text(v.glyph(state.lang))
                .font(.system(size: 12, weight: .black))
                .foregroundColor(Z.ink)
                .padding(.horizontal, 6)
                .background(Parallelogram(slant: 3).fill(v.color))
            if state.lang != .zh && lang != .ja && state.lang != .ja {
                Text(state.t.verdict(v)).font(.system(size: 11, weight: .bold)).foregroundColor(Z.dim)
            }
        }
    }
}

struct PalaceIndexRow: View {
    @EnvironmentObject var state: AppState
    let palace: Int
    let open: Bool
    let toggle: () -> Void

    var body: some View {
        let lang = state.lang
        VStack(alignment: .leading, spacing: 8) {
            Button(action: toggle) {
                HStack(spacing: 10) {
                    Text(String(format: "%02d", palace))
                        .font(Z.display(26))
                        .foregroundColor(open ? Z.green : Z.text)
                        .frame(width: 34, alignment: .leading)
                    ElementTag(element: Element.of(palace: palace), lang: lang, compact: true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(Palace.shortName(palace, lang: lang)).font(Z.heavy(14)).foregroundColor(Z.text)
                        Text(Palace.brief(palace, lang: lang)).font(.system(size: 11)).foregroundColor(Z.dim).lineLimit(2)
                    }
                    Spacer()
                    Image(systemName: open ? "minus" : "plus")
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(Z.dim)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if open {
                KeywordChips(words: Palace.keywords(palace, lang: lang))
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
            Rectangle().fill(Z.line).frame(height: 1)
        }
    }
}

