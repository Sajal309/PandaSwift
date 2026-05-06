import XCTest
@testable import PandaSwift

final class DataFrameTests: XCTestCase {

    func makeSampleDF() -> DataFrame {
        DataFrame([
            "name": AnySeries(Series(["Alice", "Bob", "Charlie", "Diana"])),
            "age": AnySeries(Series([25, 30, 35, 28])),
            "score": AnySeries(Series([95.5, 87.0, 91.2, 88.5])),
            "active": AnySeries(Series([true, true, false, true])),
        ])
    }

    func testCreateAndShape() {
        let df = makeSampleDF()
        XCTAssertEqual(df.rowCount, 4)
        XCTAssertEqual(df.colCount, 4)
        XCTAssertEqual(df.shape.rows, 4)
        XCTAssertEqual(df.shape.cols, 4)
        XCTAssertEqual(Set(df.columnNames), Set(["name", "age", "score", "active"]))
    }

    func testEmptyDataFrame() {
        let df = DataFrame()
        XCTAssertEqual(df.rowCount, 0)
        XCTAssertEqual(df.colCount, 0)
        XCTAssertEqual(df.shape.rows, 0)
        XCTAssertEqual(df.shape.cols, 0)
        XCTAssertEqual(df.columnNames, [])
    }

    func testColumnAccessByName() {
        let df = makeSampleDF()
        let col = df["age", as: Int.self]
        XCTAssertNotNil(col)
        XCTAssertEqual(col?.values, [25, 30, 35, 28])
        XCTAssertEqual(col?.count, 4)
    }

    func testColumnAccessByMultiName() {
        let df = makeSampleDF()
        let subset = df[["name", "score"]]
        XCTAssertEqual(subset.colCount, 2)
        XCTAssertEqual(subset.rowCount, 4)
        XCTAssertEqual(Set(subset.columnNames), Set(["name", "score"]))
    }

    func testRowAccessByPosition() {
        let df = makeSampleDF()
        let row = df[row: 1]
        XCTAssertEqual(row["name"]?.stringValue, "Bob")
        XCTAssertEqual(row["age"]?.intValue, 30)
        XCTAssertEqual(row["score"]?.doubleValue, 87.0)
    }

    func testHead() {
        let df = makeSampleDF()
        let h = df.head(2)
        XCTAssertEqual(h.rowCount, 2)
        XCTAssertEqual(h.colCount, 4)
        XCTAssertEqual(h[row: 0]["name"]?.stringValue, "Alice")
        XCTAssertEqual(h[row: 1]["name"]?.stringValue, "Bob")
    }

    func testTail() {
        let df = makeSampleDF()
        let t = df.tail(2)
        XCTAssertEqual(t.rowCount, 2)
        XCTAssertEqual(t[row: 0]["name"]?.stringValue, "Charlie")
        XCTAssertEqual(t[row: 1]["name"]?.stringValue, "Diana")
    }

    func testHeadDefault() {
        let df = makeSampleDF()
        XCTAssertEqual(df.head().rowCount, 4)
        XCTAssertEqual(df.head(10).rowCount, 4)
    }

    func testAddColumn() {
        var df = makeSampleDF()
        let dept = Series(["Eng", "Sales", "Eng", "HR"], name: "dept")
        df.addColumn("dept", series: AnySeries(dept))
        XCTAssertEqual(df.colCount, 5)
        XCTAssertEqual(df.columnNames.last, "dept")
        let col = df["dept", as: String.self]
        XCTAssertEqual(col?.values, ["Eng", "Sales", "Eng", "HR"])
    }

    func testStringColumnType() {
        let df = makeSampleDF()
        let col = df["name"]!
        XCTAssertEqual(col.dtype, .string(nullable: false))
        XCTAssertEqual(col.count, 4)
    }

    func testPrettyPrintNonEmpty() {
        let df = makeSampleDF()
        let output = df.prettyPrint()
        XCTAssertTrue(output.contains("name"))
        XCTAssertTrue(output.contains("age"))
        XCTAssertTrue(output.contains("Alice"))
        XCTAssertTrue(output.contains("[4 rows x 4 columns]"))
    }

    func testPrettyPrintEmpty() {
        let df = DataFrame()
        XCTAssertEqual(df.prettyPrint(), "Empty DataFrame")
    }

    func testColumnSubscriptNonexistent() {
        let df = makeSampleDF()
        XCTAssertNil(df["nonexistent"])
    }
}
