import Foundation

// 九型十二宮推算引擎
// 完全依照《九型十二宮算命系統方法》：本命盤、流年、大運、流月、日運（日／夜）、合盤。

public enum Num {
    static func mod(_ a: Int, _ n: Int) -> Int { let r = a % n; return r < 0 ? r + n : r }
    /// 九進制：1…9
    public static func r9(_ n: Int) -> Int { mod(n - 1, 9) + 1 }
    /// 十二進制：1…12
    public static func r12(_ n: Int) -> Int { mod(n - 1, 12) + 1 }
    public static func digitSum(_ n: Int) -> Int {
        var v = abs(n), s = 0
        while v > 0 { s += v % 10; v /= 10 }
        return s
    }
    /// 生命靈數：反覆把各位數相加，直到不大於 9。
    public static func reduce9(_ n: Int) -> Int { n <= 0 ? 9 : r9(n) }
}

// MARK: - 五行

public enum Element: Int, CaseIterable {
    case metal, wood, water, fire, earth

    public var name: String { ["金", "木", "水", "火", "土"][rawValue] }
    /// 金生水、木生火、水生木、火生土、土生金
    public var generates: Element { [.water, .fire, .wood, .earth, .metal][rawValue] }
    /// 金克木、木克土、水克火、火克金、土克水
    public var overcomes: Element { [.wood, .earth, .fire, .metal, .water][rawValue] }

    // 金：2、7　木：9、12　水：3、4、6　火：1、5、8　土：10、11
    static let table: [Element] = [.fire, .metal, .water, .water, .fire, .water,
                                   .metal, .fire, .wood, .earth, .earth, .wood]
    public static func of(_ palace: Int) -> Element { table[Num.r12(palace) - 1] }
}

// MARK: - 判讀

public enum Verdict: Int, Hashable {
    case good, neutral, bad
    public var label: String { ["好", "正", "壞"][rawValue] }
}

public enum Relation: Hashable {
    case same, yearGenerates, monthGenerates, yearOvercomes, monthOvercomes
}

public struct Triple: Hashable {
    public let y: Int, m: Int, d: Int
    public init(_ y: Int, _ m: Int, _ d: Int) { self.y = Num.r12(y); self.m = Num.r12(m); self.d = Num.r12(d) }
    public func shifted(_ n: Int) -> Triple { Triple(y + n, m + n, d + n) }
    public static func + (a: Triple, b: Triple) -> Triple { Triple(a.y + b.y, a.m + b.m, a.d + b.d) }
    public var lifeNumber: Int { Num.reduce9(y + m + d) }
    public var text: String { "\(y)；\(m)；\(d)" }
}

public struct Reading: Hashable {
    public let verdict: Verdict
    public let result: Int
    public let cause: Int
    public let relation: Relation
    public var text: String { "\(verdict.label)\(result)因\(cause)" }
}

public struct Row: Hashable, Identifiable {
    public let index: Int
    public let palace: Int
    public let triple: Triple
    public let reading: Reading
    public var id: Int { index }
    public var text: String { "\(palace)宮 \(reading.text)" }

    /// 例：年柱 9（木）· 月柱 2（金）　金克木
    public var relationText: String {
        let ye = Element.of(triple.y), me = Element.of(triple.m)
        let head = "年柱 \(triple.y)（\(ye.name)）· 月柱 \(triple.m)（\(me.name)）· 日柱 \(triple.d)"
        let tail: String
        switch reading.relation {
        case .same: tail = "同屬\(ye.name)，同氣相助"
        case .yearGenerates: tail = "\(ye.name)生\(me.name)，相生"
        case .monthGenerates: tail = "\(me.name)生\(ye.name)，相生"
        case .yearOvercomes: tail = "\(ye.name)克\(me.name)，相剋"
        case .monthOvercomes: tail = "\(me.name)克\(ye.name)，相剋"
        }
        return head + "\n" + tail
    }
}

public enum Chart {
    public static func read(_ t: Triple) -> Reading {
        let ye = Element.of(t.y), me = Element.of(t.m)
        let a = Num.r12(t.y + t.d), b = Num.r12(t.m + t.d)
        if ye == me { return Reading(verdict: .neutral, result: t.d, cause: Num.r12(a + b), relation: .same) }
        if ye.generates == me { return Reading(verdict: .good, result: b, cause: a, relation: .yearGenerates) }
        if me.generates == ye { return Reading(verdict: .good, result: a, cause: b, relation: .monthGenerates) }
        if ye.overcomes == me { return Reading(verdict: .bad, result: b, cause: a, relation: .yearOvercomes) }
        return Reading(verdict: .bad, result: a, cause: b, relation: .monthOvercomes)
    }

