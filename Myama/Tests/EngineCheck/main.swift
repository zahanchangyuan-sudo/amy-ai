import Foundation

// 跑 NineTwelve 原本的全部引擎測試（原始文件的每一個範例）：
// swiftc -D LOCALE_ALL HollowFate/Engine/*.swift Tests/EngineCheck/*.swift -o enginecheck && ./enginecheck

let suite = EngineTests()
let tests: [(String, (EngineTests) -> Void)] = [
    ("testLifeDigitReduction", { $0.testLifeDigitReduction() }),
    ("testNatalTripleAndLifeNumber", { $0.testNatalTripleAndLifeNumber() }),
    ("testRadixReduction", { $0.testRadixReduction() }),
    ("testPalaceElements", { $0.testPalaceElements() }),
    ("testNatalChart", { $0.testNatalChart() }),
    ("testWorkedReadings", { $0.testWorkedReadings() }),
    ("testYearlyFortune", { $0.testYearlyFortune() }),
    ("testFixedAnchorAlsoMatchesDocument", { $0.testFixedAnchorAlsoMatchesDocument() }),
    ("testLuckPeriods", { $0.testLuckPeriods() }),
    ("testLuckAspects", { $0.testLuckAspects() }),
    ("testTriggers", { $0.testTriggers() }),
    ("testNamePalaces", { $0.testNamePalaces() }),
    ("testBriefNeverRepeatsShortName", { $0.testBriefNeverRepeatsShortName() }),
    ("testDayFortune", { $0.testDayFortune() }),
    ("testDayFortuneLifeNumberSeven", { $0.testDayFortuneLifeNumberSeven() }),
    ("testMonthChart2026", { $0.testMonthChart2026() }),
    ("testSynastry", { $0.testSynastry() }),
    ("testEnneagram", { $0.testEnneagram() }),
    ("testAllReadingsInRange", { $0.testAllReadingsInRange() }),
    ("testChartsAreWellFormedForManyBirthdays", { $0.testChartsAreWellFormedForManyBirthdays() }),
    ("testPeriodicityAndContinuity", { $0.testPeriodicityAndContinuity() }),
]

for (name, run) in tests {
    let before = xctFailures
    run(suite)
    print(xctFailures == before ? "  ok  \(name)" : "FAIL  \(name)")
}

print("\n\(tests.count) tests, \(xctChecks) checks, \(xctFailures) failures")
exit(xctFailures == 0 ? 0 : 1)

