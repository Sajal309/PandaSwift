import XCTest
@testable import PandaSwift

final class SeriesCastTests: XCTestCase {

    func testIntToDouble() {
        let s = Series([1, 2, 3])
        let cast: Series<Double>? = s.astype(Double.self)
        XCTAssertNotNil(cast)
        XCTAssertEqual(cast?.values, [1.0, 2.0, 3.0])
        XCTAssertEqual(cast?.dtype, .float64(nullable: false))
    }

    func testDoubleToInt() {
        let s = Series([1.0, 2.0, 3.0])
        let cast: Series<Int>? = s.astype(Int.self)
        XCTAssertNotNil(cast)
        XCTAssertEqual(cast?.values, [1, 2, 3])
        XCTAssertEqual(cast?.dtype, .int64(nullable: false))
    }

    func testIntToString() {
        let s = Series([1, 2, 3])
        let cast: Series<String>? = s.astype(String.self)
        XCTAssertNotNil(cast)
        XCTAssertEqual(cast?.values, ["1", "2", "3"])
        XCTAssertEqual(cast?.dtype, .string(nullable: false))
    }

    func testStringToDouble() {
        let s = Series(["1.5", "2.5", "3.5"])
        let cast: Series<Double>? = s.astype(Double.self)
        XCTAssertNotNil(cast)
        XCTAssertEqual(cast?.values, [1.5, 2.5, 3.5])
    }

    func testDoubleToString() {
        let s = Series([1.5, 2.5])
        let cast: Series<String>? = s.astype(String.self)
        XCTAssertNotNil(cast)
        XCTAssertEqual(cast?.values, ["1.5", "2.5"])
    }

    func testStringToInt() {
        let s = Series(["10", "20", "30"])
        let cast: Series<Int>? = s.astype(Int.self)
        XCTAssertNotNil(cast)
        XCTAssertEqual(cast?.values, [10, 20, 30])
    }

    func testPreservesIndex() {
        let s = Series([1, 2, 3], index: ["a", "b", "c"])
        let cast: Series<String>? = s.astype(String.self)
        XCTAssertEqual(cast?.index.labels, ["a", "b", "c"])
    }

    func testPreservesName() {
        let s = Series([1, 2], name: "test")
        let cast: Series<Double>? = s.astype(Double.self)
        XCTAssertEqual(cast?.name, "test")
    }
}
