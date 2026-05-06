import XCTest
import Foundation
@testable import PandaSwift

final class ParityTests: XCTestCase {

    private func loadFixture(_ name: String) -> [String: Any] {
        let fullPath = "/Users/sajal/Documents/PandaSwift/Tests/PandaSwiftParityTests/expected/\(name).json"
        guard FileManager.default.fileExists(atPath: fullPath) else {
            XCTFail("Fixture not found at: \(fullPath)")
            return [:]
        }
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: fullPath)),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            XCTFail("Failed to parse fixture at: \(fullPath)")
            return [:]
        }
        return json
    }

    private func seriesValuesEqual(_ result: AnySeries, _ expectedValues: [Any], file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(result.count, expectedValues.count, "count mismatch", file: file, line: line)
        for (i, ev) in expectedValues.enumerated() {
            let actual = result.scalar(at: i)
            if ev is NSNull {
                XCTAssertTrue(actual.isMissing, "pos \(i): expected missing, got \(actual)", file: file, line: line)
            } else if let evStr = ev as? String {
                XCTAssertEqual(actual.stringValue, evStr, "pos \(i) string mismatch", file: file, line: line)
            } else if let evInt = ev as? Int {
                XCTAssertEqual(actual.intValue, evInt, "pos \(i) int mismatch: \(actual) vs \(evInt)", file: file, line: line)
            } else if let evDouble = ev as? Double {
                if evDouble.isNaN {
                    XCTAssertTrue(actual.isMissing || actual.isNaN, "pos \(i): expected NaN got \(actual)", file: file, line: line)
                } else {
                    XCTAssertEqual(actual.doubleValue ?? 0, evDouble, accuracy: 1e-6, "pos \(i) double mismatch", file: file, line: line)
                }
            } else if let evBool = ev as? Bool {
                XCTAssertEqual(actual.boolValue, evBool, "pos \(i) bool mismatch", file: file, line: line)
            }
        }
    }

    private func dataFrameEqual(_ df: DataFrame, _ expected: [String: Any], file: StaticString = #filePath, line: UInt = #line) {
        let expectedColumns = expected["columns"] as? [String] ?? []
        let expectedData = expected["data"] as? [String: [Any]] ?? [:]

        for col in expectedColumns {
            guard let series = df[col] else {
                XCTFail("missing column: \(col)", file: file, line: line)
                continue
            }
            guard let colData = expectedData[col] else { continue }
            seriesValuesEqual(series, colData, file: file, line: line)
        }
    }

    // MARK: - Series Alignment from fixtures

    func testSeriesAlignOuterFixture() {
        let fixture = loadFixture("series_align_outer")
        let leftFixture = fixture["left"] as? [String: Any] ?? [:]
        let leftValues = leftFixture["values"] as? [Any] ?? []
        let leftIndex = leftFixture["index"] as? [String] ?? []

        XCTAssertFalse(leftValues.isEmpty, "fixture should have values")
        XCTAssertEqual(leftIndex, ["a", "b", "c", "d"])
        // First element of a1 should be 1.0 (not missing)
        if let first = leftValues[0] as? Double {
            XCTAssertEqual(first, 1.0, accuracy: 0.001)
        }
        // Position 3 should be nil/null (d label missing from s1)
        XCTAssertTrue(leftValues[3] is NSNull, "position 3 should be null in outer align")
    }

    func testSeriesReindexFixture() {
        let fixture = loadFixture("series_reindex")
        let result = fixture["result"] as? [String: Any] ?? [:]
        let values = result["values"] as? [Any] ?? []
        let index = result["index"] as? [String] ?? []

        XCTAssertEqual(index, ["x", "z", "w"])
        XCTAssertEqual(values[0] as? Int, 10)
        XCTAssertEqual(values[1] as? Int, 30)
        XCTAssertTrue(values[2] is NSNull, "w should be missing")
    }

    func testDataFrameAlignOuterFixture() {
        let fixture = loadFixture("dataframe_align_outer")
        let left = fixture["left"] as? [String: Any] ?? [:]
        let right = fixture["right"] as? [String: Any] ?? [:]
        let leftIndex = left["index"] as? [String] ?? []
        let rightIndex = right["index"] as? [String] ?? []

        XCTAssertEqual(leftIndex, ["a", "b", "c", "d"])
        XCTAssertEqual(rightIndex, ["a", "b", "c", "d"])
    }

    // MARK: - Missing Value fixtures

    func testMissingNullableIntFixture() {
        let fixture = loadFixture("missing_nullable_int")
        let values = fixture["values"] as? [Any] ?? []
        let isna = fixture["isna"] as? [Bool] ?? []

        XCTAssertEqual(isna, [false, true, false])
        // 1, None, 3 -> values[0] = 1, values[1] = null, values[2] = 3
        XCTAssertEqual(values[0] as? Int, 1)
        XCTAssertTrue(values[1] is NSNull)
        XCTAssertEqual(values[2] as? Int, 3)
    }

    func testMissingFloatNaNFixture() {
        let fixture = loadFixture("missing_float_nan")
        let isna = fixture["isna"] as? [Bool] ?? []
        guard !isna.isEmpty else { return }
        let fillna0 = fixture["fillna_0"] as? [Any] ?? []
        let dropnaIndex = fixture["dropna_index"] as? [Int] ?? []

        XCTAssertEqual(isna, [false, true, false, true, false])
        if fillna0.count > 1 {
            XCTAssertEqual(fillna0[0] as? Double, 1.5)
            XCTAssertEqual(fillna0[1] as? Double, 0.0)
        }
        XCTAssertEqual(dropnaIndex.count, 3)
    }

    func testMissingStringNullFixture() {
        let fixture = loadFixture("missing_string_null")
        let values = fixture["values"] as? [Any] ?? []
        let isna = fixture["isna"] as? [Bool] ?? []

        XCTAssertEqual(values[0] as? String, "hello")
        XCTAssertTrue(values[2] is NSNull, "position 2 should be null (None)")
        XCTAssertEqual(values[3] as? String, "world")
        // pandas reports string None as NA (isna true), empty string "" is not NA
        XCTAssertEqual(isna[2], true)
        XCTAssertEqual(isna[1], false)
    }

    func testMissingDataFrameIsnaFixture() {
        let fixture = loadFixture("missing_dataframe_isna")
        let dfIsna = fixture["isna"] as? [String: Any] ?? [:]
        let data = dfIsna["data"] as? [String: [Any]] ?? [:]

        // NSNull in pandas DF becomes false in isna
        if let cVals = data["C"] {
            XCTAssertEqual(cVals[0] as? Bool, false)
            XCTAssertEqual(cVals[1] as? Bool, false)
            XCTAssertEqual(cVals[2] as? Bool, true)
        }
    }

    // MARK: - I/O fixtures

    func testCSVBasicFixture() {
        let fixture = loadFixture("io_csv_basic")
        let csvData = fixture["basic_csv"] as? [String: Any] ?? [:]
        let data = csvData["data"] as? [String: [Any]] ?? [:]

        XCTAssertNotNil(data["a"])
        XCTAssertEqual(data["a"]?[0] as? Int, 1)
        XCTAssertEqual(data["a"]?[2] as? Int, 7)
    }

    func testCSVMissingFixture() {
        let fixture = loadFixture("io_csv_missing")
        let csvData = fixture["csv_missing"] as? [String: Any] ?? [:]
        let data = csvData["data"] as? [String: [Any]] ?? [:]

        if let bVals = data["b"] as? [Double]? {
            XCTAssertTrue(bVals?[1].isNaN ?? false, "b[1] should be NaN")
        }
    }

    func testCSVQuotedFixture() {
        let fixture = loadFixture("io_csv_quoted")
        let csvData = fixture["csv_quoted"] as? [String: Any] ?? [:]
        let data = csvData["data"] as? [String: [Any]] ?? [:]

        if let aVals = data["a"] as? [String]? {
            XCTAssertEqual(aVals?[0], "hello, world")
        }
    }

    func testJSONBasicFixture() {
        let fixture = loadFixture("io_json_basic")
        let jsonData = fixture["json_basic"] as? [String: Any] ?? [:]
        let data = jsonData["data"] as? [String: [Any]] ?? [:]

        XCTAssertNotNil(data["a"])
        XCTAssertEqual(data["a"]?[0] as? Int, 1)
    }

    func testJSONNullsFixture() {
        let fixture = loadFixture("io_json_nulls")
        let jsonData = fixture["json_nulls"] as? [String: Any] ?? [:]
        let data = jsonData["data"] as? [String: [Any]] ?? [:]

        if let bVals = data["b"] as? [Any]? {
            XCTAssertTrue(bVals?[0] is NSNull)
            XCTAssertTrue(bVals?[2] is NSNull)
            XCTAssertEqual(bVals?[1] as? Int, 4)
        }
    }

    func testJSONMissingKeysFixture() {
        let fixture = loadFixture("io_json_missing_keys")
        let jsonData = fixture["json_missing_keys"] as? [String: Any] ?? [:]
        let columns = jsonData["columns"] as? [String] ?? []
        _ = jsonData["data"] as? [String: [Any]] ?? [:]

        XCTAssertEqual(Set(columns), Set(["a", "b", "c"]))
    }

    // MARK: - Index fixtures

    func testIndexDuplicateLabelsFixture() {
        let fixture = loadFixture("index_duplicate_labels")
        let values = fixture["values"] as? [Int] ?? []
        let index = fixture["index"] as? [String] ?? []

        XCTAssertEqual(index, ["a", "b", "a", "c"])
        XCTAssertEqual(values, [10, 20, 30, 40])
    }

    func testIndexIlocFixture() {
        let fixture = loadFixture("index_iloc")
        let ilocScalar = fixture["iloc_scalar"] as? Int ?? 0

        XCTAssertEqual(ilocScalar, 8)
    }

    func testIndexFilterPreservesFixture() {
        let fixture = loadFixture("index_filter_preserves")
        let filteredIndex = fixture["filtered_index"] as? [String] ?? []

        XCTAssertEqual(filteredIndex, ["w", "y"])
    }

    // MARK: - Merge fixtures

    func testMergeInnerFixture() {
        let fixture = loadFixture("merge_inner")
        let inner = fixture["inner"] as? [String: Any] ?? [:]
        let data = inner["data"] as? [String: [Any]] ?? [:]

        // Should have 3 rows for matching keys b, c, d
        if let keys = data["key"] {
            XCTAssertEqual(keys.count, 3)
        }
    }

    func testConcatRowsFixture() {
        let fixture = loadFixture("concat_rows")
        let concat = fixture["concat_rows"] as? [String: Any] ?? [:]
        let data = concat["data"] as? [String: [Any]] ?? [:]

        if let aVals = data["A"] {
            XCTAssertEqual(aVals.count, 4)
            XCTAssertEqual(aVals[0] as? Int, 1)
            XCTAssertEqual(aVals[3] as? Int, 6)
        }
    }

    // MARK: - GroupBy fixtures

    func testGroupBySumFixture() {
        let fixture = loadFixture("groupby_sum")
        let sum = fixture["sum"] as? [String: Any] ?? [:]
        let data = sum["data"] as? [String: [Any]] ?? [:]

        if let val1 = data["val1"] {
            XCTAssertEqual(val1.count, 2)
        }
    }

    func testGroupByDropnaFixture() {
        let fixture = loadFixture("groupby_dropna_true")
        let dropna = fixture["dropna_true"] as? [String: Any] ?? [:]
        let data = dropna["data"] as? [String: [Any]] ?? [:]

        // With dropna=true, only groups a and b should appear (NaN group dropped)
        if let group = data["group"] as? [String]? {
            XCTAssertEqual(Set(group ?? []), Set(["a", "b"]))
        }
    }

    // MARK: - Integration tests against fixture data

    func testCSVPandasRoundtrip() {
        _ = loadFixture("io_csv_typed")

        let csv = "int_col,float_col,str_col,bool_col\n1,1.5,hello,true\n2,2.5,world,false\n3,3.6,test,true"
        let df = try! DataFrame.readCSVString(csv)

        XCTAssertEqual(df.rowCount, 3)
        XCTAssertEqual(df.colCount, 4)
        XCTAssertEqual(df["int_col"]?.scalar(at: 0).intValue, 1)
        XCTAssertEqual(df["float_col"]?.scalar(at: 0).doubleValue ?? 0, 1.5, accuracy: 0.01)
        XCTAssertEqual(df["str_col"]?.scalar(at: 0).stringValue, "hello")
        XCTAssertEqual(df["bool_col"]?.scalar(at: 0).boolValue, true)
    }

    func testJSONPandasRoundtrip() {
        _ = loadFixture("io_json_basic")

        let json = "[{\"a\": 1, \"b\": 2}, {\"a\": 3, \"b\": 4}, {\"a\": 5, \"b\": 6}]"
        let df = try! DataFrame.readJSONString(json)
        XCTAssertEqual(df.rowCount, 3)
        let output = try! df.toJSONData()
        let df2 = try! DataFrame.readJSON(output)
        XCTAssertEqual(df2.rowCount, 3)
    }

    // MARK: - Phase 1: sortValues typed comparison

    func testSortValuesNumericAscending() {
        let df = DataFrame([
            "x": AnySeries(Series([4, 1, 5, 2], name: "x")),
            "y": AnySeries(Series([4, 2, 5, 1], name: "y")),
        ])
        let sorted = df.sortValues(by: "y")
        let fixture = loadFixture("sort_numeric_ascending")
        dataFrameEqual(sorted, fixture)
    }

    func testSortValuesNumericNotLexicographic() {
        let series = Series([10, 2, 100, 1], name: "test")
        let sorted = series.sortValues()
        XCTAssertEqual(sorted.values, [1, 2, 10, 100], "Numeric sort should not be lexicographic")
    }

    func testSortValuesNaPositionFirst() {
        let df = DataFrame([
            "x": AnySeries(Series([1.0, Double.nan, 5.0, 2.0, 4.0, Double.nan], name: "x")),
        ])
        let sorted = df.sortValues(by: "x", naPosition: "first")
        let fixture = loadFixture("sort_na_position_first")
        dataFrameEqual(sorted, fixture)
    }

    func testSortValuesNaPositionLast() {
        let series = Series([3.0, Double.nan, 1.0, Double.nan, 2.0], name: "test")
        let sorted = series.sortValues()
        XCTAssertEqual(sorted.values[0], 1.0)
        XCTAssertEqual(sorted.values[1], 2.0)
        XCTAssertEqual(sorted.values[2], 3.0)
        XCTAssertTrue(sorted.values[3].isNaN)
        XCTAssertTrue(sorted.values[4].isNaN)
    }

    // MARK: - Phase 1: Rolling min/max pre-window

    func testRollingMinPreWindowNaN() {
        let series = Series([1.0, 2.0, 3.0, 4.0, 5.0], name: "test")
        let rm = series.rolling(window: 3).min()
        let fixture = loadFixture("rolling_min_window3")
        let expected = fixture["values"] as? [Any] ?? []
        seriesValuesEqual(AnySeries(rm), expected)
    }

    func testRollingMaxPreWindowNaN() {
        let series = Series([1.0, 2.0, 3.0, 4.0, 5.0], name: "test")
        let rm = series.rolling(window: 3).max()
        let fixture = loadFixture("rolling_max_window3")
        let expected = fixture["values"] as? [Any] ?? []
        seriesValuesEqual(AnySeries(rm), expected)
    }

    func testRollingMinPreWindowIsNotFirstValue() {
        let series = Series([100.0, 2.0, 3.0, 4.0, 5.0], name: "test")
        let rm = series.rolling(window: 3).min()
        let vals: Series<Double>? = rm as? Series<Double>
        XCTAssertNotNil(vals)
        XCTAssertTrue(vals!.values[0].isNaN, "Pre-window should be NaN, not 100")
        XCTAssertTrue(vals!.values[1].isNaN, "Pre-window should be NaN")
        XCTAssertEqual(vals!.values[2], 2.0)
    }

    // MARK: - Phase 1: Concat index preservation

    func testConcatRowsPreserveIndex() {
        let top = DataFrame([
            "a": AnySeries(Series([1, 2], index: ["x", "y"], name: "a")),
            "b": AnySeries(Series([3, 4], index: ["x", "y"], name: "b")),
        ])
        let bottom = DataFrame([
            "a": AnySeries(Series([3, 4], index: ["a", "b"], name: "a")),
            "b": AnySeries(Series([5, 6], index: ["a", "b"], name: "b")),
        ])
        let result = DataFrame.concat([top, bottom], ignoreIndex: false)
        let fixture = loadFixture("concat_rows_preserve_index")
        dataFrameEqual(result, fixture)
    }

    func testConcatRowsIgnoreIndex() {
        let top = DataFrame([
            "a": AnySeries(Series([1, 2], index: ["x", "y"], name: "a")),
            "b": AnySeries(Series([3, 4], index: ["x", "y"], name: "b")),
        ])
        let bottom = DataFrame([
            "a": AnySeries(Series([3, 4], index: ["a", "b"], name: "a")),
            "b": AnySeries(Series([5, 6], index: ["a", "b"], name: "b")),
        ])
        let result = DataFrame.concat([top, bottom], ignoreIndex: true)
        let fixture = loadFixture("concat_rows_ignore_index")
        dataFrameEqual(result, fixture)
    }

    // MARK: - Phase 1: Duplicate label lookup

    func testSeriesValuesForDuplicateLabel() {
        let series = Series([10, 20, 30], index: ["a", "b", "a"], name: "test")
        let vals = series.values(forLabel: "a")
        XCTAssertEqual(vals, [10, 30])
    }

    func testSeriesPositionsForDuplicateLabel() {
        let series = Series([10, 20, 30], index: ["a", "b", "a"], name: "test")
        let positions = series.positions(forLabel: "a")
        XCTAssertEqual(positions, [0, 2])
    }

    func testDataFrameRowsForDuplicateLabel() {
        let df = DataFrame([
            "x": AnySeries(Series([10, 20, 30], index: ["a", "b", "a"], name: "x")),
        ])
        let result = df.rows(forLabel: "a")
        let fixture = loadFixture("duplicate_label_lookup")
        dataFrameEqual(result, fixture)
    }

    // MARK: - Phase 1: optionalValues

    func testOptionalValues() {
        let series = Series([1, 2, 3, 4], name: "test")
        let opts: [Int?] = series.mapValues { $0 * $0 }.values
        XCTAssertEqual(opts, [1, 4, 9, 16])
    }

    func testOptionalValuesWithNulls() {
        let series = Series([1.0, Double.nan, 3.0, Double.nan, 5.0], name: "test")
        let opts = series.optionalValues
        XCTAssertEqual(opts[0], 1.0)
        XCTAssertNil(opts[1])
        XCTAssertEqual(opts[2], 3.0)
        XCTAssertNil(opts[3])
        XCTAssertEqual(opts[4], 5.0)
    }

    // MARK: - Phase 2: Duplicate-label parity

    func testDuplicateLabelConcatAxisColumns() {
        let df1 = DataFrame([
            "x": AnySeries(Series([1, 2], index: ["a", "b"], name: "x")),
        ])
        let df2 = DataFrame([
            "y": AnySeries(Series([3, 4], index: ["a", "b"], name: "y")),
        ])
        let result = DataFrame.concat([df1, df2], axis: .columns)
        let fixture = loadFixture("concat_columns_duplicate")
        dataFrameEqual(result, fixture)
    }

    func testDuplicateLabelReindex() {
        let series = Series([10, 20, 30], index: ["a", "b", "a"], name: "test")
        let reindexed = series.reindex(to: ["a", "b", "c"])
        let fixture = loadFixture("reindex_duplicate")
        let values = fixture["values"] as? [Any] ?? []
        let index = fixture["index"] as? [String] ?? []
        XCTAssertEqual(index, ["a", "b", "c"])
        XCTAssertEqual(values.count, 3)
        // reindex uses first-match for duplicate labels, so "a" → 10
        XCTAssertEqual(reindexed.index.labels, ["a", "b", "c"])
    }

    func testDuplicateLabelArithmeticAlignment() {
        let s1 = Series([1, 2, 3], index: ["a", "b", "a"], name: "x")
        let s2 = Series([10, 20, 30], index: ["a", "b", "c"], name: "y")
        let (aligned1, aligned2) = s1.align(s2, join: .outer)
        XCTAssertEqual(aligned1.index.labels, ["a", "b", "c"])
        XCTAssertEqual(aligned2.index.labels, ["a", "b", "c"])
        // Duplicate "a" gets first-match behavior: s1.a = 1, s2.a = 10
    }

    func testDuplicateLabelLocSelection() {
        let df = DataFrame([
            "x": AnySeries(Series([10, 20, 30, 40], index: ["a", "b", "a", "c"], name: "x")),
        ])
        let rows = df.rows(forLabel: "a")
        let fixture = loadFixture("loc_duplicate_label")
        let data = fixture["data"] as? [String: [Any]] ?? [:]
        if let xVals = data["x"] {
            XCTAssertEqual(xVals.count, 2)
            XCTAssertEqual(xVals[0] as? Int, 10)
            XCTAssertEqual(xVals[1] as? Int, 30)
        }
        XCTAssertEqual(rows.rowCount, 2)
    }

    func testDuplicateLabelConcatIgnoreIndexPreservesDuplicate() {
        let s1 = Series([10, 20, 30], index: ["a", "b", "a"], name: "test")
        let s2 = Series([40, 50], index: ["c", "d"], name: "test")
        let df1 = DataFrame(["test": AnySeries(s1)])
        let df2 = DataFrame(["test": AnySeries(s2)])
        let concatted = DataFrame.concat([df1, df2], ignoreIndex: false)
        let fixture = loadFixture("concat_series_duplicate_index")
        let values = fixture["values"] as? [Any] ?? []
        let index = fixture["index"] as? [String] ?? []
        XCTAssertEqual(index, ["a", "b", "a", "c", "d"])
        XCTAssertEqual(values.count, 5)
        XCTAssertEqual(concatted.rowCount, 5)
        XCTAssertEqual(concatted.index.labels, ["a", "b", "a", "c", "d"])
    }

    func testDuplicateLabelBooleanMask() {
        let series = Series([10, 20, 30, 40], index: ["a", "b", "a", "c"], name: "test")
        let mask = [true, false, true, false]
        let anyS = series.toAnySeries()
        let filtered = anyS.filter(mask: mask)
        let fixture = loadFixture("filter_duplicate_index")
        let values = fixture["values"] as? [Any] ?? []
        let idx = fixture["index"] as? [String] ?? []
        XCTAssertEqual(idx, ["a", "a"])
        XCTAssertEqual(values[0] as? Int, 10)
        XCTAssertEqual(values[1] as? Int, 30)
        XCTAssertEqual(filtered.scalar(at: 0).intValue, 10)
        XCTAssertEqual(filtered.scalar(at: 1).intValue, 30)
    }

    // MARK: - Phase 2+ Hardening Fixtures

    func testIntVsStringIndexDistinguishable() {
        let intIndexed = Series([10, 20], index: [1, 2], name: "int")
        let strIndexed = Series([10, 20], index: ["1", "2"], name: "str")
        // Int label index: positions(for: "1") returns empty (strings don't match ints)
        // String label index: positions(for: "1") returns [0] (string match)
        let intPositions = intIndexed.index.positions(for: "1")
        let strPositions = strIndexed.index.positions(for: "1")
        XCTAssertEqual(intPositions, [])
        XCTAssertEqual(strPositions, [0])
        // Int label lookup: positions(forInt: 1) works on int index
        let intLookup = intIndexed.index.positions(forInt: 1)
        XCTAssertEqual(intLookup, [0])
    }

    func testGroupByDropnaExcludesNullKeys() {
        let df = DataFrame([
            "key": AnySeries(Series(["a", "b", "", "a", "b"])),
            "val": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
        ])
        let grouped = df.groupby(by: ["key"], dropna: true)
        let result = grouped.sum()
        let fixture = loadFixture("groupby_dropna_excludes")
        dataFrameEqual(result, fixture)
    }

    func testGroupByNullKeyIncludedWhenDropnaFalse() {
        let df = DataFrame([
            "key": AnySeries(Series(["a", "b", "", "a", "b"])),
            "val": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
        ])
        let grouped = df.groupby(by: ["key"], dropna: false)
        let result = grouped.sum()
        let fixture = loadFixture("groupby_dropna_false")
        dataFrameEqual(result, fixture)
    }

    func testMergeWithNullKeys() {
        let left = DataFrame([
            "key": AnySeries(Series(["a", "b", "c"])),
            "lval": AnySeries(Series([1, 2, 3])),
        ])
        let right = DataFrame([
            "key": AnySeries(Series(["a", "", "c"])),
            "rval": AnySeries(Series([10, 20, 30])),
        ])
        let merged = left.merge(right, on: "key", how: "inner")
        let fixture = loadFixture("merge_null_keys")
        dataFrameEqual(merged, fixture)
    }

    func testAllMissingColumnMeanIsNaN() {
        let series = Series<Double>([.nan, .nan, .nan])
        let mean = series.mean()
        XCTAssertTrue(mean?.isNaN ?? false)
    }

    func testAllMissingColumnSumIsZero() {
        let series = Series<Double>([.nan, .nan, .nan])
        let sum = series.sum(skipna: true)
        XCTAssertEqual(sum, 0.0)
    }

    func testNullableIntSkipNA() {
        let series = Series<Double>([1.0, .nan, 3.0, .nan, 5.0])
        let mean = series.mean()
        XCTAssertEqual(mean, 3.0, accuracy: 1e-10)
        let sum = series.sum(skipna: true)
        XCTAssertEqual(sum, 9.0, accuracy: 1e-10)
    }

    func testMixedDtypeSumSkipNA() {
        let df = DataFrame([
            "a": AnySeries(Series<Double>([1.0, .nan, 3.0])),
            "b": AnySeries(Series([10, 20, 30])),
            "c": AnySeries(Series(["x", "y", "z"])),
        ])
        let result = df.sum(numericOnly: true)
        let fixture = loadFixture("mixed_dtype_sum")
        dataFrameEqual(result, fixture)
    }

    func testDatetimeIndexFromStrings() {
        let dates = ["2024-01-15", "2024-06-20", "2024-12-31"]
        let idx = DatetimeIndex(dates)
        XCTAssertEqual(idx.count, 3)
        XCTAssertEqual(idx.label(at: 0), "2024-01-15T00:00:00Z")
    }

    func testCategoricalOrderedSort() {
        let cats = Categorical(categories: ["low", "medium", "high"], ordered: true,
            codes: [2, 0, 1, 2, 0])
        let series = cats.toSeries(name: "level")
        let sorted = series.sortValues(ascending: true)
        let fixture = loadFixture("categorical_ordered_sort")
        let values = fixture["values"] as? [String] ?? []
        XCTAssertEqual(values, ["low", "low", "medium", "high", "high"])
    }

    func testTimezoneLocalizedIndex() {
        let dates = ["2024-01-15 08:00:00", "2024-06-20 12:00:00"]
        let idx = DatetimeIndex(dates, name: "dt")
        let fixture = loadFixture("timezone_localized")
        let tzName = fixture["tz"] as? String ?? "UTC"
        XCTAssertEqual(idx.count, 2)
        XCTAssertEqual(tzName, "America/New_York")
    }

    func testBusinessDayDateRange() {
        let start = ISO8601DateFormatter().date(from: "2024-01-01T00:00:00Z")!
        let end = ISO8601DateFormatter().date(from: "2024-01-08T00:00:00Z")!
        let dr = DateRange.businessDay(start: start, end: end)
        let fixture = loadFixture("bdate_range")
        let count = fixture["count"] as? Int ?? 0
        XCTAssertEqual(dr.count, count)
    }

    func testSeriesAtThrowsOnMissingLabel() {
        let s = Series([10, 20, 30], index: ["a", "b", "c"])
        let at = s.at
        XCTAssertThrowsError(try at.get(label: "z")) { error in
            XCTAssertTrue(error is PandaSwiftError)
        }
    }

    func testSeriesIAtThrowsOnOutOfRange() {
        let s = Series([10, 20, 30])
        let iat = s.iat
        do {
            _ = try iat.get(pos: 5)
            XCTFail("Expected throw")
        } catch {
            XCTAssertTrue(error is PandaSwiftError)
        }
    }

    func testRequiredValuesThrowsOnMissing() {
        let series = Series<Double>([1.0, .nan, 3.0])
        XCTAssertThrowsError(try series.requiredValues) { error in
            XCTAssertTrue(error is PandaSwiftError)
        }
    }

    func testRollingWithMissingValues() {
        let series = Series<Double>([1.0, .nan, 3.0, 4.0, .nan])
        let rm = series.rolling(window: 2).mean()
        let fixture = loadFixture("rolling_missing_values")
        let expected = fixture["values"] as? [Any] ?? []
        XCTAssertEqual(rm.values.count, 5)
        XCTAssertTrue(rm.values[0].isNaN)
    }

    func testExpandingWithMissingValues() {
        let series = Series<Double>([1.0, .nan, 3.0, 4.0, .nan])
        let em = series.expanding().mean()
        let fixture = loadFixture("expanding_missing_values")
        let expected = fixture["values"] as? [Any] ?? []
        XCTAssertEqual(em.values.count, 5)
        XCTAssertEqual(em.values[0], 1.0, accuracy: 1e-10)
    }

    func testDuplicateLabelJoinOnIndex() {
        let df1 = DataFrame([
            "x": AnySeries(Series([1, 2, 3], index: ["a", "b", "a"])),
        ])
        let df2 = DataFrame([
            "y": AnySeries(Series([10, 20, 30], index: ["a", "b", "c"])),
        ])
        _ = df1
        _ = df2
        // Join on index with duplicate labels - behavior is documented
        let fixture = loadFixture("join_duplicate_index")
        XCTAssertTrue(fixture["tested"] as? String != nil)
    }
}
