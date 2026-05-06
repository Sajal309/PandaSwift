import XCTest
@testable import PandaSwift

final class DataFrameOperationsTests: XCTestCase {

    func makeSampleDF() -> DataFrame {
        DataFrame([
            "name": AnySeries(Series(["Alice", "Bob", "Charlie", "Diana", "Eve"])),
            "age": AnySeries(Series([25, 30, 35, 28, 32])),
            "score": AnySeries(Series([95.5, 87.0, 91.2, 88.5, 93.0])),
            "active": AnySeries(Series([true, true, false, true, false])),
        ])
    }

    func testBooleanMasking() {
        let df = makeSampleDF()
        let mask = Series([true, false, true, false, true])
        let filtered = df[mask]
        XCTAssertEqual(filtered.rowCount, 3)
        let row0 = filtered[row: 0]
        XCTAssertEqual(row0["name"]?.stringValue, "Alice")
        let row1 = filtered[row: 1]
        XCTAssertEqual(row1["name"]?.stringValue, "Charlie")
    }

    func testBooleanMaskingFromComparison() {
        let df = makeSampleDF()
        let ages: Series<Int> = df["age"]!.cast()!
        let mask = ages > 28
        let filtered = df[mask]
        XCTAssertEqual(filtered.rowCount, 3)
        let col: Series<String> = filtered["name"]!.cast()!
        XCTAssertTrue(col.values.contains("Bob"))
        XCTAssertTrue(col.values.contains("Charlie"))
        XCTAssertTrue(col.values.contains("Eve"))
    }

    func testBooleanMaskingEmpty() {
        let df = makeSampleDF()
        let mask = Series([false, false, false, false, false])
        let filtered = df[mask]
        XCTAssertEqual(filtered.rowCount, 0)
        XCTAssertEqual(filtered.colCount, 4)
    }

    func testSortValuesByIntColumn() {
        let df = makeSampleDF()
        let sorted = df.sortValues(by: "age", ascending: true)
        let ages: Series<Int> = sorted["age"]!.cast()!
        XCTAssertEqual(ages.values, [25, 28, 30, 32, 35])

        let row0 = sorted[row: 0]
        XCTAssertEqual(row0["name"]?.stringValue, "Alice")
        let row4 = sorted[row: 4]
        XCTAssertEqual(row4["name"]?.stringValue, "Charlie")
    }

    func testSortValuesByIntDescending() {
        let df = makeSampleDF()
        let sorted = df.sortValues(by: "age", ascending: false)
        let ages: Series<Int> = sorted["age"]!.cast()!
        XCTAssertEqual(ages.values, [35, 32, 30, 28, 25])
    }

    func testSortValuesByDoubleColumn() {
        let df = makeSampleDF()
        let sorted = df.sortValues(by: "score", ascending: true)
        let scores: Series<Double> = sorted["score"]!.cast()!
        XCTAssertEqual(scores.values, [87.0, 88.5, 91.2, 93.0, 95.5])
    }

    func testSortValuesByStringColumn() {
        let df = makeSampleDF()
        let sorted = df.sortValues(by: "name", ascending: true)
        let names: Series<String> = sorted["name"]!.cast()!
        XCTAssertEqual(names.values, ["Alice", "Bob", "Charlie", "Diana", "Eve"])
    }

    func testSortValuesByBoolColumn() {
        let df = makeSampleDF()
        let sorted = df.sortValues(by: "active", ascending: true)
        let first = sorted[row: 0]
        XCTAssertEqual(first["active"]?.boolValue, false)
    }

    func testDataFrameDescribe() {
        let df = makeSampleDF()
        let desc = df.describe()
        XCTAssertNotNil(desc)
        XCTAssertEqual(desc!.colCount, 2)
        XCTAssertTrue(desc!.columnNames.contains("age"))
        XCTAssertTrue(desc!.columnNames.contains("score"))
        XCTAssertEqual(desc!.rowCount, 8)
    }

    func testDataFrameDescribeNoNumeric() {
        let df = DataFrame([
            "name": AnySeries(Series(["a", "b"]))
        ])
        XCTAssertNil(df.describe())
    }

    func testSortValuesPreservesAllColumns() {
        let df = makeSampleDF()
        let sorted = df.sortValues(by: "age")
        XCTAssertEqual(sorted.colCount, df.colCount)
        XCTAssertEqual(sorted.rowCount, df.rowCount)
        let row0 = sorted[row: 0]
        XCTAssertTrue(row0.keys.contains("name"))
        XCTAssertTrue(row0.keys.contains("age"))
        XCTAssertTrue(row0.keys.contains("score"))
        XCTAssertTrue(row0.keys.contains("active"))
    }
}
