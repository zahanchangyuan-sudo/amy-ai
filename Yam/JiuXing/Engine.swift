import Foundation

// 九型十二宮算命系統：排盤與推運邏輯

/// 九進制：數字逐位相加，直到不大於 9
func reduce9(_ n: Int) -> Int {
    var n = n
    while n > 9 { n = digitSum(n) }
    return n
}

/// 十二進制：結果落在 1...12
func mod12(_ n: Int) -> Int {
    let r = ((n % 12) + 12) % 12
    return r == 0 ? 12 : r
}

func digitSum(_ n: Int) -> Int {
    String(abs(n)).compactMap { $0.wholeNumberValue }.reduce(0, +)
}

enum Element: String {
    case metal = "金", wood = "木", water = "水", fire = "火", earth = "土"

    static func of(_ palace: Int) -> Element {
        switch palace {
        case 2, 7: return .metal
        case 9, 12: return .wood
        case 3, 4, 6: return .water
        case 1, 5, 8: return .fire
        default: return .earth // 10, 11
        }
    }

    /// 我生者
    var generates: Element {
        switch self {
        case .wood: return .fire
        case .fire: return .earth
        case .earth: return .metal
        case .metal: return .water
        case .water: return .wood
        }
    }

    /// 我克者
    var controls: Element {
        switch self {
        case .wood: return .earth
        case .earth: return .water
        case .water: return .fire
        case .fire: return .metal
        case .metal: return .wood
        }
    }
}

enum Verdict: String {
    case good = "好", bad = "壞", upright = "正"
}

struct Triple: Equatable {
    var year: Int
    var month: Int
    var day: Int

    var text: String { "\(year)；\(month)；\(day)" }

    static func + (l: Triple, r: Triple) -> Triple {
        Triple(year: mod12(l.year + r.year), month: mod12(l.month + r.month), day: mod12(l.day + r.day))
    }

    func shifted(_ k: Int) -> Triple {
        Triple(year: mod12(year + k), month: mod12(month + k), day: mod12(day + k))
    }

    /// 由年月兩柱五行的生克，得出結果宮位與「因」宮位
    var reading: Reading {
        let a = year, b = month, c = day
        let ea = Element.of(a), eb = Element.of(b)
        if ea == eb {
            return Reading(verdict: .upright, result: c, cause: mod12(mod12(a + c) + mod12(b + c)))
        }
        if ea.generates == eb { // 年生月：被生者為月
            return Reading(verdict: .good, result: mod12(b + c), cause: mod12(a + c))
        }
        if eb.generates == ea { // 月生年：被生者為年
            return Reading(verdict: .good, result: mod12(a + c), cause: mod12(b + c))
        }
        if ea.controls == eb { // 年克月：被克者為月
            return Reading(verdict: .bad, result: mod12(b + c), cause: mod12(a + c))
        }
        // 月克年：被克者為年
        return Reading(verdict: .bad, result: mod12(a + c), cause: mod12(b + c))
    }
}

struct Reading: Equatable {
    var verdict: Verdict
    var result: Int
    var cause: Int

    var text: String { "\(verdict.rawValue)\(result)因\(cause)" }

    /// 果或因是這一宮
    func involves(_ palace: Int) -> Bool { result == palace || cause == palace }
}

struct PalaceRow: Identifiable {
    var id: Int { index }
    var index: Int
    var palace: Int
    var triple: Triple
    var reading: Reading { triple.reading }
}

/// 從起始宮位開始倒序排出十二宮；第 i 行的三柱為 base + (i + offset)
func buildChart(base: Triple, startPalace: Int, offset: Int) -> [PalaceRow] {
    (0..<12).map { i in
        PalaceRow(index: i, palace: mod12(startPalace - i), triple: base.shifted(i + offset))
    }
}

struct Chart {
    let birthYear: Int
    let base: Triple
    let lifeNumber: Int
    let rows: [PalaceRow]

    init(year: Int, month: Int, day: Int) {
        birthYear = year
        base = Triple(year: reduce9(digitSum(year)), month: reduce9(digitSum(month)), day: reduce9(digitSum(day)))
        lifeNumber = reduce9(base.year + base.month + base.day)
        rows = buildChart(base: base, startPalace: lifeNumber, offset: 1)
    }

    init(date: Date) {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        self.init(year: c.year!, month: c.month!, day: c.day!)
    }

    /// 流年：命宮首列固定對應 2017 年，之後每年倒序一宮，十二年一輪
    func rowIndex(forYear y: Int) -> Int {
        ((y - 2017) % 12 + 12) % 12
    }

    func yearRow(_ y: Int) -> PalaceRow { rows[rowIndex(forYear: y)] }

    /// 盤面每行對應的年份（取包含 referenceYear 的那一輪十二年）
    func year(forRow i: Int, around referenceYear: Int) -> Int {
        let first = referenceYear - rowIndex(forYear: referenceYear)
        return first + i
    }

