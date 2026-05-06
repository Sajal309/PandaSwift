import XCTest
@testable import PandaSwift

final class SeriesDuplicatesTests: XCTestCase {

    func testUnique() {
        let s = Series([1, 3, 1, 2, 3, 2])
        let uniq = s.unique()
        XCTAssertEqual(uniq, [1, 3, 2])
    }

    func testUniqueAllDistinct() {
        let s = Series([1, 2, 3])
        XCTAssertEqual(s.unique(), [1, 2, 3])
    }

    func testNunique() {
        let s = Series(["a", "b", "a", "c", "b"])
        XCTAssertEqual(s.nunique(), 3)
    }

    func testNuniqueSingle() {
        let s = Series([1, 1, 1])
        XCTAssertEqual(s.nunique(), 1)
    }

    func testDropDuplicates() {
        let s = Series(["a", "b", "a", "c", "b"])
        let deduped = s.dropDuplicates()
        XCTAssertEqual(deduped.values, ["a", "b", "c"])
    }

    func testDropDuplicatesPreservesIndex() {
        let s = Series([10, 20, 10], index: ["x", "y", "z"])
        let deduped = s.dropDuplicates()
        XCTAssertEqual(deduped.values, [10, 20])
        XCTAssertEqual(deduped.index.labels, ["x", "y"])
    }

    func testDropDuplicatesEmpty() {
        let s = Series<Int>([])
        let deduped = s.dropDuplicates()
        XCTAssertEqual(deduped.count, 0)
    }
}
