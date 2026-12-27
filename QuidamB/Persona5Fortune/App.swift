import SwiftUI
import UIKit

@main
struct HollowFortuneApp: App {
    @StateObject private var store = Store()

    init() {
        UIScrollView.appearance().showsVerticalScrollIndicator = false
        UIScrollView.appearance().showsHorizontalScrollIndicator = false
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

enum AppTab: Int, CaseIterable {
    case today, luck, chart, match, me

    var title: String {
        switch self {
        case .today: return L("今天", "Today", "Hoy", "Oggi")
        case .luck: return L("運勢", "Luck", "Suerte", "Sorte")
        case .chart: return L("命盤", "Chart", "Carta", "Carta")
        case .match: return L("合盤", "Synastry", "Sinastría", "Sinastria")
        case .me: return L("我", "Me", "Yo", "Io")
        }
    }

    var icon: String {
        switch self {
        case .today: return "sun.max.fill"
        case .luck: return "chart.line.uptrend.xyaxis"
        case .chart: return "circle.grid.3x3.fill"
        case .match: return "person.2.fill"
        case .me: return "person.crop.circle.fill"
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: Store
    @State private var tab: AppTab = .today
    /// 只有打開過的分頁才建立，啟動時只需畫出「今天」
    @State private var loaded: Set<AppTab> = [.today]
    @State private var luckMode = 0
    @State private var luckYear = Today.components.year
    @State private var luckAnnualStart = Today.components.year

    var body: some View {
        ZStack {
            ZBackground()
            if store.owner == nil {
                SetupView()
                    .transition(.opacity)
            } else {
                ZStack(alignment: .bottom) {
                    // 打開過的分頁常駐保留捲動位置，但不對整頁 ScrollView 做縮放或透明疊層動畫（避免離屏重繪掉幀）
                    ZStack {
                        TodayTab().tabLayer(tab == .today)
                        if loaded.contains(.luck) {
                            LuckTab(mode: $luckMode, year: $luckYear, annualStart: $luckAnnualStart)
                                .tabLayer(tab == .luck)
                        }
                        if loaded.contains(.chart) { ChartTab().tabLayer(tab == .chart) }
                        if loaded.contains(.match) { MatchTab().tabLayer(tab == .match) }
                        if loaded.contains(.me) { MeTab().tabLayer(tab == .me) }
                    }
                    .transaction { $0.animation = nil }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    TabBar(tab: Binding(get: { tab }, set: { t in
                        loaded.insert(t)
                        tab = t
                    }))
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.25), value: store.owner == nil)
        .id(store.lang)
        .environment(\.locale, store.lang.locale)
    }
}

struct TabBar: View {
    @Binding var tab: AppTab
    @State private var visualTab: AppTab
    @Namespace private var ns

    init(tab: Binding<AppTab>) {
        _tab = tab
        _visualTab = State(initialValue: tab.wrappedValue)
    }

    // 參考圖排版：切角長條（右上／左下切角）＋選中螢光平行四邊形，
    // 以 Quidam 黑底螢光風格重做；無偏移色影、無條紋層，左右嚴格對稱
    private let barShape = ChamferedBarShape(cut: 14)
    private let tileShape = ParallelogramShape(skew: 9)

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { t in
                let on = visualTab == t
                Button {
                    guard tab != t else { return }
                    Z.haptic(.light)
                    tab = t
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                        visualTab = t
                    }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: t.icon)
                            .font(.system(size: 19, weight: .black))
                        Text(t.title)
                            .font(Z.title(10.5))
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                            // 左右各預留 11pt（選中塊斜邊 skew 9＋塊邊距 3 的量級），
                            // 長標籤（Synastry/Sinastria/Sinastría）自動縮到可用寬內，
                            // 不被平行四邊形右斜邊遮住；長標籤再左移 1.5pt 平衡
                            // 斜邊在標籤高度處左右不對稱的可用邊距。tab 等寬不變。
                            .padding(.horizontal, 11)
                            .frame(maxWidth: .infinity)
                            .offset(x: t.title.count > 6 ? -1.5 : 0)
                    }
                    .foregroundColor(on ? .black : Z.dim)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .background {
                        if on {
                            // 選中：螢光黃綠平行四邊形（參考圖樣式），平滑滑動
                            tileShape
                                .fill(Z.lime)
                                .overlay(tileShape.stroke(Color.black, lineWidth: 2))
                                .padding(.horizontal, 3)
                                .matchedGeometryEffect(id: "tab", in: ns)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.title)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .background {
            ZStack {
                barShape
                    .fill(Z.panel)
                // 頂部細微螢光內光，讓黑底不死板
                barShape
                    .fill(
                        LinearGradient(colors: [Z.lime.opacity(0.07), .clear],
                                       startPoint: .top, endPoint: .center)
                    )
                barShape
                    .stroke(Color.white.opacity(0.16), lineWidth: 1)
            }
        }
        // 左緣與上方卡片左緣對齊（20pt），右緣與卡片右邊色線外緣對齊（16pt），
        // 導航欄左右總長與上方排版完全等寬；欄內五等分嚴格對稱
        .padding(.leading, 20)
        .padding(.trailing, 16)
        .padding(.bottom, 10)
        .onChange(of: tab) { newVal in
            if visualTab != newVal {
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                    visualTab = newVal
                }
            }
        }
    }
}

/// 切角長條：右上與左下切角（參考圖導航欄排版）
private struct ChamferedBarShape: Shape {
    var cut: CGFloat = 14
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - cut, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY + cut))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX + cut, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY - cut))
        p.closeSubpath()
        return p
    }
}

