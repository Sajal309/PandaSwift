import XCTest
@testable import PandaSwift

final class PivotTests: XCTestCase {

    func testPivotTable() {
        let df = DataFrame([
            "name": AnySeries(Series(["Alice", "Bob", "Alice", "Bob", "Alice"])),
            "category": AnySeries(Series(["A", "A", "B", "B", "A"])),
            "score": AnySeries(Series([95.0, 87.0, 88.0, 91.0, 93.0])),
        ])

        let pivot = df.pivotTable(values: "score", index: "name", columns: "category", aggFunc: .mean)!
        XCTAssertEqual(pivot.shape.rows, 2)
        XCTAssertTrue(pivot.columnNames.contains("name"))
        XCTAssertTrue(pivot.columnNames.contains("A"))
        XCTAssertTrue(pivot.columnNames.contains("B"))

        let aCol: Series<Double>? = pivot["A"]?.cast()
        let bCol: Series<Double>? = pivot["B"]?.cast()
        let aVals = aCol!.values
        let bVals = bCol!.values
        XCTAssertTrue(aVals.contains(94.0) || aVals.contains(87.0))
        XCTAssertTrue(bVals.contains(88.0) || bVals.contains(91.0))
    }

    func testPivotSum() {
        let df = DataFrame([
            "x": AnySeries(Series(["a", "a", "b"])),
            "y": AnySeries(Series(["p", "q", "p"])),
            "z": AnySeries(Series([10.0, 20.0, 30.0])),
        ])
        let pivot = df.pivotTable(values: "z", index: "x", columns: "y", aggFunc: .sum)!
        XCTAssertEqual(pivot.shape.rows, 2)
    }

    func testPivotNilOnMissingColumn() {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2])),
        ])
        XCTAssertNil(df.pivotTable(values: "a", index: "b", columns: "c"))
    }
}
