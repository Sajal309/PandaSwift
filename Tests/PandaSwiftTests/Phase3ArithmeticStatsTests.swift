import XCTest
@testable import PandaSwift

final class Phase3ArithmeticStatsTests: XCTestCase {

    // MARK: - 3.1 DataFrame Arithmetic

    func makeArithDF() -> DataFrame {
        DataFrame([
            "a": AnySeries(Series([1.0, 2.0, 3.0])),
            "b": AnySeries(Series([10.0, 20.0, 30.0])),
            "c": AnySeries(Series(["x", "y", "z"])),
        ])
    }

    func testDataFrameAddScalar() {
        let df = makeArithDF()
        let result = df + 5.0
        let a: Series<Double> = result["a"]!.cast()!
        let b: Series<Double> = result["b"]!.cast()!
        XCTAssertEqual(a.values, [6.0, 7.0, 8.0])
        XCTAssertEqual(b.values, [15.0, 25.0, 35.0])
    }

    func testDataFrameSubScalar() {
        let df = makeArithDF()
        let result = df - 5.0
        let a: Series<Double> = result["a"]!.cast()!
        XCTAssertEqual(a.values, [-4.0, -3.0, -2.0])
    }

    func testDataFrameMulScalar() {
        let df = makeArithDF()
        let result = df * 2.0
        let a: Series<Double> = result["a"]!.cast()!
        XCTAssertEqual(a.values, [2.0, 4.0, 6.0])
    }

    func testDataFrameDivScalar() {
        let df = makeArithDF()
        let result = df / 2.0
        let a: Series<Double> = result["a"]!.cast()!
        XCTAssertEqual(a.values, [0.5, 1.0, 1.5])
    }

    func testDataFrameAddDataFrame() {
        let df1 = DataFrame([
            "a": AnySeries(Series([1.0, 2.0, 3.0])),
            "b": AnySeries(Series([10.0, 20.0, 30.0])),
        ])
        let df2 = DataFrame([
            "a": AnySeries(Series([0.5, 1.5, 2.5])),
            "b": AnySeries(Series([5.0, 15.0, 25.0])),
        ])
        let result = df1 + df2
        let a: Series<Double> = result["a"]!.cast()!
        let b: Series<Double> = result["b"]!.cast()!
        XCTAssertEqual(a.values, [1.5, 3.5, 5.5])
        XCTAssertEqual(b.values, [15.0, 35.0, 55.0])
    }

    func testDataFrameArithmeticIndexAlignment() {
        let df1 = DataFrame([
            "a": AnySeries(Series([1.0, 2.0, 3.0])),
        ], index: Index(["x", "y", "z"]))
        let df2 = DataFrame([
            "a": AnySeries(Series([10.0, 20.0])),
        ], index: Index(["y", "z"]))
        let result = df1 + df2
        let a = result["a"]!
        let vals = (0..<a.count).map { a.scalar(at: $0) }
        XCTAssertTrue(vals[0].isMissing)
        XCTAssertEqual(vals[1].doubleValue, 12.0)
        XCTAssertEqual(vals[2].doubleValue, 23.0)
    }

    func testDataFrameAddSeries() {
        let df = makeArithDF()
        let s = Series<Double>([0.1, 0.2, 0.3])
        let result = df + s
        let a: Series<Double> = result["a"]!.cast()!
        let b: Series<Double> = result["b"]!.cast()!
        XCTAssertEqual(a.values, [1.1, 2.2, 3.3])
        XCTAssertEqual(b.values, [10.1, 20.2, 30.3])
    }

    func testDataFrameArithmeticSkipsNonNumeric() {
        let df = makeArithDF()
        let result = df + 5.0
        let c: Series<String> = result["c"]!.cast()!
        XCTAssertEqual(c.values, ["x", "y", "z"])
    }

    func testDataFrameArithmeticMissingValues() {
        let df1 = DataFrame([
            "a": AnySeries(Series<Double>([1.0, .nan, 3.0])),
        ])
        let df2 = DataFrame([
            "a": AnySeries(Series([10.0, 20.0, 30.0])),
        ])
        let result = df1 + df2
        let a = result["a"]!
        let s0 = a.scalar(at: 0)
        let s1 = a.scalar(at: 1)
        let s2 = a.scalar(at: 2)
        XCTAssertEqual(s0.doubleValue, 11.0)
        XCTAssertTrue(s1.isMissing)
        XCTAssertEqual(s2.doubleValue, 33.0)
    }

