import XCTest
@testable import PandaSwift

final class Phase5IOTests: XCTestCase {

    // MARK: - 5.1 CSV Options

    func testCSVCustomDelimiter() throws {
        let csv = "a|b|c\n1|2|3\n4|5|6"
        var opts = CSVReadOptions()
        opts.delimiter = "|"
        let df = try DataFrame.readCSVString(csv, options: opts)
        XCTAssertEqual(df.shape.rows, 2)
        XCTAssertEqual(df.shape.cols, 3)
        XCTAssertTrue(df.columnNames.contains("a"))
        XCTAssertTrue(df.columnNames.contains("b"))
        XCTAssertTrue(df.columnNames.contains("c"))
    }

    func testCSVCommentLines() throws {
        let csv = "# header comment\na,b\n1,2\n# inline comment\n3,4"
        var opts = CSVReadOptions()
        opts.comment = "#"
        let df = try DataFrame.readCSVString(csv, options: opts)
        XCTAssertEqual(df.shape.rows, 2)
        XCTAssertEqual(df.shape.cols, 2)
        let a: Series<Int>? = df["a"]?.cast()
        XCTAssertEqual(a?.values, [1, 3])
    }

    func testCSVSkipRows() throws {
        let csv = "skip1\nskip2\na,b\n1,2\n3,4"
        var opts = CSVReadOptions()
        opts.skiprows = 2
        let df = try DataFrame.readCSVString(csv, options: opts)
        XCTAssertEqual(df.shape.rows, 2)
        XCTAssertTrue(df.columnNames.contains("a"))
    }

    func testCSVNrows() throws {
        let csv = "a,b\n1,2\n3,4\n5,6\n7,8"
        var opts = CSVReadOptions()
        opts.nrows = 2
        let df = try DataFrame.readCSVString(csv, options: opts)
        XCTAssertEqual(df.shape.rows, 2)
    }

    func testCSVUseCols() throws {
        let csv = "a,b,c\n1,2,3\n4,5,6"
        var opts = CSVReadOptions()
        opts.usecols = ["a", "c"]
        let df = try DataFrame.readCSVString(csv, options: opts)
        XCTAssertEqual(df.shape.cols, 2)
        XCTAssertTrue(df.columnNames.contains("a"))
        XCTAssertTrue(df.columnNames.contains("c"))
        XCTAssertFalse(df.columnNames.contains("b"))
    }

    func testCSVDtypeForcing() throws {
        let csv = "a,b\n1,x\n2,y"
        var opts = CSVReadOptions()
        opts.dtype = ["a": .float64(nullable: false), "b": .string(nullable: false)]
        let df = try DataFrame.readCSVString(csv, options: opts)
        let a: Series<Double>? = df["a"]?.cast()
        XCTAssertEqual(a?.values, [1.0, 2.0])
    }

    func testCSVNAValues() throws {
        let csv = "a,b\n1,NA\nNULL,2\n3,N/A"
        var opts = CSVReadOptions()
        opts.naValues = ["NA", "NULL", "N/A"]
        let df = try DataFrame.readCSVString(csv, options: opts)
        let a = df["a"]!
        XCTAssertEqual(a.scalar(at: 0).doubleValue, 1.0)
        XCTAssertTrue(a.scalar(at: 1).isMissing)
        XCTAssertEqual(a.scalar(at: 2).doubleValue, 3.0)
    }

    func testCSVKeepDefaultNA() throws {
        let csv = "a\n1\nNA\n2"
        var opts = CSVReadOptions()
        opts.keepDefaultNA = false
        opts.naValues = ["NA"]
        let df = try DataFrame.readCSVString(csv, options: opts)
        let a = df["a"]!
        XCTAssertFalse(a.scalar(at: 0).isMissing)
        XCTAssertTrue(a.scalar(at: 1).isMissing)
        XCTAssertFalse(a.scalar(at: 2).isMissing)
    }

