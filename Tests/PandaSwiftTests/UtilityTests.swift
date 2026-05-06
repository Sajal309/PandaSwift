import XCTest
@testable import PandaSwift

final class UtilityTests: XCTestCase {

    func testCumsum() {
        let s = Series([1, 2, 3, 4])
        XCTAssertEqual(s.cumsum().values, [1, 3, 6, 10])
    }

    func testCummax() {
        let s = Series([3, 1, 4, 2, 5])
        XCTAssertEqual(s.cummax().values, [3, 3, 4, 4, 5])
    }

    func testCummin() {
        let s = Series([5, 3, 6, 2, 4])
        XCTAssertEqual(s.cummin().values, [5, 3, 3, 2, 2])
    }

    func testExpandingMean() {
        let s = Series([1.0, 2.0, 3.0, 4.0])
        let em = s.expanding().mean()
        XCTAssertEqual(em.values, [1.0, 1.5, 2.0, 2.5])
    }

    func testExpandingSum() {
        let s = Series([1.0, 2.0, 3.0])
        let es = s.expanding().sum()
        XCTAssertEqual(es.values, [1.0, 3.0, 6.0])
    }

    func testExpandingMin() {
        let s = Series([3.0, 1.0, 4.0, 2.0])
        XCTAssertEqual(s.expanding().min().values, [3.0, 1.0, 1.0, 1.0])
    }

    func testExpandingMax() {
        let s = Series([1.0, 3.0, 2.0, 5.0])
        XCTAssertEqual(s.expanding().max().values, [1.0, 3.0, 3.0, 5.0])
    }

    func testEwma() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let ewma = s.ewma(span: 3, adjust: false)
        XCTAssertEqual(ewma.count, 5)
    }

    func testRank() {
        let s = Series([40, 10, 30, 20])
        let r = s.rank()
        XCTAssertEqual(r.values, [4.0, 1.0, 3.0, 2.0])
    }

    func testNlargest() {
        let s = Series([10, 50, 30, 40, 20])
        XCTAssertEqual(s.nlargest(3).values, [50, 40, 30])
    }

    func testNsmallest() {
        let s = Series([10, 50, 30, 40, 20])
        XCTAssertEqual(s.nsmallest(2).values, [10, 20])
    }

    func testMapValues() {
        let s = Series([1, 2, 3])
        let doubled = s.mapValues { $0 * 2 }
        XCTAssertEqual(doubled.values, [2, 4, 6])
    }

    func testFilterValues() {
        let s = Series([1, 2, 3, 4, 5])
        let even = s.filterValues { $0 % 2 == 0 }
        XCTAssertEqual(even.values, [2, 4])
    }
}
