import XCTest
@testable import PandaSwift

final class IOTests: XCTestCase {

    func testCSVRoundtrip() throws {
        let df = DataFrame([
            "name": AnySeries(Series(["Alice", "Bob", "Charlie"])),
            "age": AnySeries(Series([25, 30, 35])),
            "score": AnySeries(Series([95.5, 87.0, 91.2])),
        ])

        let csv = df.toCSVString()
        XCTAssertTrue(csv.contains("name"))
        XCTAssertTrue(csv.contains("Alice"))
        XCTAssertTrue(csv.contains("25"))

        let restored = try DataFrame.readCSVString(csv)
        XCTAssertEqual(restored.shape.rows, 3)
        XCTAssertEqual(restored.shape.cols, 3)

        let ages: Series<Int>? = restored["age"]?.cast()
        XCTAssertEqual(ages?.values, [25, 30, 35])
    }

    func testCSVNoHeader() throws {
        let csv = "1,2\n3,4\n5,6"
        var opts = CSVReadOptions(); opts.hasHeader = false
        let df = try DataFrame.readCSVString(csv, options: opts)
        XCTAssertEqual(df.shape.rows, 3)
        XCTAssertEqual(df.shape.cols, 2)
        XCTAssertEqual(Set(df.columnNames), Set(["col0", "col1"]))
    }

    func testCSVEmpty() throws {
        let df = try DataFrame.readCSVString("")
        XCTAssertEqual(df.shape.rows, 0)
        XCTAssertEqual(df.shape.cols, 0)
    }

    func testCSVTypeInference() throws {
        let csv = "int_col,float_col,str_col,bool_col\n1,1.5,hello,true\n2,2.5,world,false"
        let df = try DataFrame.readCSVString(csv)

        let ints: Series<Int>? = df["int_col"]?.cast()
        XCTAssertEqual(ints?.values, [1, 2])

        let floats: Series<Double>? = df["float_col"]?.cast()
        XCTAssertEqual(floats?.values, [1.5, 2.5])

        let str: Series<String>? = df["str_col"]?.cast()
        XCTAssertEqual(str?.values, ["hello", "world"])

        let bools: Series<Bool>? = df["bool_col"]?.cast()
        XCTAssertEqual(bools?.values, [true, false])
    }

    func testCSVWriteReadFile() throws {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2, 3])),
            "b": AnySeries(Series(["x", "y", "z"])),
        ])
        let path = "/tmp/pandaswift_test_csv.csv"
        try df.writeCSV(to: path)
        let read = try DataFrame.readCSV(from: path)
        XCTAssertEqual(read.shape.rows, 3)
        XCTAssertEqual(read.shape.cols, 2)
    }

    func testJSONRoundtrip() throws {
        let df = DataFrame([
            "name": AnySeries(Series(["Alice", "Bob"])),
            "age": AnySeries(Series([25, 30])),
            "score": AnySeries(Series([95.5, 87.0])),
        ])

        let data = try df.toJSONData()
        let restored = try DataFrame.readJSON(data)
        XCTAssertEqual(restored.shape.rows, 2)
        XCTAssertEqual(restored.shape.cols, 3)

        let names: Series<String>? = restored["name"]?.cast()
        XCTAssertEqual(names?.values, ["Alice", "Bob"])
    }

    func testJSONEmpty() throws {
        let data = "[]".data(using: .utf8)!
        let df = try DataFrame.readJSON(data)
        XCTAssertEqual(df.shape.rows, 0)
    }

    func testJSONWriteReadFile() throws {
        let df = DataFrame([
            "x": AnySeries(Series([1.0, 2.0, 3.0])),
            "y": AnySeries(Series(["a", "b", "c"])),
        ])
        let path = "/tmp/pandaswift_test.json"
        try df.writeJSON(to: path)
        let read = try DataFrame.readJSON(from: path)
        XCTAssertEqual(read.shape.rows, 3)
        XCTAssertEqual(read.shape.cols, 2)
    }

    func testCSVStringInit() throws {
        let csv = "col1\n10\n20\n30"
        let df = try DataFrame.readCSVString(csv)
        XCTAssertEqual(df.shape.rows, 3)
        let vals: Series<Int>? = df["col1"]?.cast()
        XCTAssertEqual(vals?.values, [10, 20, 30])
    }
}