    /// 大運：出生年位於九宮中靈數的下一位，走到第⑨位為一個大運結束，之後每九年一個大運
    func majorPeriod(containing y: Int) -> ClosedRange<Int> {
        if y < birthYear {
            var end = birthYear - 1
            var start = end - 8
            while y < start {
                end = start - 1
                start = end - 8
            }
            return start...end
        }
        let pos = lifeNumber % 9 + 1
        let firstEnd = birthYear + (9 - pos)
        if y <= firstEnd { return birthYear...firstEnd }
        let start = firstEnd + 1 + ((y - firstEnd - 1) / 9) * 9
        return start...(start + 8)
    }

    func majorPeriods(count: Int) -> [ClosedRange<Int>] {
        var result: [ClosedRange<Int>] = []
        var y = birthYear
        for _ in 0..<count {
            let p = majorPeriod(containing: y)
            result.append(p)
            y = p.upperBound + 1
        }
        return result
    }

    /// 大運的運勢 = 該大運第一年的流年
    func majorRow(containing y: Int) -> PalaceRow { yearRow(majorPeriod(containing: y).lowerBound) }

    /// 流月：大運三柱 + 流年三柱，一月從流年宮位減一開始倒序
    func monthRows(year y: Int) -> [PalaceRow] {
        let yr = yearRow(y)
        let base = majorRow(containing: y).triple + yr.triple
        return buildChart(base: base, startPalace: yr.palace - 1, offset: 0)
    }

    /// 大運十二方面：以大運最後一年的流年三柱為 1 宮，之後每宮加一
    func aspects(of period: ClosedRange<Int>) -> [PalaceRow] {
        let base = yearRow(period.upperBound).triple
        return (0..<12).map { PalaceRow(index: $0, palace: $0 + 1, triple: base.shifted($0)) }
    }

    /// 流年引動：流年走幾宮，就引動所屬大運十二方面中「果」或「因」為該宮的方面
    /// 例：2006/1/14，2025 走 9宮 → 6宮 好2因9、12宮 壞9因2
    func activated(year y: Int) -> [PalaceRow] {
        let walked = yearRow(y).palace
        return aspects(of: majorPeriod(containing: y)).filter { $0.reading.involves(walked) }
    }

    /// 流年引動本命：流年走幾宮，就引動本命盤中「果」或「因」為該宮的宮位
    /// 例：2006/1/14，2026 走 8宮 → 本命 5宮 壞3因8、11宮 壞8因3
    func activatedNatalByYear(_ y: Int) -> [PalaceRow] {
        let walked = yearRow(y).palace
        return rows.filter { $0.reading.involves(walked) }
    }

    /// 大運引動：大運走幾宮，就引動本命盤中「果」或「因」為該宮的宮位
    /// 例：2019–2027 走 3宮 → 本命 5宮 壞3因8、11宮 壞8因3
    func activatedByMajor(_ period: ClosedRange<Int>) -> [PalaceRow] {
        let walked = yearRow(period.lowerBound).palace
        return rows.filter { $0.reading.involves(walked) }
    }

    /// 名字合盤：每個英文字母取 26 字母順序（a=1 … z=26），加靈數後十二進制，得本命盤的那一宮
    /// 例：2006/1/14（靈數 5），china：c 3 → 8宮、h 8 → 1宮、i 9 → 2宮、n 14 → 7宮、a 1 → 6宮
    func letterRows(_ name: String) -> [LetterRow] {
        name.lowercased().unicodeScalars.compactMap { u -> LetterRow? in
            guard (97...122).contains(u.value) else { return nil }
            let value = Int(u.value) - 96
            let palace = mod12(lifeNumber + value)
            return LetterRow(letter: Character(u), value: value, row: rows.first { $0.palace == palace }!)
        }
    }

    /// 本命引動：本命盤某宮，引動本命盤中「果」或「因」為該宮的其他宮位
    /// 例：2006/1/14，本命 9宮 → 2宮 好2因9、8宮 壞9因2
    func activatedInNatal(_ row: PalaceRow) -> [PalaceRow] {
        rows.filter { $0.index != row.index && $0.reading.involves(row.palace) }
    }

    /// 日運（白天）：十二進制。靈數 + (靈數 + 月) + 月的各位數 + 日的各位數
    /// 例：靈數 5，10/21 → 5 + (5+10→3) + 1 + 3 = 12
    func dayPalace(month: Int, day: Int) -> Int {
        mod12(lifeNumber + mod12(lifeNumber + month) + digitSum(month) + digitSum(day))
    }

    /// 日運（晚上）：九進制
    func nightPalace(month: Int, day: Int) -> Int {
        reduce9(lifeNumber + digitSum(month) + digitSum(day))
    }
}

struct LetterRow {
    let letter: Character
    let value: Int
    let row: PalaceRow
}

/// 合盤：兩個命盤三柱逐柱相加（十二進制）
struct MatchChart {
    let base: Triple
    let lifeNumber: Int
    let rows: [PalaceRow]

    init(_ a: Chart, _ b: Chart) {
        base = a.base + b.base
        lifeNumber = reduce9(base.year + base.month + base.day)
        rows = buildChart(base: base, startPalace: lifeNumber, offset: 1)
    }
}