    // MARK: - 3.2 skew(), kurtosis()

    func testSeriesSkew() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let sk = s.skew()
        XCTAssertEqual(sk, 0.0, accuracy: 1e-10)
    }

    func testSeriesSkewPositive() {
        let s = Series([1.0, 1.0, 1.0, 1.0, 10.0])
        let sk = s.skew()
        XCTAssertGreaterThan(sk, 1.0)
    }

    func testSeriesKurtosis() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let k = s.kurtosis()
        XCTAssertEqual(k, -1.2, accuracy: 1e-10)
    }

    func testSeriesSkewSkipnaFalse() {
        let s = Series<Double>([1.0, 2.0, .nan, 4.0])
        let sk = s.skew(skipna: false)
        XCTAssertTrue(sk.isNaN)
    }

    func testSeriesSkewSkipnaTrue() {
        let s = Series<Double>([1.0, 2.0, .nan, 4.0])
        let sk = s.skew(skipna: true)
        XCTAssertFalse(sk.isNaN)
    }

    func testSeriesSkewInsufficientData() {
        let s = Series([1.0, 2.0])
        XCTAssertTrue(s.skew().isNaN)
    }

    func testSeriesKurtosisInsufficientData() {
        let s = Series([1.0, 2.0, 3.0])
        XCTAssertTrue(s.kurtosis().isNaN)
    }

    func testDataFrameSkew() {
        let df = DataFrame([
            "a": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
            "b": AnySeries(Series([10.0, 20.0, 30.0, 40.0, 50.0])),
            "c": AnySeries(Series(["x", "y", "z", "w", "v"])),
        ])
        let sk = df.skew()
        XCTAssertNotNil(sk)
        XCTAssertEqual(sk!.colCount, 2)
        XCTAssertTrue(sk!.columnNames.contains("a"))
        XCTAssertTrue(sk!.columnNames.contains("b"))
    }

    func testDataFrameKurtosis() {
        let df = DataFrame([
            "a": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
        ])
        let ku = df.kurtosis()
        XCTAssertNotNil(ku)
    }

    // MARK: - 3.3 quantile(), mode()

    func testSeriesQuantile() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        XCTAssertEqual(s.quantile(q: 0.0), 1.0)
        XCTAssertEqual(s.quantile(q: 0.5), 3.0)
        XCTAssertEqual(s.quantile(q: 1.0), 5.0)
    }

    func testSeriesQuantileQuartiles() {
        let s = Series([10.0, 20.0, 30.0, 40.0, 50.0])
        XCTAssertEqual(s.quantile(q: 0.25), 20.0, accuracy: 1e-10)
        XCTAssertEqual(s.quantile(q: 0.75), 40.0, accuracy: 1e-10)
    }

    func testSeriesQuantileInterpolation() {
        let s = Series([1.0, 2.0, 3.0, 4.0])
        XCTAssertEqual(s.quantile(q: 0.5), 2.5, accuracy: 1e-10)
    }

    func testSeriesQuantileOutOfRange() {
        let s = Series([1.0, 2.0, 3.0])
        XCTAssertTrue(s.quantile(q: -0.1).isNaN)
        XCTAssertTrue(s.quantile(q: 1.1).isNaN)
    }

    func testSeriesMode() {
        let s = Series([1, 1, 2, 2, 2, 3])
        let modes = s.mode()
        XCTAssertEqual(modes, [2])
    }

    func testSeriesModeMultiple() {
        let s = Series([1, 1, 2, 2, 3])
        let modes = s.mode()
        XCTAssertEqual(modes.sorted(), [1, 2])
    }

    func testSeriesModeString() {
        let s = Series(["a", "b", "a", "c", "a"])
        let modes = s.mode()
        XCTAssertEqual(modes, ["a"])
    }

    func testSeriesModeAllUnique() {
        let s = Series([1, 2, 3, 4, 5])
        let modes = s.mode()
        XCTAssertEqual(modes.count, 5)
    }

    // MARK: - 3.4 DataFrame Reductions

    func makeMixedDF() -> DataFrame {
        DataFrame([
            "num1": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
            "num2": AnySeries(Series([10.0, 20.0, 30.0, 40.0, 50.0])),
            "str": AnySeries(Series(["a", "b", "c", "d", "e"])),
            "bool": AnySeries(Series([true, false, true, false, true])),
        ])
    }

    func testDataFrameAll() {
        let df = makeMixedDF()
        let result = df.all()!
        let bcol: Series<Bool> = result["bool"]!.cast()!
        XCTAssertEqual(bcol[0], false)
    }

    func testDataFrameAllAllTrue() {
        let df = DataFrame([
            "b": AnySeries(Series([true, true, true])),
        ])
        let result = df.all()!
        let bcol: Series<Bool> = result["b"]!.cast()!
        XCTAssertEqual(bcol[0], true)
    }

    func testDataFrameAny() {
        let df = DataFrame([
            "b": AnySeries(Series([false, false, true])),
        ])
        let result = df.any()!
        let bcol: Series<Bool> = result["b"]!.cast()!
        XCTAssertEqual(bcol[0], true)
    }

    func testDataFrameAnyAllFalse() {
        let df = DataFrame([
            "b": AnySeries(Series([false, false, false])),
        ])
        let result = df.any()!
        let bcol: Series<Bool> = result["b"]!.cast()!
        XCTAssertEqual(bcol[0], false)
    }

    func testDataFrameProd() {
        let df = DataFrame([
            "n": AnySeries(Series([1.0, 2.0, 3.0, 4.0])),
        ])
        let result = df.prod()!
        let col: Series<Double> = result["n"]!.cast()!
        XCTAssertEqual(col[0], 24.0)
    }

    func testDataFrameVar() {
        let df = DataFrame([
            "n": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
        ])
        let result = df.var_()!
        let col: Series<Double> = result["n"]!.cast()!
        XCTAssertEqual(col[0], 2.5, accuracy: 1e-10)
    }

    func testDataFrameSem() {
        let df = DataFrame([
            "n": AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0])),
        ])
        let result = df.sem()!
        let col: Series<Double> = result["n"]!.cast()!
        let expected = sqrt(2.5) / sqrt(5.0)
        XCTAssertEqual(col[0], expected, accuracy: 1e-10)
    }

    func testDataFrameIdxmin() {
        let df = DataFrame([
            "a": AnySeries(Series([5.0, 3.0, 4.0, 1.0, 2.0])),
        ])
        let result = df.idxmin()!
        let col: Series<String> = result["a"]!.cast()!
        XCTAssertEqual(col[0], df.index.label(at: 3))
    }

    func testDataFrameIdxmax() {
        let df = DataFrame([
            "a": AnySeries(Series([5.0, 3.0, 4.0, 1.0, 2.0])),
        ])
        let result = df.idxmax()!
        let col: Series<String> = result["a"]!.cast()!
        XCTAssertEqual(col[0], df.index.label(at: 0))
    }

    func testDataFrameIdxminSkipna() {
        let df = DataFrame([
            "a": AnySeries(Series<Double>([5.0, .nan, 1.0])),
        ])
        let result = df.idxmin(skipna: true)!
        let col: Series<String> = result["a"]!.cast()!
        XCTAssertEqual(col[0], df.index.label(at: 2))
    }

    func testDataFrameSumWithMissing() {
        let df = DataFrame([
            "a": AnySeries(Series<Double>([1.0, .nan, 3.0])),
        ])
        let result = df.sum(skipna: true)!
        let col: Series<Double> = result["a"]!.cast()!
        XCTAssertEqual(col[0], 4.0)
    }

    func testDataFrameSumSkipnaFalse() {
        let df = DataFrame([
            "a": AnySeries(Series<Double>([1.0, .nan, 3.0])),
        ])
        let result = df.sum(skipna: false)!
        let col: Series<Double> = result["a"]!.cast()!
        XCTAssertTrue(col[0].isNaN)
    }

    func testDataFrameNumericOnly() {
        let df = makeMixedDF()
        let result = df.sum(numericOnly: true)!
        XCTAssertFalse(result.columnNames.contains("str"))
        XCTAssertFalse(result.columnNames.contains("bool"))
        XCTAssertTrue(result.columnNames.contains("num1"))
    }

    func testDataFrameNumericOnlyFalse() {
        let df = makeMixedDF()
        let result = df.all(numericOnly: false)!
        XCTAssertTrue(result.columnNames.contains("str"))
        XCTAssertTrue(result.columnNames.contains("bool"))
    }

    func testDataFrameAllColumnsNumeric() {
        let df = makeMixedDF()
        let result = df.sum()!
        XCTAssertEqual(result.colCount, 2)
    }

    // MARK: - 3.5 autocorr()

    func testAutocorrLag1() {
        let s = Series([1.0, 2.0, 1.0, 2.0, 1.0, 2.0])
        let ac = s.autocorr(lag: 1)
        XCTAssertLessThan(ac, 0.0)
    }

    func testAutocorrLag0() {
        let s = Series([1.0, 2.0, 3.0, 4.0])
        let ac = s.autocorr(lag: 0)
        XCTAssertEqual(ac, 1.0, accuracy: 1e-10)
    }

    func testAutocorrInsufficientData() {
        let s = Series([1.0])
        XCTAssertTrue(s.autocorr(lag: 1).isNaN)
    }

    func testAutocorrConstantSeries() {
        let s = Series([5.0, 5.0, 5.0, 5.0])
        XCTAssertTrue(s.autocorr(lag: 1).isNaN)
    }

    func testAutocorrWithMissing() {
        let s = Series<Double>([1.0, .nan, 3.0, 4.0, 5.0])
        let ac = s.autocorr(lag: 1, skipna: true)
        XCTAssertFalse(ac.isNaN)
    }

    // MARK: - 3.6 cov(), corrwith()

    func testSeriesCov() {
        let a = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let b = Series([5.0, 4.0, 3.0, 2.0, 1.0])
        let c = a.cov(b)
        XCTAssertEqual(c, -2.5, accuracy: 1e-10)
    }

    func testSeriesCovPositive() {
        let a = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let b = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let c = a.cov(b)
        XCTAssertEqual(c, 2.5, accuracy: 1e-10)
    }

    func testSeriesCovIndexAlignment() {
        let a = Series([1.0, 2.0, 3.0], index: ["x", "y", "z"])
        let b = Series([10.0, 20.0], index: ["y", "z"])
        let c = a.cov(b)
        XCTAssertTrue(c.isNaN)
    }

    func testDataFrameCorrwith() {
        let df = DataFrame(cols: [
            ("a", AnySeries(Series([1.0, 2.0, 3.0, 4.0, 5.0]))),
            ("b", AnySeries(Series([5.0, 4.0, 3.0, 2.0, 1.0]))),
            ("c", AnySeries(Series(["x", "y", "z", "w", "v"]))),
        ])
        let s = Series<Double>([1.0, 2.0, 3.0, 4.0, 5.0])
        let result = df.corrwith(s)
        XCTAssertNotNil(result)
        let corrA: Double? = result!["a"]
        let corrB: Double? = result!["b"]
        XCTAssertNotNil(corrA)
        XCTAssertNotNil(corrB)
        XCTAssertEqual(corrA!, 1.0, accuracy: 1e-10)
        XCTAssertEqual(corrB!, -1.0, accuracy: 1e-10)
    }

    // MARK: - 3.7 round(), clip()

    func testRound() {
        let s = Series([1.234, 5.678, 9.999])
        let r = s.round(decimals: 2)
        XCTAssertEqual(r.values, [1.23, 5.68, 10.0])
    }

    func testRoundZeroDecimals() {
        let s = Series([1.4, 2.6, 3.5])
        let r = s.round()
        XCTAssertEqual(r.values, [1.0, 3.0, 4.0])
    }

    func testRoundNegativeDecimals() {
        let s = Series([123.0, 456.0, 789.0])
        let r = s.round(decimals: -1)
        XCTAssertEqual(r.values, [120.0, 460.0, 790.0])
    }

    func testClipLowerOnly() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let c = s.clip(lower: 3.0)
        let vals = c.values
        XCTAssertEqual(vals[0], 3.0)
        XCTAssertEqual(vals[1], 3.0)
        XCTAssertEqual(vals[2], 3.0)
        XCTAssertEqual(vals[3], 4.0)
        XCTAssertEqual(vals[4], 5.0)
    }

    func testClipUpperOnly() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let c = s.clip(upper: 3.0)
        let vals = c.values
        XCTAssertEqual(vals[0], 1.0)
        XCTAssertEqual(vals[2], 3.0)
        XCTAssertEqual(vals[4], 3.0)
    }

    func testClipBoth() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let c = s.clip(lower: 2.0, upper: 4.0)
        let vals = c.values
        XCTAssertEqual(vals[0], 2.0)
        XCTAssertEqual(vals[2], 3.0)
        XCTAssertEqual(vals[4], 4.0)
    }

    func testClipWithMissing() {
        let s = Series<Double>([1.0, .nan, 5.0])
        let c = s.clip(lower: 2.0, upper: 4.0)
        let vals = c.values
        XCTAssertEqual(vals[0], 2.0)
        XCTAssertTrue(vals[1].isNaN)
        XCTAssertEqual(vals[2], 4.0)
    }

    // MARK: - 3.8 interpolate(), ffill(), bfill()

    func testFfill() {
        let s = Series<Double>([1.0, .nan, .nan, 4.0, 5.0])
        let f = s.ffill()
        XCTAssertEqual(f.values[0], 1.0)
        XCTAssertEqual(f.values[1], 1.0)
        XCTAssertEqual(f.values[2], 1.0)
        XCTAssertEqual(f.values[3], 4.0)
        XCTAssertEqual(f.values[4], 5.0)
    }

    func testBfill() {
        let s = Series<Double>([1.0, .nan, .nan, 4.0, 5.0])
        let b = s.bfill()
        XCTAssertEqual(b.values[0], 1.0)
        XCTAssertEqual(b.values[1], 4.0)
        XCTAssertEqual(b.values[2], 4.0)
        XCTAssertEqual(b.values[3], 4.0)
        XCTAssertEqual(b.values[4], 5.0)
    }

    func testFfillAllMissing() {
        let s = Series<Double>([.nan, .nan, .nan])
        let f = s.ffill()
        XCTAssertTrue(f.values[0].isNaN)
        XCTAssertTrue(f.values[2].isNaN)
    }

    func testBfillLeadingNaN() {
        let s = Series<Double>([.nan, .nan, 3.0])
        let b = s.bfill()
        XCTAssertEqual(b.values[0], 3.0)
        XCTAssertEqual(b.values[1], 3.0)
        XCTAssertEqual(b.values[2], 3.0)
    }

    func testInterpolateLinear() {
        let s = Series<Double>([1.0, .nan, .nan, 4.0])
        let interp = s.interpolate(method: .linear)
        XCTAssertEqual(interp.values[0], 1.0)
        XCTAssertEqual(interp.values[1], 2.0, accuracy: 1e-10)
        XCTAssertEqual(interp.values[2], 3.0, accuracy: 1e-10)
        XCTAssertEqual(interp.values[3], 4.0)
    }

    func testInterpolateLinearEdgeNaN() {
        let s = Series<Double>([.nan, 2.0, 3.0])
        let interp = s.interpolate(method: .linear)
        XCTAssertTrue(interp.values[0].isNaN)
        XCTAssertEqual(interp.values[1], 2.0)
        XCTAssertEqual(interp.values[2], 3.0)
    }

    func testInterpolateSpline() {
        let s = Series<Double>([1.0, .nan, 3.0, .nan, 5.0])
        let interp = s.interpolate(method: .spline)
        XCTAssertEqual(interp.values[0], 1.0)
        XCTAssertEqual(interp.values[2], 3.0)
        XCTAssertEqual(interp.values[4], 5.0)
    }

    func testInterpolateTime() {
        let s = Series<Double>([1.0, .nan, 3.0, .nan, 5.0])
        let interp = s.interpolate(method: .time)
        XCTAssertEqual(interp.values[0], 1.0)
        XCTAssertEqual(interp.values[2], 3.0)
        XCTAssertEqual(interp.values[4], 5.0)
        XCTAssertFalse(interp.values[1].isNaN)
    }

    // MARK: - 3.9 replace()

    func testDataFrameReplaceScalar() {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2, 3, 2, 1])),
        ])
        let result = df.replace(toReplace: PandasScalar.int(2), value: PandasScalar.int(99))
        let col: Series<Int> = result["a"]!.cast()!
        XCTAssertEqual(col.values, [1, 99, 3, 99, 1])
    }

    func testDataFrameReplaceDict() {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2, 3])),
            "b": AnySeries(Series([10, 20, 30])),
        ])
        let mapping: [String: [PandasScalar: PandasScalar]] = [
            "a": [PandasScalar.int(1): PandasScalar.int(100)],
            "b": [PandasScalar.int(20): PandasScalar.int(200)],
        ]
        let result = df.replace(mapping)
        let a: Series<Int> = result["a"]!.cast()!
        let b: Series<Int> = result["b"]!.cast()!
        XCTAssertEqual(a.values, [100, 2, 3])
        XCTAssertEqual(b.values, [10, 200, 30])
    }

    func testDataFrameReplaceGlobalMapping() {
        let df = DataFrame([
            "a": AnySeries(Series([1, 2, 3])),
            "b": AnySeries(Series([1, 2, 3])),
        ])
        let result = df.replace([PandasScalar.int(1): PandasScalar.int(999)])
        let a: Series<Int> = result["a"]!.cast()!
        let b: Series<Int> = result["b"]!.cast()!
        XCTAssertEqual(a.values, [999, 2, 3])
        XCTAssertEqual(b.values, [999, 2, 3])
    }

    func testSeriesReplace() {
        let s = Series([1, 2, 3, 2, 1])
        let r = s.replace(toReplace: 2, value: 99)
        XCTAssertEqual(r.values, [1, 99, 3, 99, 1])
    }

    func testSeriesReplaceDict() {
        let s = Series(["a", "b", "c", "b"])
        let r = s.replace(["b": "x"])
        XCTAssertEqual(r.values, ["a", "x", "c", "x"])
    }

    // MARK: - 3.10 skipna/numericOnly edge cases

    func testSeriesMeanSkipnaFalse() {
        let s = Series([1.0, 2.0, 3.0])
        XCTAssertEqual(s.mean(skipna: false), 2.0)
    }

    func testSeriesMeanSkipnaFalseWithNA() {
        let s = Series<Double>([1.0, .nan, 3.0])
        XCTAssertTrue(s.mean(skipna: false).isNaN)
    }

    func testSeriesStdSkipnaFalse() {
        let s = Series([1.0, 2.0, 3.0])
        let v = s.std(skipna: false)
        XCTAssertEqual(v, 1.0, accuracy: 1e-10)
    }

    func testSeriesMedianSkipnaFalse() {
        let s = Series<Double>([1.0, .nan, 3.0])
        XCTAssertTrue(s.median(skipna: false).isNaN)
    }

    func testSeriesSumSkipnaFalseWithMissing() {
        let s = Series<Double>([1.0, .nan, 3.0])
        XCTAssertTrue(s.sum(skipna: false).isNaN)
    }

    func testMixedDtypeDataFrame() {
        let df = DataFrame([
            "ints": AnySeries(Series([1, 2, 3, 4, 5])),
            "floats": AnySeries(Series([1.5, 2.5, 3.5, 4.5, 5.5])),
            "nullable": AnySeries(Series<Double>([1.0, .nan, 3.0, .nan, 5.0])),
            "strings": AnySeries(Series(["a", "b", "c", "d", "e"])),
            "bools": AnySeries(Series([true, false, true, false, true])),
        ])
        let result = df.sum()!
        XCTAssertEqual(result.colCount, 3)
        XCTAssertTrue(result.columnNames.contains("ints"))
        XCTAssertTrue(result.columnNames.contains("floats"))
        XCTAssertFalse(result.columnNames.contains("strings"))
    }

    func testAllMissingColumn() {
        let df = DataFrame([
            "a": AnySeries(Series<Double>([.nan, .nan, .nan])),
        ])
        let sumResult = df.sum(skipna: true)!
        let col: Series<Double> = sumResult["a"]!.cast()!
        XCTAssertEqual(col[0], 0.0)

        let meanResult = df.mean()!
        let mcol: Series<Double> = meanResult["a"]!.cast()!
        XCTAssertTrue(mcol[0].isNaN)
    }

    func testEmptyDataFrame() {
        let df = DataFrame()
        XCTAssertNil(df.sum())
        XCTAssertNil(df.mean())
    }

    func testAxis0Alignment() {
        let df1 = DataFrame([
            "a": AnySeries(Series([1.0, 2.0, 3.0])),
        ], index: Index(["x", "y", "z"]))
        let df2 = DataFrame([
            "a": AnySeries(Series([10.0, 20.0])),
        ], index: Index(["y", "z"]))
        let result = df1 + df2
        let a = result["a"]!
        let scalars = (0..<a.count).map { a.scalar(at: $0) }
        XCTAssertTrue(scalars[0].isMissing)
        XCTAssertEqual(scalars[1].doubleValue, 12.0)
        XCTAssertEqual(scalars[2].doubleValue, 23.0)
        XCTAssertEqual(result.index.labels, ["x", "y", "z"])
    }
}
