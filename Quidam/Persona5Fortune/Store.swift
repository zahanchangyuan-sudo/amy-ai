import Foundation
import SwiftUI

struct Person: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var birth: BirthDate
}

/// 所有資料只存在本機（UserDefaults），不會上傳。
final class Store: ObservableObject {
    @Published var owner: Person? {
        didSet {
            rebuildDestiny()
            save()
        }
    }
    @Published var others: [Person] = [] { didSet { save() } }
    @Published var anchor: YearAnchor = .fixed2017 {
        didSet {
            rebuildDestiny()
            save()
        }
    }
    @Published var lang: Lang = .zh {
        didSet {
            Lang.current = lang
            save()
        }
    }

    /// 快取目前命盤引擎，避免每次畫面重繪重複計算十二宮
    private(set) var destiny: Destiny?

    private let defaults = UserDefaults.standard

    init() {
        if let d = defaults.data(forKey: "owner"), let p = try? JSONDecoder().decode(Person.self, from: d) {
            owner = p
        }
        if let d = defaults.data(forKey: "others"), let list = try? JSONDecoder().decode([Person].self, from: d) {
            others = list
        }
        anchor = .fixed2017
        defaults.set(YearAnchor.fixed2017.rawValue, forKey: "anchor")
        let l = defaults.string(forKey: "lang").flatMap(Lang.init(rawValue:)) ?? Lang.systemDefault
        Lang.current = l
        lang = l
        rebuildDestiny()
    }

    private func rebuildDestiny() {
        guard let owner else {
            destiny = nil
            return
        }
        destiny = Destiny(birth: owner.birth, anchor: .fixed2017)
    }

    var displayName: String {
        let n = owner?.name.trimmingCharacters(in: .whitespaces) ?? ""
        return n.isEmpty ? L("你", "You", "Tú", "Tu") : n
    }

    func addOther(_ p: Person) {
        others.removeAll { $0.name == p.name && $0.birth == p.birth }
        others.insert(p, at: 0)
        if others.count > 20 { others = Array(others.prefix(20)) }
    }

    func reset() {
        owner = nil
        others = []
        anchor = .fixed2017
    }

    private func save() {
        if let owner, let d = try? JSONEncoder().encode(owner) {
            defaults.set(d, forKey: "owner")
        } else {
            defaults.removeObject(forKey: "owner")
        }
        if let d = try? JSONEncoder().encode(others) { defaults.set(d, forKey: "others") }
        defaults.set(anchor.rawValue, forKey: "anchor")
        defaults.set(lang.rawValue, forKey: "lang")
    }
}

enum Today {
    static let gregorian = Calendar(identifier: .gregorian)

    static var components: (year: Int, month: Int, day: Int) {
        let c = gregorian.dateComponents([.year, .month, .day], from: Date())
        return (c.year ?? 2026, c.month ?? 1, c.day ?? 1)
    }
}