    /// 十二列：第一列為 start 宮、三柱為 first，之後宮位倒序、三柱各加一。
    public static func rows(start: Int, first: Triple) -> [Row] {
        (0..<12).map { i in
            let t = first.shifted(i)
            return Row(index: i, palace: Num.r12(start - i), triple: t, reading: read(t))
        }
    }

    /// 本命／合盤樣式：由靈數宮起，第一列三柱各加一。
    public static func natalStyle(_ base: Triple) -> [Row] {
        rows(start: base.lifeNumber, first: base.shifted(1))
    }
}

// MARK: - 命主

public struct BirthDate: Hashable, Codable {
    public var year: Int, month: Int, day: Int
    public init(year: Int, month: Int, day: Int) { self.year = year; self.month = month; self.day = day }
    public var text: String { "\(year)年\(month)月\(day)日" }
}

public struct LuckPeriod: Hashable, Identifiable {
    public let start: Int
    public let end: Int
    public let row: Row
    public var id: Int { start }
    public var span: String { "\(start)–\(end)" }
    public func contains(_ y: Int) -> Bool { y >= start && y <= end }
}

public struct Composite {
    public let base: Triple
    public let lifeNumber: Int
    public let rows: [Row]
}

public struct Destiny {
    public let birth: BirthDate
    public let base: Triple
    public let lifeNumber: Int
    public let natal: [Row]

    public init(_ b: BirthDate) {
        birth = b
        base = Triple(Num.reduce9(Num.digitSum(b.year)), Num.reduce9(Num.digitSum(b.month)), Num.reduce9(Num.digitSum(b.day)))
        lifeNumber = base.lifeNumber
        natal = Chart.natalStyle(base)
    }

    public func row(palace p: Int) -> Row { natal.first { $0.palace == Num.r12(p) }! }

    // MARK: 流年：本命第一列 = 2017 年，每十二年一輪。
    public func annualIndex(_ y: Int) -> Int { Num.mod(y - 2017, 12) }
    public func annual(_ y: Int) -> Row { natal[annualIndex(y)] }
    /// 本命第 k 列在「包含 y 年的那一輪」中的年份。
    public func year(ofRow k: Int, near y: Int) -> Int { y - annualIndex(y) + k }

    // MARK: 大運：出生年落在九宮「靈數的下一格」，走到第九格為止；之後每九年一運。
    var firstLuckEnd: Int { birth.year + (8 - Num.mod(lifeNumber, 9)) }

    public func luckPeriod(for y: Int) -> LuckPeriod {
        if y <= firstLuckEnd { return LuckPeriod(start: birth.year, end: firstLuckEnd, row: annual(birth.year)) }
        let s = firstLuckEnd + 1 + ((y - firstLuckEnd - 1) / 9) * 9
        return LuckPeriod(start: s, end: s + 8, row: annual(s))
    }

    public func luckPeriods(count: Int = 11) -> [LuckPeriod] {
        var list = [luckPeriod(for: birth.year)]
        while list.count < count { list.append(luckPeriod(for: list.last!.end + 1)) }
        return list
    }

    // MARK: 流月：大運三柱 + 流年三柱，由「流年宮 − 1」起排，第一列即 1 月。
    public func monthChart(_ y: Int) -> [Row] {
        let yr = annual(y)
        return Chart.rows(start: Num.r12(yr.palace - 1), first: luckPeriod(for: y).row.triple + yr.triple)
    }
    public func month(_ m: Int, of y: Int) -> Row { monthChart(y)[Num.r12(m) - 1] }

    // MARK: 日運
    /// 白天（十二進制）
    public func dayPalace(month m: Int, day d: Int) -> Int {
        Num.r12(lifeNumber + Num.r12(lifeNumber + m) + Num.digitSum(m) + Num.digitSum(d))
    }
    /// 晚上（九進制）
    public func nightPalace(month m: Int, day d: Int) -> Int {
        Num.r9(lifeNumber + Num.digitSum(m) + Num.digitSum(d))
    }

    // MARK: 引動
    /// 某宮引動的本命列：本命中果或因落在此宮的列。
    public func triggered(by palace: Int) -> [Row] {
        natal.filter { $0.reading.result == palace || $0.reading.cause == palace }
    }

    // MARK: 合盤
    public func composite(with other: Destiny) -> Composite {
        let t = base + other.base
        return Composite(base: t, lifeNumber: t.lifeNumber, rows: Chart.natalStyle(t))
    }
}
