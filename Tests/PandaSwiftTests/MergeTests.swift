import XCTest
@testable import PandaSwift

final class MergeTests: XCTestCase {

    func makeLeft() -> DataFrame {
        DataFrame([
            "id": AnySeries(Series([1, 2, 3, 4])),
            "name": AnySeries(Series(["Alice", "Bob", "Charlie", "Diana"])),
        ])
    }

    func makeRight() -> DataFrame {
        DataFrame([
            "id": AnySeries(Series([1, 2, 3, 5])),
            "score": AnySeries(Series([95.0, 87.0, 91.0, 99.0])),
        ])
    }

    func testInnerJoin() {
        let result = makeLeft().merge(makeRight(), on: "id", how: .inner)!
        XCTAssertEqual(result.shape.rows, 3)
        XCTAssertEqual(result.shape.cols, 3)
    }

    func testLeftJoin() {
        let result = makeLeft().merge(makeRight(), on: "id", how: .left)!
        XCTAssertEqual(result.shape.rows, 4)
    }

    func testRightJoin() {
        let result = makeLeft().merge(makeRight(), on: "id", how: .right)!
        XCTAssertEqual(result.shape.rows, 4)
    }

    func testOuterJoin() {
        let result = makeLeft().merge(makeRight(), on: "id", how: .outer)!
        XCTAssertEqual(result.shape.rows, 5)
    }

    func testInnerJoinValues() {
        let result = makeLeft().merge(makeRight(), on: "id", how: .inner)!
        let names: Series<String>? = result["name"]?.cast()
        XCTAssertEqual(names?.values.sorted(), ["Alice", "Bob", "Charlie"])
    }

    func testLeftJoinNulls() {
        let left = makeLeft()
        let right = makeRight()
        let result = left.merge(right, on: "id", how: .left)!
        let scores: Series<Double>? = result["score"]?.castOrFill(Double.nan)
        let last = scores!.values[3]
        XCTAssertTrue(last.isNaN)
    }

    func testSuffixesOnDuplicateColumns() {
        let left = DataFrame([
            "id": AnySeries(Series([1, 2])),
            "val": AnySeries(Series([10, 20])),
        ])
        let right = DataFrame([
            "id": AnySeries(Series([1, 2])),
            "val": AnySeries(Series([100, 200])),
        ])
        let result = left.merge(right, on: "id", suffixes: ("_L", "_R"))!
        XCTAssertTrue(result.columnNames.contains("val_L"))
        XCTAssertTrue(result.columnNames.contains("val_R"))
    }
}