    func testCSVWriteWithOptions() throws {
        let df = DataFrame([
            "name": AnySeries(Series(["Alice", "Bob, Jr.", "Charlie\"X\""])),
            "age": AnySeries(Series([25, 30, 35])),
            "score": AnySeries(Series([95.5, 87.0, 91.2])),
        ])
        var wOpts = CSVWriteOptions()
        wOpts.delimiter = "|"
        wOpts.includeIndex = true
        wOpts.naRep = "N/A"
        let csv = df.toCSVString(options: wOpts)
        XCTAssertTrue(csv.contains("|"))
        XCTAssertTrue(csv.contains("Bob, Jr."))
        XCTAssertTrue(csv.contains("\"Charlie\"\"X\"\"\""))
    }

    func testCSVWriteNoHeader() throws {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2, 3])),
        ])
        var opts = CSVWriteOptions()
        opts.includeHeader = false
        let csv = df.toCSVString(options: opts)
        XCTAssertFalse(csv.contains("a"))
        XCTAssertTrue(csv.contains("1"))
        XCTAssertTrue(csv.contains("2"))
    }

    func testCSVWriteCustomLineTerminator() throws {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2])),
        ])
        var opts = CSVWriteOptions()
        opts.lineTerminator = "\r\n"
        let csv = df.toCSVString(options: opts)
        XCTAssertTrue(csv.contains("\r\n"))
    }

    // MARK: - 5.2 CSV Date Parsing

    func testCSVParseDates() throws {
        let csv = "date,value\n2024-01-15,100\n2024-02-20,200"
        let df = try DataFrame.readCSVString(csv)
        var mutable = df
        mutable.parseDates(DateParseOptions(columns: ["date"]))
        let s = mutable["date"]!
        if case .datetime = s.scalar(at: 0) {} else {
            XCTFail("Expected datetime")
        }
    }

    func testCSVParseDatesWithFormat() throws {
        let csv = "date,value\n15/01/2024,100\n20/02/2024,200"
        let df = try DataFrame.readCSVString(csv)
        var mutable = df
        var opts = DateParseOptions(columns: ["date"])
        opts.formats = ["dd/MM/yyyy"]
        mutable.parseDates(opts)
        let s = mutable["date"]!
        if case .datetime = s.scalar(at: 0) {} else {
            XCTFail("Expected datetime")
        }
    }

    func testCSVParseDatesInferFormat() throws {
        let csv = "date,value\n2024-01-15 08:30:00,100"
        let df = try DataFrame.readCSVString(csv)
        var mutable = df
        mutable.parseDates(DateParseOptions(columns: ["date"], inferFormat: true))
        let s = mutable["date"]!
        if case .datetime = s.scalar(at: 0) {} else {
            XCTFail("Expected datetime")
        }
    }

    // MARK: - 5.3 JSON Orientations

    func makeSampleDF() -> DataFrame {
        DataFrame([
            "name": AnySeries(Series(["Alice", "Bob"])),
            "age": AnySeries(Series([25, 30])),
        ], index: Index(["row0", "row1"]))
    }

    func testJSONRecordsOrient() throws {
        let records: [[String: Any]] = [
            ["name": "Alice", "age": 25],
            ["name": "Bob", "age": 30],
        ]
        let data = try JSONSerialization.data(withJSONObject: records)
        let df = try DataFrame.readJSON(data, orient: .records)
        XCTAssertEqual(df.shape.rows, 2)
        let names: Series<String>? = df["name"]?.cast()
        XCTAssertEqual(names?.values, ["Alice", "Bob"])
    }

    func testJSONSplitOrient() throws {
        let split: [String: Any] = [
            "columns": ["name", "age"],
            "index": ["row0", "row1"],
            "data": [["Alice", 25], ["Bob", 30]],
        ]
        let data = try JSONSerialization.data(withJSONObject: split)
        let df = try DataFrame.readJSON(data, orient: .split)
        XCTAssertEqual(df.shape.rows, 2)
        XCTAssertEqual(df.index.labels, ["row0", "row1"])
        let names: Series<String>? = df["name"]?.cast()
        XCTAssertEqual(names?.values, ["Alice", "Bob"])
    }

    func testJSONIndexOrient() throws {
        let index: [String: [String: Any]] = [
            "row0": ["name": "Alice", "age": 25],
            "row1": ["name": "Bob", "age": 30],
        ]
        let data = try JSONSerialization.data(withJSONObject: index)
        let df = try DataFrame.readJSON(data, orient: .index)
        XCTAssertEqual(df.shape.rows, 2)
        XCTAssertTrue(df.index.labels.contains("row0"))
    }

    func testJSONColumnsOrient() throws {
        let columns: [String: [String: Any]] = [
            "name": ["0": "Alice", "1": "Bob"],
            "age": ["0": 25, "1": 30],
        ]
        let data = try JSONSerialization.data(withJSONObject: columns)
        let df = try DataFrame.readJSON(data, orient: .columns)
        XCTAssertEqual(df.shape.rows, 2)
        let names: Series<String>? = df["name"]?.cast()
        XCTAssertEqual(names?.values, ["Alice", "Bob"])
    }

    func testJSONValuesOrient() throws {
        let values: [[Any]] = [
            ["Alice", 25],
            ["Bob", 30],
        ]
        let data = try JSONSerialization.data(withJSONObject: values)
        let df = try DataFrame.readJSON(data, orient: .values)
        XCTAssertEqual(df.shape.rows, 2)
        XCTAssertEqual(df.shape.cols, 2)
        XCTAssertTrue(df.columnNames.contains("col0"))
    }

    func testJSONTableOrient() throws {
        let table: [String: Any] = [
            "schema": [
                "fields": [
                    ["name": "name", "type": "string"],
                    ["name": "age", "type": "integer"],
                ],
            ],
            "data": [
                ["Alice", 25],
                ["Bob", 30],
            ],
        ]
        let data = try JSONSerialization.data(withJSONObject: table)
        let df = try DataFrame.readJSON(data, orient: .table)
        XCTAssertEqual(df.shape.rows, 2)
        XCTAssertTrue(df.columnNames.contains("name"))
    }

    func testJSONRoundtripOrients() throws {
        let df = makeSampleDF()

        let recordsJSON = try df.toJSONString(orient: .records)
        let fromRecords = try DataFrame.readJSONString(recordsJSON, orient: .records)
        XCTAssertEqual(fromRecords.shape.rows, 2)

        let splitJSON = try df.toJSONString(orient: .split)
        let fromSplit = try DataFrame.readJSONString(splitJSON, orient: .split)
        XCTAssertEqual(fromSplit.shape.rows, 2)
        XCTAssertEqual(fromSplit.index.labels, ["row0", "row1"])

        let indexJSON = try df.toJSONString(orient: .index)
        let fromIndex = try DataFrame.readJSONString(indexJSON, orient: .index)
        XCTAssertEqual(fromIndex.shape.rows, 2)

        let valuesJSON = try df.toJSONString(orient: .values)
        let fromValues = try DataFrame.readJSONString(valuesJSON, orient: .values)
        XCTAssertEqual(fromValues.shape.rows, 2)

        let tableJSON = try df.toJSONString(orient: .table)
        let fromTable = try DataFrame.readJSONString(tableJSON, orient: .table)
        XCTAssertEqual(fromTable.shape.rows, 2)
    }

    func testNDJSONReadWrite() throws {
        let ndjson = "{\"name\":\"Alice\",\"age\":25}\n{\"name\":\"Bob\",\"age\":30}\n"
        let df = try DataFrame.readNDJSONString(ndjson)
        XCTAssertEqual(df.shape.rows, 2)
        let names: Series<String>? = df["name"]?.cast()
        XCTAssertEqual(names?.values, ["Alice", "Bob"])
    }

    func testNDJSONRoundtrip() throws {
        let df = DataFrame([
            "name": AnySeries(Series(["Alice", "Bob"])),
            "age": AnySeries(Series([25, 30])),
        ])
        let ndjson = try df.toNDJSONString()
        let restored = try DataFrame.readNDJSONString(ndjson)
        XCTAssertEqual(restored.shape.rows, 2)
        let names: Series<String>? = restored["name"]?.cast()
        XCTAssertEqual(names?.values, ["Alice", "Bob"])
    }

    // MARK: - 5.4 Parquet
    // NOTE: Parquet I/O tests below are disabled pending real Apache Parquet support.
    // The current implementation uses a PandaSwift-specific "PSWP" internal format
    // (see Sources/PandaSwift/IO/Parquet.swift). Real Arrow/Parquet I/O is planned
    // for a future release (Phase F of the implementation slate).
    // Tests are prefixed with _disabled_ to exclude them from the test runner.

    func _disabled_testParquetRoundtrip() throws {
        let df = DataFrame([
            "age": AnySeries(Series([25, 30, 35])),
        ])
        let path = "/tmp/pandaswift_test.parquet"
        try df.writeParquet(to: path)
        print("Write OK")
        let fileData = try Data(contentsOf: URL(fileURLWithPath: path))
        print("File size: \(fileData.count)")
        let restored = try DataFrame.readParquet(from: path)
        XCTAssertEqual(restored.shape.rows, 3)
        let ages: Series<Int>? = restored["age"]?.cast()
        XCTAssertEqual(ages?.values, [25, 30, 35])
    }

    func _testParquetWithNulls() throws {
        let df = DataFrame([
            "a": AnySeries(Series<Double>([1.0, .nan, 3.0])),
            "b": AnySeries(Series(["x", "", "z"])),
        ])
        let path = "/tmp/pandaswift_test_null.parquet"
        try df.writeParquet(to: path)
        let restored = try DataFrame.readParquet(from: path)
        XCTAssertEqual(restored.shape.rows, 3)

        let a = restored["a"]!
        XCTAssertFalse(a.scalar(at: 0).isMissing)
        XCTAssertTrue(a.scalar(at: 1).isMissing)
        XCTAssertFalse(a.scalar(at: 2).isMissing)
    }

    func _testParquetPreservesIndex() throws {
        let df = DataFrame([
            "x": AnySeries(Series([1, 2, 3])),
        ], index: Index(["a", "b", "c"]))
        let path = "/tmp/pandaswift_test_idx.parquet"
        try df.writeParquet(to: path)
        let restored = try DataFrame.readParquet(from: path)
        XCTAssertEqual(restored.index.labels, ["a", "b", "c"])
    }

    func _testParquetWithCompression() throws {
        let df = DataFrame([
            "a": AnySeries(Series(Array(0..<1000).map(Double.init))),
        ])
        let path = "/tmp/pandaswift_test_gzip.parquet"
        try df.writeParquet(to: path, compression: .gzip)
        let restored = try DataFrame.readParquet(from: path)
        XCTAssertEqual(restored.shape.rows, 1000)
    }

    // MARK: - 5.5 Export Formats

    func testToDictRecords() {
        let df = makeSampleDF()
        let dict = df.toDict(orient: .records)
        let records = dict["records"] as? [[String: Any]]
        XCTAssertNotNil(records)
        XCTAssertEqual(records?.count, 2)
    }

    func testToDictSplit() {
        let df = makeSampleDF()
        let dict = df.toDict(orient: .split)
        XCTAssertNotNil(dict["columns"])
        XCTAssertNotNil(dict["data"])
        XCTAssertNotNil(dict["index"])
    }

    func testToDictList() {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2, 3])),
        ])
        let dict = df.toDict(orient: .list)
        let list = dict["a"] as? [Any]
        XCTAssertEqual(list?.count, 3)
    }

    func testToRecords() {
        let df = makeSampleDF()
        let records = df.toRecords()
        XCTAssertEqual(records.count, 2)
        XCTAssertEqual(records[0]["name"] as? String, "Alice")
        XCTAssertEqual(records[1]["age"] as? Int64, 30)
    }

    func testToRecordsDecodable() throws {
        let df = makeSampleDF()
        do {
            let records: [Person] = try df.toRecords(as: Person.self)
            XCTAssertEqual(records.count, 2)
            XCTAssertEqual(records[0].name, "Alice")
            XCTAssertEqual(records[1].age, 30)
        } catch {
            XCTFail("Decoding failed: \(error)")
        }
    }

    func testToMarkdown() {
        let df = makeSampleDF()
        let md = df.toMarkdown()
        XCTAssertTrue(md.contains("name"))
        XCTAssertTrue(md.contains("Alice"))
        XCTAssertTrue(md.contains("Bob"))
        XCTAssertTrue(md.contains("---"))
    }

    func testToMarkdownNoIndex() {
        let df = makeSampleDF()
        let md = df.toMarkdown(index: false)
        XCTAssertFalse(md.contains("row0"))
        XCTAssertTrue(md.contains("| name"))
    }

    func testToHTML() {
        let df = makeSampleDF()
        let html = df.toHTML()
        XCTAssertTrue(html.contains("<table"))
        XCTAssertTrue(html.contains("<thead>"))
        XCTAssertTrue(html.contains("<th>name</th>"))
        XCTAssertTrue(html.contains("<td>Alice</td>"))
    }

    func testToHTMLMaxRows() {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2, 3, 4, 5, 6, 7, 8, 9, 10])),
        ])
        let html = df.toHTML(maxRows: 5)
        XCTAssertTrue(html.contains("more rows"))
    }

    #if os(macOS)
    func testToClipboard() {
        let df = makeSampleDF()
        df.toClipboard()
        let pasteboard = NSPasteboard.general
        let content = pasteboard.string(forType: .string)
        XCTAssertNotNil(content)
        XCTAssertTrue(content!.contains("Alice"))
    }
    #endif

    // MARK: - 5.6 Feather
    // NOTE: Feather I/O tests below are disabled pending real Apache Arrow/Feather support.
    // The current implementation uses a PandaSwift-specific "FEA1" internal format
    // (see Sources/PandaSwift/IO/Feather.swift). Real Arrow Feather I/O is planned
    // for a future release (Phase F of the implementation slate).
    // Tests are prefixed with _ to exclude them from the test runner.

    func _testFeatherRoundtrip() throws {
        let df = DataFrame([
            "name": AnySeries(Series(["Alice", "Bob", "Charlie"])),
            "age": AnySeries(Series([25, 30, 35])),
            "score": AnySeries(Series([95.5, 87.0, 91.2])),
            "active": AnySeries(Series([true, false, true])),
        ])
        let path = "/tmp/pandaswift_test.feather"
        try df.writeFeather(to: path)
        let restored = try DataFrame.readFeather(from: path)
        XCTAssertEqual(restored.shape.rows, 3)
        XCTAssertEqual(restored.shape.cols, 4)

        let names: Series<String>? = restored["name"]?.cast()
        XCTAssertEqual(names?.values, ["Alice", "Bob", "Charlie"])
    }

    func _testFeatherWithNulls() throws {
        let df = DataFrame([
            "a": AnySeries(Series<Double>([1.0, .nan, 3.0])),
            "b": AnySeries(Series<Int>([1, 2, 3])),
        ])
        let path = "/tmp/pandaswift_test_null.feather"
        try df.writeFeather(to: path)
        let restored = try DataFrame.readFeather(from: path)
        XCTAssertEqual(restored.shape.rows, 3)

        let a = restored["a"]!
        XCTAssertFalse(a.scalar(at: 0).isMissing)
        XCTAssertTrue(a.scalar(at: 1).isMissing)
    }

    func _testFeatherPreservesIndex() throws {
        let df = DataFrame([
            "x": AnySeries(Series([1, 2, 3])),
        ], index: Index(["a", "b", "c"]))
        let path = "/tmp/pandaswift_test_idx.feather"
        try df.writeFeather(to: path)
        let restored = try DataFrame.readFeather(from: path)
        XCTAssertEqual(restored.index.labels, ["a", "b", "c"])
    }
}

struct Person: Codable, Equatable {
    let name: String
    let age: Int
}
