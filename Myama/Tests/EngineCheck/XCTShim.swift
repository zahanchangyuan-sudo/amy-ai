import Foundation

// 讓 NineTwelve 的 XCTest 測試原封不動地用 swiftc 跑（CI 不需要 Xcode 測試目標）。

var xctFailures = 0
var xctChecks = 0

class XCTestCase {
    required init() {}
}

private func fail(_ msg: String, _ file: StaticString, _ line: UInt) {
    xctFailures += 1
    print("FAIL \(file):\(line) \(msg)")
}

func XCTAssertEqual<T: Equatable>(_ a: @autoclosure () -> T, _ b: @autoclosure () -> T,
                                  _ message: @autoclosure () -> String = "",
                                  file: StaticString = #filePath, line: UInt = #line) {
    xctChecks += 1
    let x = a(), y = b()
    if x != y { fail("\(x) != \(y) \(message())", file, line) }
}

func XCTAssertTrue(_ v: @autoclosure () -> Bool, _ message: @autoclosure () -> String = "",
                   file: StaticString = #filePath, line: UInt = #line) {
    xctChecks += 1
    if !v() { fail("expected true \(message())", file, line) }
}

func XCTAssertFalse(_ v: @autoclosure () -> Bool, _ message: @autoclosure () -> String = "",
                    file: StaticString = #filePath, line: UInt = #line) {
    xctChecks += 1
    if v() { fail("expected false \(message())", file, line) }
}

func XCTAssertGreaterThan<T: Comparable>(_ a: @autoclosure () -> T, _ b: @autoclosure () -> T,
                                         _ message: @autoclosure () -> String = "",
                                         file: StaticString = #filePath, line: UInt = #line) {
    xctChecks += 1
    let x = a(), y = b()
    if !(x > y) { fail("\(x) <= \(y) \(message())", file, line) }
}

