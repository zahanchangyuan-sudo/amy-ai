import SwiftUI
import UIKit
import JiugongCore

@main
struct JiugongApp: App {
    @StateObject private var store = Store()

    init() {
        let a = UITabBarAppearance()
        a.configureWithTransparentBackground()
        a.backgroundColor = UIColor(red: 0.05, green: 0.05, blue: 0.09, alpha: 0.94)
        a.shadowColor = UIColor(red: 0.85, green: 0.72, blue: 0.45, alpha: 0.18)
        UITabBar.appearance().standardAppearance = a
        UITabBar.appearance().scrollEdgeAppearance = a
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .preferredColorScheme(.dark)
        }
    }
}

final class Store: ObservableObject {
    @Published var birth: BirthDate? {
        didSet { save() }
    }

    init() {
        let d = UserDefaults.standard
        let y = d.integer(forKey: "birth.y")
        if y > 0 {
            birth = BirthDate(year: y, month: d.integer(forKey: "birth.m"), day: d.integer(forKey: "birth.d"))
        }
    }

    var destiny: Destiny? { birth.map { Destiny($0) } }

    private func save() {
        let d = UserDefaults.standard
        if let b = birth {
            d.set(b.year, forKey: "birth.y"); d.set(b.month, forKey: "birth.m"); d.set(b.day, forKey: "birth.d")
        } else {
            d.removeObject(forKey: "birth.y")
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store

    var body: some View {
        ZStack {
            Backdrop()
            if let d = store.destiny {
                TabView {
                    TodayView(destiny: d)
                        .tabItem { Label("今日", systemImage: "sun.and.horizon") }
                    ChartView(destiny: d)
                        .tabItem { Label("命盤", systemImage: "circle.grid.cross") }
                    FlowView(destiny: d)
                        .tabItem { Label("運程", systemImage: "wave.3.right") }
                    SynastryView(destiny: d)
                        .tabItem { Label("合盤", systemImage: "circle.circle") }
                    LoreView()
                        .tabItem { Label("宮義", systemImage: "book.closed") }
                }
                .tint(Theme.gold)
            } else {
                OnboardingView()
            }
        }
    }
}

// MARK: - 首次啟動

struct OnboardingView: View {
    @EnvironmentObject var store: Store
    @State private var date = BirthDate(year: 2000, month: 1, day: 1).date
    @State private var appear = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            WheelGlyph().frame(width: 120, height: 120).opacity(appear ? 1 : 0).scaleEffect(appear ? 1 : 0.9)
            VStack(spacing: 10) {
                Text("九宮鏡").font(Theme.serif(40, .medium)).tracking(8).foregroundColor(Theme.ivory)
                Text("以生辰為鏡，照見十二宮").font(Theme.serif(15)).tracking(2).foregroundColor(Theme.mist)
            }
            BirthPicker(date: $date)
            Button {
                withAnimation(.easeInOut) { store.birth = BirthDate(date: date) }
            } label: {
                Text("排　盤").font(Theme.serif(17, .medium)).tracking(6)
                    .foregroundColor(Theme.bg0)
                    .frame(maxWidth: .infinity).padding(.vertical, 15)
                    .background(Capsule().fill(Theme.gold))
            }
            .padding(.horizontal, 36)
            Spacer()
            Text("僅供娛樂與自我覺察").font(.system(size: 11)).foregroundColor(Theme.mist.opacity(0.7))
        }
        .padding()
        .onAppear { withAnimation(.easeOut(duration: 1.2)) { appear = true } }
    }
}

struct BirthPicker: View {
    @Binding var date: Date
    var body: some View {
        DatePicker("生日", selection: $date, in: range, displayedComponents: .date)
            .datePickerStyle(.wheel)
            .labelsHidden()
            .environment(\.locale, Locale(identifier: "zh_Hant_TW"))
            .colorScheme(.dark)
    }
    private var range: ClosedRange<Date> {
        BirthDate(year: 1900, month: 1, day: 1).date...BirthDate(year: 2100, month: 12, day: 31).date
    }
}

/// 小型裝飾輪盤（首頁用）
struct WheelGlyph: View {
    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let R = min(size.width, size.height) / 2 - 1
            for (r, op) in [(R, 0.8), (R * 0.93, 0.35), (R * 0.5, 0.6)] {
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2)),
                           with: .color(Theme.gold.opacity(op)), lineWidth: 1)
            }
            for k in 0..<12 {
                let a = Double(k) * .pi / 6
                var p = Path()
                p.move(to: CGPoint(x: c.x + CGFloat(cos(a)) * R * 0.82, y: c.y + CGFloat(sin(a)) * R * 0.82))
                p.addLine(to: CGPoint(x: c.x + CGFloat(cos(a)) * R * 0.93, y: c.y + CGFloat(sin(a)) * R * 0.93))
                ctx.stroke(p, with: .color(Theme.gold.opacity(0.8)), lineWidth: 1)
            }
            for i in -1...1 {
                for j in -1...1 {
                    let s: CGFloat = (i == 0 && j == 0) ? 5 : 3.4
                    let x = c.x + CGFloat(i) * R * 0.2, y = c.y + CGFloat(j) * R * 0.2
                    ctx.fill(Path(ellipseIn: CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)), with: .color(Theme.gold))
                }
            }
        }
    }
}

// MARK: - 設定

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var date = Date()

    var body: some View {
        ZStack {
            Backdrop()
            VStack(spacing: 24) {
                Capsule().fill(Theme.mist.opacity(0.4)).frame(width: 40, height: 4).padding(.top, 10)
                Text("修改生辰").font(Theme.serif(22, .medium)).foregroundColor(Theme.ivory)
                BirthPicker(date: $date)
                Button {
                    store.birth = BirthDate(date: date)
                    dismiss()
                } label: {
                    Text("重新排盤").font(Theme.serif(16, .medium)).tracking(4).foregroundColor(Theme.bg0)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Capsule().fill(Theme.gold))
                }
                .padding(.horizontal, 30)
                Text("所有資料只存在這台手機上。\n命理內容僅供娛樂與自我覺察參考。")
                    .font(.system(size: 12)).multilineTextAlignment(.center).foregroundColor(Theme.mist)
                Spacer()
            }
            .padding()
        }
        .onAppear { if let b = store.birth { date = b.date } }
    }
}
