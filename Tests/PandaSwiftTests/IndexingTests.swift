import XCTest
@testable import PandaSwift

final class IndexingTests: XCTestCase {

    // MARK: - Helpers

    func makeSampleDF() -> DataFrame {
        let a = AnySeries.float([1.0, 2.0, 3.0, 4.0, 5.0], name: "a")
        let b = AnySeries.string(["x", "y", "z", "w", "v"], name: "b")
        let c = AnySeries.int64([10, 20, 30, 40, 50], name: "c")
        return DataFrame(cols: [("a", a), ("b", b), ("c", c)], index: Index(["r0", "r1", "r2", "r3", "r4"]))
    }

    func makeSampleSeries() -> Series<Double> {
        Series([1.0, 2.0, 3.0, 4.0, 5.0], index: ["a", "b", "c", "d", "e"], name: "vals")
    }

    // MARK: - 2.1: DataFrame.loc

    func testLocSingleLabel() {
        let df = makeSampleDF()
        let row = df.loc["r2"]
        XCTAssertEqual(row["a"], .float64(3.0))
        XCTAssertEqual(row["b"], .string("z"))
        XCTAssertEqual(row["c"], .int64(30))
    }

    func testLocMissingLabel() {
        let df = makeSampleDF()
        let row = df.loc["nonexistent"]
        XCTAssertTrue(row.isEmpty)
    }

