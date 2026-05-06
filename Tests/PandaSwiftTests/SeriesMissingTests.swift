import XCTest
@testable import PandaSwift

final class SeriesMissingTests: XCTestCase {

    func testIsnaDouble() {
        let s = Series([1.0, Double.nan, 3.0, Double.nan])
        let na = s.isna()
        XCTAssertEqual(na.values, [false, true, false, true])
    }

    func testIsnaString() {
        let s = Series(["a", "", "b", ""])
        let na = s.isna()
        XCTAssertEqual(na.values, [false, true, false, true])
    }

    func testIsnaInt() {
        let s = Series([1, 2, 3])
        let na = s.isna()
        XCTAssertEqual(na.values, [false, false, false])
    }

    func testDropnaDouble() {
        let s = Series([1.0, Double.nan, 3.0, Double.nan])
        let clean = s.dropna()
        XCTAssertEqual(clean.values, [1.0, 3.0])
        XCTAssertEqual(clean.count, 2)
    }

    func testDropnaString() {
        let s = Series(["a", "", "b", ""])
        let clean = s.dropna()
        XCTAssertEqual(clean.values, ["a", "b"])
    }

    func testFillnaDouble() {
        let s = Series([1.0, Double.nan, 3.0])
        let filled = s.fillna(0.0)
        XCTAssertEqual(filled.values, [1.0, 0.0, 3.0])
    }

    func testFillnaString() {
        let s = Series(["a", "", "b"])
        let filled = s.fillna("NA")
        XCTAssertEqual(filled.values, ["a", "NA", "b"])
    }

    func testIsnaPreservesName() {
        let s = Series([1.0, Double.nan], name: "test")
        let na = s.isna()
        XCTAssertEqual(na.name, "test")
    }
}
