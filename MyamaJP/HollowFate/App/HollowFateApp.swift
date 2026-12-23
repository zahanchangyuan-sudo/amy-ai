import SwiftUI

@main
struct HollowFateApp: App {
    @StateObject private var state = AppState()

    init() {
        Demo.prepare()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
                .preferredColorScheme(.light)
                .tint(Z.lime)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var state: AppState
    @State private var booted = true

    var body: some View {
        ZStack {
            Z.bg.ignoresSafeArea()
            if !booted {
                BootView {
                    withAnimation(.easeInOut(duration: 0.35)) { booted = true }
                }
                .transition(.opacity)
            } else if let owner = state.owner {
                MainView(owner: owner)
                    .id("\(owner.birth.year)-\(owner.birth.month)-\(owner.birth.day)-\(state.yearAnchor.rawValue)")
                    .transition(.opacity)
            } else {
                RegisterView()
                    .transition(.opacity)
            }
        }
    }
}

struct BootView: View {
    @EnvironmentObject var state: AppState
    var onDone: () -> Void
    @State private var progress: CGFloat = 0
    @State private var lines: [String] = []

    var body: some View {
        let t = state.t
        let script = [
            "> 本命ノード ........ オンライン",
            "> " + t("九型人格資料庫", "ENNEAGRAM DATABASE", "BASE ENEAGRAMA", "DATABASE ENNEAGRAMMA") + " ...... 読み込み完了",
            "> " + t("十二宮矩陣", "TWELVE-PALACE MATRIX", "MATRIZ 12 PALACIOS", "MATRICE 12 PALAZZI") + " ...... 同期完了",
            "> 運命の信号 ...... ロック完了",
        ]
        ZStack {
            ZBackground()
            VStack(spacing: 20) {
                Spacer()
                TVBot(size: 136)
                GlitchText(text: "MYAMA JP", font: Z.display(60))
                Text(t("空洞命書 · 九型十二宮", "NINE & TWELVE · FATE TERMINAL", "NUEVE Y DOCE · TERMINAL", "NOVE E DODICI · TERMINALE"))
                    .font(Z.heavy(15))
                    .foregroundColor(Z.green)
                    .tracking(3)
                    .skew()
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(lines, id: \.self) { l in
                        Text(verbatim: l).font(Z.mono(11)).foregroundColor(Z.dim)
                            .transition(.move(edge: .leading).combined(with: .opacity))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .frame(height: 76, alignment: .top)
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Rectangle().fill(Z.panel2)
                        HazardStripes(a: Z.lime, b: Z.ink, width: 7)
                            .frame(width: g.size.width * progress)
                    }
                }
                .frame(height: 12)
                .overlay(Rectangle().stroke(Z.line, lineWidth: 1))
                HStack {
                    Text("読み込み中").font(Z.mono(10)).foregroundColor(Z.dim)
                    Spacer()
                    Text(verbatim: "\(Int(progress * 100))%").font(Z.display(18)).foregroundColor(Z.green)
                }
                Spacer()
            }
            .padding(.horizontal, 34)
        }
        .task {
            for (i, l) in script.enumerated() {
                try? await Task.sleep(nanoseconds: 240_000_000)
                withAnimation(.easeOut(duration: 0.25)) {
                    lines.append(l)
                    progress = CGFloat(i + 1) / CGFloat(script.count)
                }
            }
            try? await Task.sleep(nanoseconds: 350_000_000)
            onDone()
        }
    }
}

enum Tab: Int, CaseIterable, Hashable {
    case today, chart, fortune, sync, settings

    func title(_ t: T) -> String {
        switch self {
        case .today: return t("今日", "Today", "Hoy", "Oggi")
        case .chart: return t("命盤", "Chart", "Carta", "Carta")
        case .fortune: return t("運程", "Fortune", "Destino", "Sorte")
        case .sync: return t("合盤", "Synastry", "Sinastría", "Sinastria")
        case .settings: return t("設定", "Settings", "Ajustes", "Impost.")
        }
    }

    var en: String { ["今日", "命盤", "運勢", "相性", "設定"][rawValue] }
    var icon: String { ["bolt.fill", "square.grid.3x3.fill", "sparkles", "person.2.fill", "gearshape.fill"][rawValue] }
}

struct MainView: View {
    @EnvironmentObject var state: AppState
    let owner: Profile
    @State private var tab: Tab = Tab(rawValue: Demo.tab) ?? .today
    @State private var loaded: Set<Tab> = [Tab(rawValue: Demo.tab) ?? .today]

    var body: some View {
        let destiny = owner.destiny(anchor: state.yearAnchor)
        let accent = Z.typeColor(destiny.lifeNumber)
        ZStack(alignment: .bottom) {
            ZBackground(accent: accent)
            ZStack {
                if loaded.contains(.today) { TodayView(owner: owner, destiny: destiny).hfTabLayer(tab == .today) }
                if loaded.contains(.chart) { ChartScreen(owner: owner, destiny: destiny).hfTabLayer(tab == .chart) }
                if loaded.contains(.fortune) { FortuneView(destiny: destiny).hfTabLayer(tab == .fortune) }
                if loaded.contains(.sync) { SyncView(destiny: destiny).hfTabLayer(tab == .sync) }
                if loaded.contains(.settings) { SettingsView(owner: owner, destiny: destiny).hfTabLayer(tab == .settings) }
            }
            .transaction { $0.animation = nil }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            ZTabBar(selection: Binding(get: { tab }, set: { next in
                loaded.insert(next)
                tab = next
            }))
        }
    }
}

extension View {
    func hfTabLayer(_ active: Bool) -> some View {
        self
            .opacity(active ? 1 : 0)
            .allowsHitTesting(active)
            .accessibilityHidden(!active)
            .zIndex(active ? 1 : 0)
    }
}

struct ZTabBar: View {
    @EnvironmentObject var state: AppState
    @Binding var selection: Tab
    @Namespace private var ns

    private let barShape = CutCornerShape.zzz(14)

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Tab.allCases, id: \.self) { t in
                tabButton(t)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background {
            barShape
                .fill(.ultraThinMaterial)
                .overlay(barShape.fill(Z.paper.opacity(0.68)))
                .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 6)
                .shadow(color: Color.black.opacity(0.06), radius: 3, x: 0, y: 1)
        }
        .overlay {
            barShape
                .stroke(Z.ink.opacity(0.16), lineWidth: 1.2)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func tabButton(_ tab: Tab) -> some View {
        let on = tab == selection
        return Button {
            guard tab != selection else { return }
            Haptics.tap()
            withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) { selection = tab }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: tab.icon)
                    .font(.system(size: 15, weight: .bold))
                Text(tab.title(state.t))
                    .font(.system(size: 10, weight: .black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .minimumScaleFactor(0.65)
            }
            .padding(.horizontal, 6)
            .foregroundColor(on ? Z.ink : Z.dim)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .contentShape(Rectangle())
            .background {
                if on {
                    Parallelogram(slant: 8)
                        .fill(Z.lime)
                        .matchedGeometryEffect(id: "tab", in: ns)
                        .shadow(color: Z.lime.opacity(0.45), radius: 6, x: 0, y: 2)
                }
            }
        }
        .buttonStyle(.plain)
    }
}