    func testLocMultipleLabels() {
        let df = makeSampleDF()
        let result = df.loc[["r0", "r2", "r4"]]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.colCount, 3)
        XCTAssertEqual(result["a"]?.scalar(at: 0), .float64(1.0))
        XCTAssertEqual(result["a"]?.scalar(at: 1), .float64(3.0))
    }

    func testLocLabelSlice() {
        let df = makeSampleDF()
        let result = df.loc["r1"..."r3"]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.index.labels[0], "r1")
        XCTAssertEqual(result.index.labels[2], "r3")
    }

    func testLocBooleanMask() {
        let df = makeSampleDF()
        let result = df.loc[[true, false, true, false, true]]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.index.labels[0], "r0")
        XCTAssertEqual(result.index.labels[1], "r2")
        XCTAssertEqual(result.index.labels[2], "r4")
    }

    func testLocCallable() {
        let df = makeSampleDF()
        let result = df.loc { d in
            (0..<d.rowCount).map { i in
                (d["a"]?.scalar(at: i).doubleValue ?? 0) > 2.5
            }
        }
        XCTAssertEqual(result.rowCount, 3)
    }

    func testLocRowAndColumn() {
        let df = makeSampleDF()
        let scalar = df.loc["r2", "a"]
        XCTAssertEqual(scalar, .float64(3.0))
    }

    func testLocRowAndColumnList() {
        let df = makeSampleDF()
        let row = df.loc["r2", ["a", "c"]]
        XCTAssertEqual(row["a"], .float64(3.0))
        XCTAssertEqual(row["c"], .int64(30))
        XCTAssertNil(row["b"])
    }

    func testLocRowsAndColumnList() {
        let df = makeSampleDF()
        let result = df.loc[["r1", "r3"], ["a", "b"]]
        XCTAssertEqual(result.rowCount, 2)
        XCTAssertEqual(result.colCount, 2)
        XCTAssertTrue(result.columnNames.contains("a"))
        XCTAssertTrue(result.columnNames.contains("b"))
        XCTAssertFalse(result.columnNames.contains("c"))
    }

    func testLocSliceAndColumn() {
        let df = makeSampleDF()
        let series = df.loc["r1"..."r3", "c"]
        XCTAssertEqual(series.count, 3)
        XCTAssertEqual(series.scalar(at: 0), .int64(20))
        XCTAssertEqual(series.scalar(at: 1), .int64(30))
        XCTAssertEqual(series.scalar(at: 2), .int64(40))
    }

    func testLocSliceAndColumnSlice() {
        let df = makeSampleDF()
        let result = df.loc["r0"..."r2", "a"..."c"]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.colCount, 3)
    }

    func testLocAllRowsAndColumn() {
        let df = makeSampleDF()
        let series = df.loc[locAll, "a"]
        XCTAssertEqual(series.count, 5)
    }

    func testLocAllRowsAndColumnList() {
        let df = makeSampleDF()
        let result = df.loc[locAll, ["a", "b"]]
        XCTAssertEqual(result.rowCount, 5)
        XCTAssertEqual(result.colCount, 2)
    }

    func testLocBooleanMaskAndColumn() {
        let df = makeSampleDF()
        let mask = [true, false, true, false, true]
        let series = df.loc[mask, "a"]
        XCTAssertEqual(series.count, 3)
    }

    func testLocBooleanMaskAndColumns() {
        let df = makeSampleDF()
        let mask = [true, false, true, false, true]
        let result = df.loc[mask, ["a", "c"]]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.colCount, 2)
    }

    // MARK: - 2.1: Series.loc

    func testSeriesLocSingleLabel() {
        let s = makeSampleSeries()
        let val = s.loc["c"]
        XCTAssertEqual(val, 3.0)
    }

    func testSeriesLocMissingLabel() {
        let s = makeSampleSeries()
        let val = s.loc["z"]
        XCTAssertNil(val)
    }

    func testSeriesLocMultipleLabels() {
        let s = makeSampleSeries()
        let result = s.loc[["a", "c", "e"]]
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.values, [1.0, 3.0, 5.0])
    }

    func testSeriesLocSlice() {
        let s = makeSampleSeries()
        let result = s.loc["b"..."d"]
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.values, [2.0, 3.0, 4.0])
    }

    func testSeriesLocBooleanMask() {
        let s = makeSampleSeries()
        let result = s.loc[[true, false, true, false, true]]
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.values, [1.0, 3.0, 5.0])
    }

    func testSeriesLocCallable() {
        let s = makeSampleSeries()
        let result = s.loc { series in series.values.map { $0 > 2.5 } }
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.values, [3.0, 4.0, 5.0])
    }

    // MARK: - 2.1: Duplicate labels in loc

    func testLocDuplicateLabels() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "a")
        let df = DataFrame(cols: [("a", a)], index: Index(["x", "y", "x"]))
        let result = df.loc[["x"]]
        XCTAssertEqual(result.rowCount, 2)
        XCTAssertEqual(result["a"]?.scalar(at: 0), .float64(1.0))
        XCTAssertEqual(result["a"]?.scalar(at: 1), .float64(3.0))
    }

    // MARK: - 2.2: DataFrame.iloc

    func testILocSinglePosition() throws {
        let df = makeSampleDF()
        let row = try df.iloc[2]
        XCTAssertEqual(row["a"], .float64(3.0))
        XCTAssertEqual(row["b"], .string("z"))
    }

    func testILocOutOfBounds() {
        let df = makeSampleDF()
        XCTAssertThrowsError(try df.iloc[10])
    }

    func testILocMultiplePositions() throws {
        let df = makeSampleDF()
        let result = try df.iloc[[0, 2, 4]]
        XCTAssertEqual(result.rowCount, 3)
    }

    func testILocRange() throws {
        let df = makeSampleDF()
        let result = try df.iloc[1..<4]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.index.labels[0], "r1")
    }

    func testILocClosedRange() throws {
        let df = makeSampleDF()
        let result = try df.iloc[1...3]
        XCTAssertEqual(result.rowCount, 3)
    }

    func testILocPartialRangeFrom() throws {
        let df = makeSampleDF()
        let result = try df.iloc[2...]
        XCTAssertEqual(result.rowCount, 3)
    }

    func testILocBooleanMask() throws {
        let df = makeSampleDF()
        let result = try df.iloc[[true, false, true, false, true]]
        XCTAssertEqual(result.rowCount, 3)
    }

    func testILocCallable() throws {
        let df = makeSampleDF()
        let result = try df.iloc { d in
            (0..<d.rowCount).map { $0 % 2 == 0 }
        }
        XCTAssertEqual(result.rowCount, 3)
    }

    func testILocRowAndColumn() throws {
        let df = makeSampleDF()
        let scalar = try df.iloc[2, 1]
        XCTAssertEqual(scalar, .string("z"))
    }

    func testILocRowAndColumns() throws {
        let df = makeSampleDF()
        let row = try df.iloc[2, [0, 2]]
        XCTAssertEqual(row["a"], .float64(3.0))
        XCTAssertEqual(row["c"], .int64(30))
    }

    func testILocRowsAndColumn() throws {
        let df = makeSampleDF()
        let series = try df.iloc[[0, 2], 1]
        XCTAssertEqual(series.count, 2)
        XCTAssertEqual(series.scalar(at: 0), .string("x"))
    }

    func testILocRowsAndColumns() throws {
        let df = makeSampleDF()
        let result = try df.iloc[[0, 2], [0, 2]]
        XCTAssertEqual(result.rowCount, 2)
        XCTAssertEqual(result.colCount, 2)
    }

    func testILocRangeAndColumn() throws {
        let df = makeSampleDF()
        let series = try df.iloc[1..<4, 0]
        XCTAssertEqual(series.count, 3)
        XCTAssertEqual(series.scalar(at: 0), .float64(2.0))
    }

    func testILocRangeAndColumns() throws {
        let df = makeSampleDF()
        let result = try df.iloc[1..<4, [1, 2]]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.colCount, 2)
    }

    func testILocRangeAndColRange() throws {
        let df = makeSampleDF()
        let result = try df.iloc[0..<3, 0..<2]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.colCount, 2)
    }

    func testILocMaskAndColumn() throws {
        let df = makeSampleDF()
        let mask = [true, false, true, false, true]
        let filtered = try df.iloc[mask]
        let series = filtered["a"]!
        XCTAssertEqual(series.count, 3)
    }

    func testILocMaskAndColumns() throws {
        let df = makeSampleDF()
        let mask = [true, false, true, false, true]
        let filtered = try df.iloc[mask]
        let result = filtered[["a", "c"]]
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.colCount, 2)
    }

    // MARK: - 2.2: Series.iloc

    func testSeriesILocSingle() throws {
        let s = makeSampleSeries()
        let val = try s.iloc[2]
        XCTAssertEqual(val, 3.0)
    }

    func testSeriesILocOutOfBounds() {
        let s = makeSampleSeries()
        XCTAssertThrowsError(try s.iloc[10])
    }

    func testSeriesILocMultiple() throws {
        let s = makeSampleSeries()
        let result = try s.iloc[[0, 2, 4]]
        XCTAssertEqual(result.values, [1.0, 3.0, 5.0])
    }

    func testSeriesILocRange() throws {
        let s = makeSampleSeries()
        let result = try s.iloc[1..<4]
        XCTAssertEqual(result.values, [2.0, 3.0, 4.0])
    }

    func testSeriesILocBooleanMask() throws {
        let s = makeSampleSeries()
        let result = try s.iloc[[true, false, true, false, true]]
        XCTAssertEqual(result.values, [1.0, 3.0, 5.0])
    }

    func testSeriesILocCallable() throws {
        let s = makeSampleSeries()
        let result = try s.iloc { series in series.values.map { $0 > 2.5 } }
        XCTAssertEqual(result.values, [3.0, 4.0, 5.0])
    }

    // MARK: - 2.3: at / iat

    func testDataFrameAt() {
        let df = makeSampleDF()
        XCTAssertEqual(df.at["r0", "a"], .float64(1.0))
        XCTAssertEqual(df.at["r3", "b"], .string("w"))
        XCTAssertEqual(df.at["r4", "c"], .int64(50))
    }

    func testDataFrameAtMissing() {
        let df = makeSampleDF()
        XCTAssertEqual(df.at["nonexistent", "a"], .missing)
        XCTAssertEqual(df.at["r0", "nonexistent"], .missing)
    }

    func testDataFrameIAt() {
        let df = makeSampleDF()
        XCTAssertEqual(df.iat[0, 0], .float64(1.0))
        XCTAssertEqual(df.iat[1, 1], .string("y"))
        XCTAssertEqual(df.iat[4, 2], .int64(50))
    }

    func testDataFrameIAtOutOfBounds() {
        let df = makeSampleDF()
        XCTAssertEqual(df.iat[99, 0], .missing)
        XCTAssertEqual(df.iat[0, 99], .missing)
    }

    func testSeriesAt() {
        let s = makeSampleSeries()
        XCTAssertEqual(s.at["c"], 3.0)
        XCTAssertNil(s.at["z"])
    }

    func testSeriesIAt() {
        let s = makeSampleSeries()
        XCTAssertEqual(s.iat[0], 1.0)
        XCTAssertEqual(s.iat[4], 5.0)
        XCTAssertNil(s.iat[99])
    }

    // MARK: - 2.4: isin

    func testSeriesIsIn() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0], index: ["a", "b", "c", "d", "e"], name: "n")
        let result = s.isin([2.0, 4.0, 6.0])
        XCTAssertEqual(result.values, [false, true, false, true, false])
    }

    func testSeriesIsInStrings() {
        let s = Series(["apple", "banana", "cherry", "date"], index: ["a", "b", "c", "d"], name: "f")
        let result = s.isin(["apple", "cherry", "elderberry"])
        XCTAssertEqual(result.values, [true, false, true, false])
    }

    func testSeriesIsInEmpty() {
        let s = Series([1.0, 2.0, 3.0], name: "n")
        let result = s.isin([])
        XCTAssertEqual(result.values, [false, false, false])
    }

    func testDataFrameIsIn() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "x")
        let b = AnySeries.string(["a", "b", "c"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let result = df.isin([.float64(1.0), .float64(3.0), .string("b")])
        XCTAssertEqual(result["x"]?.scalar(at: 0), .bool(true))
        XCTAssertEqual(result["x"]?.scalar(at: 1), .bool(false))
        XCTAssertEqual(result["y"]?.scalar(at: 1), .bool(true))
    }

    // MARK: - 2.5: where / mask

    func testSeriesWhere() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0], name: "n")
        let cond = Series<Bool>([true, false, true, false, true], name: "c")
        let result = s.where(cond, other: -1.0)
        XCTAssertEqual(result.values, [1.0, -1.0, 3.0, -1.0, 5.0])
    }

    func testSeriesWhereCallable() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0], name: "n")
        let result = s.where(callable: { $0 > 3.0 }, other: 0.0)
        XCTAssertEqual(result.values, [0.0, 0.0, 0.0, 4.0, 5.0])
    }

    func testSeriesMask() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0], name: "n")
        let cond = Series<Bool>([true, false, true, false, true], name: "c")
        let result = s.mask(cond, other: -1.0)
        XCTAssertEqual(result.values, [-1.0, 2.0, -1.0, 4.0, -1.0])
    }

    func testSeriesMaskCallable() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0], name: "n")
        let result = s.mask(callable: { $0 < 3.0 }, other: 0.0)
        XCTAssertEqual(result.values, [0.0, 0.0, 3.0, 4.0, 5.0])
    }

    func testDataFrameWhere() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "x")
        let b = AnySeries.int64([10, 20, 30], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let condA = AnySeries.bool([true, false, true], name: "x")
        let condB = AnySeries.bool([false, true, false], name: "y")
        let cond = DataFrame(cols: [("x", condA), ("y", condB)])
        let result = df.where(cond, other: .int64(0))
        XCTAssertEqual(result["x"]?.scalar(at: 0), .float64(1.0))
        XCTAssertEqual(result["x"]?.scalar(at: 1), .float64(0.0))
        XCTAssertEqual(result["y"]?.scalar(at: 1), .int64(20))
        XCTAssertEqual(result["y"]?.scalar(at: 0), .int64(0))
    }

    func testDataFrameMask() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "x")
        let df = DataFrame(cols: [("x", a)])
        let condA = AnySeries.bool([true, false, true], name: "x")
        let cond = DataFrame(cols: [("x", condA)])
        let result = df.mask(cond, other: .float64(99.0))
        XCTAssertEqual(result["x"]?.scalar(at: 0), .float64(99.0))
        XCTAssertEqual(result["x"]?.scalar(at: 1), .float64(2.0))
        XCTAssertEqual(result["x"]?.scalar(at: 2), .float64(99.0))
    }

    // MARK: - 2.6: query

    func testQueryGreaterThan() throws {
        let a = AnySeries.float([1.0, 2.0, 3.0, 4.0, 5.0], name: "age")
        let df = DataFrame(cols: [("age", a)])
        let result = try df.query("age > 2")
        XCTAssertEqual(result.rowCount, 3)
    }

    func testQueryLessThan() throws {
        let a = AnySeries.float([1.0, 2.0, 3.0, 4.0, 5.0], name: "age")
        let df = DataFrame(cols: [("age", a)])
        let result = try df.query("age < 3")
        XCTAssertEqual(result.rowCount, 2)
    }

    func testQueryEquals() throws {
        let a = AnySeries.string(["a", "b", "a", "c", "a"], name: "name")
        let df = DataFrame(cols: [("name", a)])
        let result = try df.query("name == 'a'")
        XCTAssertEqual(result.rowCount, 3)
    }

    func testQueryNotEquals() throws {
        let a = AnySeries.int64([10, 20, 30, 20, 10], name: "val")
        let df = DataFrame(cols: [("val", a)])
        let result = try df.query("val != 20")
        XCTAssertEqual(result.rowCount, 3)
    }

    func testQueryAnd() throws {
        let a = AnySeries.float([1.0, 2.0, 3.0, 4.0, 5.0], name: "x")
        let b = AnySeries.string(["a", "b", "a", "b", "a"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let result = try df.query("x > 2 & y == 'b'")
        XCTAssertEqual(result.rowCount, 1)
        XCTAssertEqual(result["x"]?.scalar(at: 0), .float64(4.0))
    }

    func testQueryOr() throws {
        let a = AnySeries.float([1.0, 2.0, 3.0, 4.0, 5.0], name: "x")
        let df = DataFrame(cols: [("x", a)])
        let result = try df.query("x < 2 | x > 4")
        XCTAssertEqual(result.rowCount, 2)
    }

    func testQueryParentheses() throws {
        let a = AnySeries.float([1.0, 2.0, 3.0, 4.0, 5.0], name: "x")
        let b = AnySeries.string(["a", "a", "b", "b", "a"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let result = try df.query("(x > 2) & (y == 'a')")
        XCTAssertEqual(result.rowCount, 1)
        XCTAssertEqual(result["x"]?.scalar(at: 0), .float64(5.0))
    }

    func testQueryBooleanLiteral() throws {
        let a = AnySeries.bool([true, false, true, false, true], name: "flag")
        let df = DataFrame(cols: [("flag", a)])
        let result = try df.query("flag == true")
        XCTAssertEqual(result.rowCount, 3)
    }

    // MARK: - 2.7: sample

    func testSampleN() {
        let df = makeSampleDF()
        let sampled = df.sample(n: 3, seed: 42)
        XCTAssertEqual(sampled.rowCount, 3)
        XCTAssertEqual(sampled.colCount, 3)
    }

    func testSampleFrac() {
        let df = makeSampleDF()
        let sampled = df.sample(frac: 0.6, seed: 42)
        XCTAssertEqual(sampled.rowCount, 3)
    }

    func testSampleReplace() {
        let df = makeSampleDF()
        let sampled = df.sample(n: 10, replace: true, seed: 42)
        XCTAssertEqual(sampled.rowCount, 10)
    }

    func testSampleDeterministic() {
        let df = makeSampleDF()
        let s1 = df.sample(n: 100, replace: true, seed: 123)
        let s2 = df.sample(n: 100, replace: true, seed: 123)
        for i in 0..<100 {
            XCTAssertEqual(s1["a"]?.scalar(at: i), s2["a"]?.scalar(at: i))
        }
    }

    func testSampleEmpty() {
        let df = makeSampleDF()
        let sampled = df.sample(n: 0)
        XCTAssertEqual(sampled.rowCount, 0)
    }

    func testSeriesSample() {
        let s = makeSampleSeries()
        let result = s.sample(n: 3, seed: 42)
        XCTAssertEqual(result.count, 3)
    }

    func testSeriesSampleFrac() {
        let s = makeSampleSeries()
        let result = s.sample(frac: 0.4, seed: 42)
        XCTAssertEqual(result.count, 2)
    }

    // MARK: - 2.8: reindex / reindex_like / set_axis

    func testDataFrameReindexLabels() {
        let df = makeSampleDF()
        let result = df.reindex(labels: ["r2", "r0", "r4", "r99"], fillValue: .int64(-1))
        XCTAssertEqual(result.rowCount, 4)
        XCTAssertEqual(result.index.labels, ["r2", "r0", "r4", "r99"])
        XCTAssertEqual(result["a"]?.scalar(at: 0), .float64(3.0))
        XCTAssertEqual(result["c"]?.scalar(at: 3), .int64(-1))
    }

    func testDataFrameReindexColumns() {
        let df = makeSampleDF()
        let result = df.reindex(columns: ["c", "a", "new_col"])
        XCTAssertEqual(result.colCount, 3)
        XCTAssertEqual(result.columnNames, ["c", "a", "new_col"])
    }

    func testDataFrameReindexLike() {
        let df1 = makeSampleDF()
        let a2 = AnySeries.float([10.0, 20.0], name: "a")
        let c2 = AnySeries.int64([100, 200], name: "c")
        let df2 = DataFrame(cols: [("a", a2), ("c", c2)], index: Index(["r1", "r3"]))
        let result = df1.reindex_like(df2)
        XCTAssertEqual(result.rowCount, 2)
        XCTAssertEqual(result.colCount, 2)
    }

    func testDataFrameSetAxisIndex() {
        let df = makeSampleDF()
        let result = df.set_axis(labels: ["i0", "i1", "i2", "i3", "i4"])
        XCTAssertEqual(result.index.labels, ["i0", "i1", "i2", "i3", "i4"])
        XCTAssertEqual(result.rowCount, 5)
    }

    func testDataFrameSetAxisColumns() {
        let df = makeSampleDF()
        let result = df.set_axis(labels: ["col_a", "col_b", "col_c"], axis: .columns)
        XCTAssertEqual(result.columnNames, ["col_a", "col_b", "col_c"])
    }

    func testSeriesReindex() {
        let s = makeSampleSeries()
        let result = s.reindex(labels: ["c", "a", "z"], fillValue: -1.0)
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.index.labels, ["c", "a", "z"])
        XCTAssertEqual(result.values, [3.0, 1.0, -1.0])
    }

    func testSeriesReindexLike() {
        let s1 = makeSampleSeries()
        let s2 = Series([10.0, 20.0, 30.0], index: ["a", "c", "e"], name: "other")
        let result = s1.reindex_like(s2)
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.index.labels, ["a", "c", "e"])
    }

    func testSeriesSetAxis() {
        let s = makeSampleSeries()
        let result = s.set_axis(labels: ["x0", "x1", "x2", "x3", "x4"])
        XCTAssertEqual(result.index.labels, ["x0", "x1", "x2", "x3", "x4"])
        XCTAssertEqual(result.values, [1.0, 2.0, 3.0, 4.0, 5.0])
    }

    // MARK: - 2.9: drop / rename

    func testDataFrameDropRows() {
        let df = makeSampleDF()
        let result = df.drop(labels: ["r1", "r3"])
        XCTAssertEqual(result.rowCount, 3)
        XCTAssertEqual(result.index.labels, ["r0", "r2", "r4"])
        XCTAssertEqual(result["a"]?.scalar(at: 0), .float64(1.0))
        XCTAssertEqual(result["a"]?.scalar(at: 1), .float64(3.0))
    }

    func testDataFrameDropColumns() {
        let df = makeSampleDF()
        let result = df.drop(labels: ["b"], axis: .columns)
        XCTAssertEqual(result.colCount, 2)
        XCTAssertEqual(result.columnNames, ["a", "c"])
        XCTAssertNil(result["b"])
    }

    func testDataFrameRenameIndex() {
        let df = makeSampleDF()
        let result = df.rename(mapper: ["r0": "row0", "r1": "row1"])
        XCTAssertEqual(result.index.labels[0], "row0")
        XCTAssertEqual(result.index.labels[1], "row1")
        XCTAssertEqual(result.index.labels[2], "r2")
    }

    func testDataFrameRenameColumns() {
        let df = makeSampleDF()
        let result = df.rename(columns: ["a": "col_a", "b": "col_b"])
        XCTAssertEqual(result.columnNames, ["col_a", "col_b", "c"])
        XCTAssertNotNil(result["col_a"])
        XCTAssertNil(result["a"])
    }

    func testDataFrameRenameBoth() {
        let df = makeSampleDF()
        let result = df.rename(columns: ["a": "A"], index: ["r0": "R0"])
        XCTAssertEqual(result.columnNames, ["A", "b", "c"])
        XCTAssertEqual(result.index.labels[0], "R0")
    }

    func testSeriesDrop() {
        let s = makeSampleSeries()
        let result = s.drop(labels: ["b", "d"])
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result.index.labels, ["a", "c", "e"])
        XCTAssertEqual(result.values, [1.0, 3.0, 5.0])
    }

    func testSeriesDropAll() {
        let s = makeSampleSeries()
        let result = s.drop(labels: ["a", "b", "c", "d", "e"])
        XCTAssertEqual(result.count, 0)
    }

    func testSeriesRename() {
        let s = makeSampleSeries()
        let result = s.rename(["a": "alpha", "b": "beta"])
        XCTAssertEqual(result.index.labels, ["alpha", "beta", "c", "d", "e"])
        XCTAssertEqual(result.values, [1.0, 2.0, 3.0, 4.0, 5.0])
    }
}
