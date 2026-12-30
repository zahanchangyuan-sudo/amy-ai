import XCTest
@testable import JiugongCore

final class EngineTests: XCTestCase {
    let me = Destiny(BirthDate(year: 2006, month: 1, day: 14))

    func testBase() {
        XCTAssertEqual(me.base, Triple(8, 1, 5))
        XCTAssertEqual(me.lifeNumber, 5)
        let other = Destiny(BirthDate(year: 1996, month: 12, day: 19))
        XCTAssertEqual(other.base, Triple(7, 3, 1))
    }

    func testNatal() {
        XCTAssertEqual(me.natal.map(\.text), [
            "5宮 壞3因8", "4宮 壞10因5", "3宮 壞12因7", "2宮 好2因9", "1宮 壞11因4", "12宮 正11因7",
            "11宮 壞8因3", "10宮 好10因5", "9宮 好12因7", "8宮 壞9因2", "7宮 壞4因11", "6宮 正5因7",
        ])
        XCTAssertEqual(me.natal[0].triple, Triple(9, 2, 6))
    }

    func testAnnual() {
        XCTAssertEqual(me.annual(2017).text, "5宮 壞3因8")
        XCTAssertEqual(me.annual(2028).text, "6宮 正5因7")
        XCTAssertEqual(me.annual(2029).text, "5宮 壞3因8")
        XCTAssertEqual(me.annual(2005).text, "5宮 壞3因8")
        XCTAssertEqual(me.annual(2035).text, me.annual(2023).text)
        XCTAssertEqual(me.annual(2026).text, "8宮 壞9因2")
    }

    func testLuck() {
        let p = me.luckPeriods(count: 4)
        XCTAssertEqual(p.map(\.span), ["2006–2009", "2010–2018", "2019–2027", "2028–2036"])
        XCTAssertEqual(p.map(\.row.text), ["4宮 壞10因5", "12宮 正11因7", "3宮 壞12因7", "6宮 正5因7"])
        XCTAssertEqual(me.luckPeriod(for: 2026).span, "2019–2027")
    }

    func testMonth() {
        XCTAssertEqual(me.monthChart(2026).map(\.text), [
            "7宮 壞4因2", "6宮 正12因10", "5宮 壞8因6", "4宮 壞10因8", "3宮 壞12因10", "2宮 好2因12",
            "1宮 壞4因2", "12宮 壞4因6", "11宮 好6因8", "10宮 壞8因10", "9宮 壞10因12", "8宮 好2因12",
        ])
        XCTAssertEqual(me.month(1, of: 2026).triple, Triple(5, 3, 11))
    }

    func testDay() {
        XCTAssertEqual(me.dayPalace(month: 8, day: 17), 10)
        XCTAssertEqual(me.nightPalace(month: 8, day: 17), 3)
        // 靈數 7 的人（2006-01-16 → 8；1；7 → 7）在 3 月 4 日
        let seven = Destiny(BirthDate(year: 2006, month: 1, day: 16))
        XCTAssertEqual(seven.lifeNumber, 7)
        XCTAssertEqual(seven.dayPalace(month: 3, day: 4), 12)
        XCTAssertEqual(seven.nightPalace(month: 3, day: 4), 5)
    }

    func testComposite() {
        let c = me.composite(with: Destiny(BirthDate(year: 2007, month: 1, day: 23)))
        XCTAssertEqual(c.base, Triple(5, 2, 10))
        XCTAssertEqual(c.lifeNumber, 8)
        XCTAssertEqual(c.rows.map(\.text), [
            "8宮 正11因7", "7宮 好4因7", "6宮 正1因3", "5宮 好11因8", "4宮 好10因1", "3宮 好3因12",
            "2宮 正5因7", "1宮 好4因7", "12宮 好9因6", "11宮 好8因11", "10宮 壞10因1", "9宮 壞12因3",
        ])
    }

    func testEveryLifeNumberLuckStartsAtBirth() {
        for y in 1950...2030 {
            let d = Destiny(BirthDate(year: y, month: 3, day: 7))
            let p = d.luckPeriods(count: 3)
            XCTAssertEqual(p[0].start, y)
            XCTAssertTrue(p[0].end - p[0].start <= 8)
            XCTAssertEqual(p[1].start, p[0].end + 1)
            XCTAssertEqual(p[1].end - p[1].start, 8)
            XCTAssertFalse(Lore.explain(d.natal[0]).isEmpty)
        }
    }
}
