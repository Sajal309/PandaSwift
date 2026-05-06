import XCTest
@testable import PandaSwift

final class SeriesTests: XCTestCase {

    func testCreateWithDefaultIndex() {
        let s = Series([10, 20, 30], name: "nums")
        XCTAssertEqual(s.count, 3)
        XCTAssertEqual(s.name, "nums")
        XCTAssertEqual(s.dtype, .int64(nullable: false))
        XCTAssertEqual(s.values, [10, 20, 30])
        XCTAssertEqual(s.index.labels, ["0", "1", "2"])
    }

    func testCreateWithExplicitIndex() {
        let s = Series([1.0, 2.0, 3.0], index: ["a", "b", "c"], name: "vals")
        XCTAssertEqual(s.count, 3)
        XCTAssertEqual(s.dtype, .float64(nullable: false))
        XCTAssertEqual(s.index.labels, ["a", "b", "c"])
    }

    func testSubscriptByPosition() {
        var s = Series([10, 20, 30])
        XCTAssertEqual(s[0], 10)
        XCTAssertEqual(s[2], 30)
        s[1] = 99
        XCTAssertEqual(s[1], 99)
    }

    func testSubscriptByLabel() {
        let s = Series([10, 20, 30], index: ["a", "b", "c"])
        XCTAssertEqual(s["a"], 10)
        XCTAssertEqual(s["c"], 30)
        XCTAssertNil(s["nonexistent"])
    }

    func testSubscriptByRange() {
        let s = Series([10, 20, 30, 40, 50], name: "x")
        let sliced = s[1..<4]
        XCTAssertEqual(sliced.values, [20, 30, 40])
        XCTAssertEqual(sliced.count, 3)
        XCTAssertEqual(sliced.name, "x")
    }

    func testHead() {
        let s = Series([1, 2, 3, 4, 5, 6, 7])
        XCTAssertEqual(s.head(3).values, [1, 2, 3])
        XCTAssertEqual(s.head(10).values, [1, 2, 3, 4, 5, 6, 7])
        XCTAssertEqual(s.head().values, [1, 2, 3, 4, 5])
    }

    func testTail() {
        let s = Series([1, 2, 3, 4, 5, 6, 7])
        XCTAssertEqual(s.tail(3).values, [5, 6, 7])
        XCTAssertEqual(s.tail(10).values, [1, 2, 3, 4, 5, 6, 7])
        XCTAssertEqual(s.tail().values, [3, 4, 5, 6, 7])
    }

    func testEmpty() {
        let s = Series<Int>([])
        XCTAssertEqual(s.count, 0)
        XCTAssertEqual(s.head().count, 0)
        XCTAssertEqual(s.tail().count, 0)
        XCTAssertEqual(s[0..<0].count, 0)
    }

    func testStringSeries() {
        let s = Series(["hello", "world"], name: "greeting")
        XCTAssertEqual(s.dtype, .string(nullable: false))
        XCTAssertEqual(s[0], "hello")
    }

    func testBoolSeries() {
        let s = Series([true, false, true])
        XCTAssertEqual(s.dtype, .bool(nullable: false))
        XCTAssertEqual(s[0], true)
    }

    func testEquatable() {
        let a = Series([1, 2, 3])
        let b = Series([1, 2, 3])
        let c = Series([1, 2, 4])
        XCTAssertEqual(a, b)
        XCTAssertNotEqual(a, c)
    }
}
