import SwiftUI

@main
struct JiuXingApp: App {
    init() {
        Self.styleBars()
        // 已移除「最近合過的人」，清掉舊版存下的紀錄
        UserDefaults.standard.removeObject(forKey: "recentMatches")
        // 截圖用：-demo 帶入 PDF 範例生日，-shot N 指定分頁
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("-demo") else { return }
        let cal = Calendar(identifier: .gregorian)
        let d = UserDefaults.standard
        d.set(cal.date(from: DateComponents(year: 2006, month: 1, day: 14))!.timeIntervalSince1970, forKey: "birth")
        d.set(cal.date(from: DateComponents(year: 2007, month: 1, day: 23))!.timeIntervalSince1970, forKey: "partner")
        d.set(true, forKey: "hasBirth")
        d.set(DemoArgs.value("-lang") ?? "zh", forKey: "lang")
        d.set("", forKey: "name")
    }

    /// 導覽列與分頁列：粗斜體標題、黑底
    private static func styleBars() {
        func italic(_ size: CGFloat) -> UIFont {
            let base = UIFont.systemFont(ofSize: size, weight: .black)
            let desc = base.fontDescriptor.withSymbolicTraits(.traitItalic) ?? base.fontDescriptor
            return UIFont(descriptor: desc, size: size)
        }
        let nav = UINavigationBarAppearance()
        nav.configureWithTransparentBackground()
        nav.largeTitleTextAttributes = [.font: italic(34), .foregroundColor: UIColor(white: 0.07, alpha: 1)]
        nav.titleTextAttributes = [.font: italic(17), .foregroundColor: UIColor(white: 0.07, alpha: 1)]
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.backgroundColor = UIColor(red: 0.95, green: 0.95, blue: 0.92, alpha: 0.94)
        scrolled.largeTitleTextAttributes = nav.largeTitleTextAttributes
        scrolled.titleTextAttributes = nav.titleTextAttributes
        UINavigationBar.appearance().scrollEdgeAppearance = nav
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
        UIScrollView.appearance().showsVerticalScrollIndicator = false
        UIScrollView.appearance().showsHorizontalScrollIndicator = false
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
