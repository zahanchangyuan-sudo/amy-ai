import SwiftUI

/// 一筆已儲存的個人出生資料。
struct Profile: Identifiable, Equatable, Hashable, Codable {
    var id: UUID
    var name: String
    var birth: BirthDate

    init(id: UUID = UUID(), name: String, birth: BirthDate) {
        self.id = id
        self.name = name
        self.birth = birth
    }

    init(name: String, date: Date) {
        self.init(name: name, birth: BirthDate(date, calendar: Calendar(identifier: .gregorian)))
    }

    func displayName(_ lang: Lang) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "PROXY" : trimmed
    }

    func destiny(anchor: YearAnchor) -> Destiny {
        Destiny(birth: birth, anchor: anchor)
    }

    var date: Date {
        Calendar(identifier: .gregorian).date(from: DateComponents(year: birth.year, month: birth.month, day: birth.day)) ?? Date()
    }

    var dotDate: String { String(format: "%04d.%02d.%02d", birth.year, birth.month, birth.day) }
}

/// 全域狀態：本人、語言、流年錨定。全部存在本機 UserDefaults。
@MainActor
final class AppState: ObservableObject {

    private enum Key {
        static let owner = "hf.owner"
        static let lang = "hf.lang"
        static let anchor = "hf.yearAnchor"
    }

    @Published var owner: Profile? { didSet { save(owner, to: Key.owner) } }
    @Published var lang: Lang = .zh { didSet { UserDefaults.standard.set(lang.rawValue, forKey: Key.lang) } }
    @Published var yearAnchor: YearAnchor = .fixed2017 {
        didSet { UserDefaults.standard.set(yearAnchor.rawValue, forKey: Key.anchor) }
    }

    var t: T { T(lang) }

    init() {
        let d = UserDefaults.standard
        owner = load(Profile.self, from: Key.owner)
        // 舊版存過的合盤紀錄，一律刪掉
        d.removeObject(forKey: "hf.others")
        if let raw = d.string(forKey: Key.lang), let l = Lang(rawValue: raw), Lang.available.contains(l) {
            lang = l
        } else {
            lang = Lang.detect()
        }
        yearAnchor = .fixed2017
        d.set(YearAnchor.fixed2017.rawValue, forKey: Key.anchor)
    }

    var destiny: Destiny? { owner.map { $0.destiny(anchor: .fixed2017) } }

    func reset() {
        owner = nil
    }

    private func save<V: Encodable>(_ value: V?, to key: String) {
        let d = UserDefaults.standard
        guard let value = value, let data = try? JSONEncoder().encode(value) else {
            d.removeObject(forKey: key)
            return
        }
        d.set(data, forKey: key)
    }

    private func load<V: Decodable>(_ type: V.Type, from key: String) -> V? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(V.self, from: data)
    }
}

/// 詳情頁裡「引動」那一段要列出的東西。
struct TriggerList {
    enum Kind { case luckAspects, natal }

    let kind: Kind
    /// 標題下的年份（流年引動本命時是那一年）。
    var span: String? = nil
    /// 每一項：以哪一宮去讀、那一列。
    let items: [TriggerItem]

    /// 某一年的流年所引動的本命宮位。
    static func yearNatal(_ y: Int, in destiny: Destiny) -> TriggerList {
        TriggerList(kind: .natal, span: "\(y)",
                    items: destiny.triggeredNatalRows(forYear: y).map { TriggerItem(palace: $0.palace, row: $0) })
    }

    /// 某一段大運所引動的本命宮位。
    static func luck(_ p: LuckPeriod, in destiny: Destiny) -> TriggerList {
        TriggerList(kind: .natal,
                    items: destiny.triggeredNatalRows(for: p).map { TriggerItem(palace: $0.palace, row: $0) })
    }

    /// 本命盤某一宮所引動的本命其他宮位。
    static func natal(_ row: PalaceRow, in destiny: Destiny) -> TriggerList {
        TriggerList(kind: .natal,
                    items: destiny.triggeredNatalRows(byNatal: row).map { TriggerItem(palace: $0.palace, row: $0) })
    }
}

/// 引動裡的一項。
struct TriggerItem {
    /// 用哪一宮去讀（大運方面用「第幾個方面」）。
    let palace: Int
    let row: PalaceRow
}

/// 要打開的一宮詳情。
struct DetailItem: Identifiable {
    let id = UUID()
    let row: PalaceRow
    /// 用哪一宮的含義去讀（大運十二方面用「第幾個方面」）。
    var displayPalace: Int? = nil
    var triggers: TriggerList? = nil
    /// 頂部的小標籤，例如「本命」「2026 流年」。
    var context: String = ""
}

enum Haptics {
    static func tap() { UIImpactFeedbackGenerator(style: .rigid).impactOccurred() }
    static func heavy() { UIImpactFeedbackGenerator(style: .heavy).impactOccurred() }
    static func success() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
}

/// 截圖用的啟動參數（CI 在模擬器上產生預覽圖），一般使用不會觸發。
enum Demo {
    private static var d: UserDefaults { .standard }
    static var skipBoot: Bool { d.bool(forKey: "demoSkipBoot") }
    static var tab: Int { d.integer(forKey: "demoTab") }
    static var reveal: Bool { d.bool(forKey: "demoReveal") }
    static var sheet: Bool { d.bool(forKey: "demoSheet") }
    static var aspects: Bool { d.bool(forKey: "demoAspects") }
    static var segment: Int { d.integer(forKey: "demoSeg") }
    static var hasProfile: Bool { d.bool(forKey: "demoProfile") }
    static let profile = Profile(name: "MIRO", birth: BirthDate(year: 2006, month: 1, day: 14))
    static let partner = Profile(name: "LOVE", birth: BirthDate(year: 2007, month: 1, day: 23))

    static func prepare() {
        if d.bool(forKey: "demoReset") {
            d.removeObject(forKey: "hf.owner")
        }
        if d.bool(forKey: "demoProfile") {
            let enc = JSONEncoder()
            d.set(try? enc.encode(profile), forKey: "hf.owner")
        }
        if d.bool(forKey: "demoReset") || d.bool(forKey: "demoProfile") {
            d.set(d.string(forKey: "demoLang") ?? "zh", forKey: "hf.lang")
        }
    }
}