/// 平行四邊形選中塊：左右兩邊同向傾斜（參考圖樣式）
private struct ParallelogramShape: Shape {
    var skew: CGFloat = 9
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + skew, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX - skew, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

extension View {
    /// 分頁圖層：瞬間切換、零離屏縮放與透明疊層開銷
    func tabLayer(_ active: Bool) -> some View {
        self
            .opacity(active ? 1 : 0)
            .allowsHitTesting(active)
            .accessibilityHidden(!active)
            .zIndex(active ? 1 : 0)
    }
}

// MARK: - 首次設定

struct SetupView: View {
    @EnvironmentObject private var store: Store
    @State private var name = ""
    @State private var birth = Date(timeIntervalSince1970: 946_684_800)
    @FocusState private var focused: Bool

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("WELCOME, PROXY")
                        .font(Z.mono(12))
                        .foregroundColor(Z.lime)
                    Text("Quidam B")
                        .font(Z.title(44))
                        .italic()
                        .foregroundColor(Z.text)
                    HazardStripes().frame(height: 10).clipShape(Capsule())
                    Text(L("只要輸入生日，就能看日運、流月、流年與大運。",
                           "Enter your birthday to see your daily, monthly, annual and pillar readings.",
                           "Introduce tu fecha de nacimiento para ver tu lectura diaria, mensual, anual y de pilares.",
                           "Inserisci la tua data di nascita per vedere la lettura giornaliera, mensile, annuale e dei pilastri."))
                        .font(Z.body(15))
                        .foregroundColor(Z.dim)
                }
                .padding(.top, 30)

                ZCard(tag: L("① 你的名字", "① Your name", "① Tu nombre", "① Il tuo nome")) {
                    TextField("", text: $name)
                        .font(Z.title(22))
                        .foregroundColor(.black)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                        .focused($focused)
                        .submitLabel(.done)
                        .onSubmit { focused = false }
                }

                ZCard(tag: L("② 你的生日", "② Your birthday", "② Tu fecha de nacimiento", "② La tua data di nascita"), tagColor: Z.orange, accent: Z.orange) {
                    BirthPicker(date: $birth)
                }

                Button {
                    focused = false
                    Z.success()
                    store.owner = Person(name: cleaned(name), birth: BirthDate(from: birth))
                } label: {
                    Text(L("開始  ▶", "Start  ▶", "Empezar  ▶", "Inizia  ▶"))
                }
                .buttonStyle(ZButtonStyle())

                Text(L("資料只存在這台手機，不會上傳。", "Your data stays on this device and is never uploaded.",
                   "Tus datos se quedan en este dispositivo y nunca se envían.", "I tuoi dati restano su questo dispositivo e non vengono mai inviati."))
                    .font(Z.body(12))
                    .foregroundColor(Z.dim)
                    .frame(maxWidth: .infinity)
            }
            .padding(20)
        }
        .scrollIndicators(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private func cleaned(_ s: String) -> String {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? L("你", "You", "Tú", "Tu") : t
    }
}

struct BirthPicker: View {
    @Binding var date: Date

    var body: some View {
        DatePicker("", selection: $date, in: BirthRange.range, displayedComponents: .date)
            .datePickerStyle(.wheel)
            .labelsHidden()
            .environment(\.locale, Lang.current.locale)
            .frame(maxWidth: .infinity)
            .background(RoundedRectangle(cornerRadius: 12).fill(Z.panel2))
    }
}

enum BirthRange {
    private static let startDate = Today.gregorian.date(from: DateComponents(year: 1900, month: 1, day: 1)) ?? Date.distantPast
    static var range: ClosedRange<Date> { startDate...Date() }
}

extension BirthDate {
    init(from date: Date) {
        let c = Today.gregorian.dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year ?? 2000, month: c.month ?? 1, day: c.day ?? 1)
    }

    var date: Date {
        Today.gregorian.date(from: DateComponents(year: year, month: month, day: day)) ?? Date()
    }
}
