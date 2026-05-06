import XCTest
@testable import PandaSwift

final class ConcatTests: XCTestCase {

    func testConcatRows() {
        let a = DataFrame([
            "name": AnySeries(Series(["A", "B"])),
            "val": AnySeries(Series([1, 2])),
        ])
        let b = DataFrame([
            "name": AnySeries(Series(["C", "D"])),
            "val": AnySeries(Series([3, 4])),
        ])
        let result = DataFrame.concat([a, b])
        XCTAssertEqual(result.shape.rows, 4)
        XCTAssertEqual(result.shape.cols, 2)
        let vals: Series<Int>? = result["val"]?.cast()
        XCTAssertEqual(vals?.values, [1, 2, 3, 4])
    }

    func testConcatRowsMissingColumns() {
        let a = DataFrame([
            "x": AnySeries(Series([1, 2])),
        ])
        let b = DataFrame([
            "y": AnySeries(Series([3, 4])),
        ])
        let result = DataFrame.concat([a, b])
        XCTAssertEqual(result.shape.rows, 4)
        XCTAssertTrue(result.columnNames.contains("x"))
        XCTAssertTrue(result.columnNames.contains("y"))
    }

    func testConcatColumns() {
        let a = DataFrame([
            "x": AnySeries(Series([1, 2])),
        ])
        let b = DataFrame([
            "y": AnySeries(Series([3, 4])),
        ])
        let result = DataFrame.concat([a, b], axis: .columns)
        XCTAssertEqual(result.shape.rows, 2)
        XCTAssertEqual(result.shape.cols, 2)
    }

    func testConcatSingle() {
        let a = DataFrame([
            "x": AnySeries(Series([1, 2])),
        ])
        let result = DataFrame.concat([a])
        XCTAssertEqual(result.shape.rows, 2)
        XCTAssertEqual(result.shape.cols, 1)
    }

    func testConcatEmpty() {
        let result = DataFrame.concat([])
        XCTAssertEqual(result.shape.rows, 0)
        XCTAssertEqual(result.shape.cols, 0)
    }
}
