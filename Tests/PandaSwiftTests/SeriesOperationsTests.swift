import XCTest
@testable import PandaSwift

final class SeriesOperationsTests: XCTestCase {

    func testComparisonLessThanScalar() {
        let s = Series([10, 20, 30, 40, 50])
        let result = s < 30
        XCTAssertEqual(result.values, [true, true, false, false, false])
        XCTAssertEqual(result.dtype, .bool(nullable: false))
    }

    func testComparisonGreaterThanScalar() {
        let s = Series([10, 20, 30, 40, 50])
        let result = s > 25
        XCTAssertEqual(result.values, [false, false, true, true, true])
    }

    func testComparisonEqualToScalar() {
        let s = Series([10, 20, 30])
        let result = s == 20
        XCTAssertEqual(result.values, [false, true, false])
    }

    func testComparisonNotEqualToScalar() {
        let s = Series([10, 20, 30])
        let result = s != 20
        XCTAssertEqual(result.values, [true, false, true])
    }

    func testComparisonSeriesToSeries() {
        let a = Series([10, 20, 30])
        let b = Series([5, 20, 35])
        let result = a > b
        XCTAssertEqual(result.values, [true, false, false])
    }

    func testComparisonStringSeries() {
        let s = Series(["a", "b", "c", "d"])
        let result = s < "c"
        XCTAssertEqual(result.values, [true, true, false, false])
    }

    func testComparisonBoolSeries() {
        let s = Series([true, false, true])
        let result = s == true
        XCTAssertEqual(result.values, [true, false, true])
    }

    func testComparisonPreservesIndex() {
        let s = Series([10, 20, 30], index: ["x", "y", "z"])
        let result = s > 15
        XCTAssertEqual(result.index.labels, ["x", "y", "z"])
    }

    func testArithmeticAddScalar() {
        let s = Series([1, 2, 3])
        let result = s + 10
        XCTAssertEqual(result.values, [11, 12, 13])
    }

    func testArithmeticMultiplyScalar() {
        let s = Series([1, 2, 3])
        let result = s * 5
        XCTAssertEqual(result.values, [5, 10, 15])
    }

    func testArithmeticSubtractScalar() {
        let s = Series([10, 20, 30])
        let result = s - 5
        XCTAssertEqual(result.values, [5, 15, 25])
    }

    func testArithmeticDivideInt() {
        let s = Series([10, 20, 30])
        let result = s / 2
        XCTAssertEqual(result.values, [5, 10, 15])
    }

    func testArithmeticDivideDouble() {
        let s = Series([10.0, 20.0, 30.0])
        let result = s / 2.0
        XCTAssertEqual(result.values, [5.0, 10.0, 15.0])
    }

    func testArithmeticSeriesToSeries() {
        let a = Series([1, 2, 3])
        let b = Series([10, 20, 30])
        let result = a + b
        XCTAssertEqual(result.values, [11, 22, 33])
    }

    func testArithmeticPreservesName() {
        let s = Series([1, 2, 3], name: "test")
        let result = s + 5
        XCTAssertEqual(result.name, "test")
    }

    func testSum() {
        XCTAssertEqual(Series([1, 2, 3, 4]).sum(), 10)
        XCTAssertEqual(Series([1.5, 2.5]).sum(), 4.0)
    }

    func testMean() {
        XCTAssertEqual(Series([1, 2, 3, 4]).mean(), 2.5)
        XCTAssertEqual(Series([10.0, 20.0]).mean(), 15.0)
    }

    func testStd() {
        let s = Series([2.0, 4.0, 6.0])
        let sstd = s.std()
        XCTAssertEqual(sstd, 2.0, accuracy: 1e-10)
    }

    func testStdDoubleDDof() {
        let s = Series([2.0, 4.0, 6.0])
        let sstd0 = s.std(ddof: 0)
        let expected = sqrt((4.0 + 0.0 + 4.0) / 3.0)
        XCTAssertEqual(sstd0, expected, accuracy: 1e-10)
    }

    func testMedian() {
        XCTAssertEqual(Series([1, 3, 2]).median(), 2.0)
        XCTAssertEqual(Series([1, 2, 3, 4]).median(), 2.5)
    }

    func testMin() {
        XCTAssertEqual(Series([10, 5, 30, 20]).min(), 5)
    }

    func testMax() {
        XCTAssertEqual(Series([10, 5, 30, 20]).max(), 30)
    }

    func testMinMaxString() {
        let s = Series(["apple", "banana", "cherry"])
        XCTAssertEqual(s.min(), "apple")
        XCTAssertEqual(s.max(), "cherry")
    }

    func testSortValues() {
        let s = Series([30, 10, 20])
        XCTAssertEqual(s.sortValues().values, [10, 20, 30])
        XCTAssertEqual(s.sortValues(ascending: false).values, [30, 20, 10])
    }

    func testValueCounts() {
        let s = Series(["a", "b", "a", "c", "a", "b"])
        let counts = s.valueCounts()
        XCTAssertEqual(counts["a"], 3)
        XCTAssertEqual(counts["b"], 2)
        XCTAssertEqual(counts["c"], 1)
    }

    func testDescribe() {
        let s = Series([10, 20, 30, 40, 50], name: "test")
        let desc = s.describe()
        XCTAssertEqual(desc.rowCount, 1)
        XCTAssertEqual(desc.colCount, 8)
        if let countCol: Series<Double> = desc["count"]?.cast() {
            XCTAssertEqual(countCol[0], 5.0)
        }
        if let meanCol: Series<Double> = desc["mean"]?.cast() {
            XCTAssertEqual(meanCol[0], 30.0, accuracy: 1e-10)
        }
        if let minCol: Series<Double> = desc["min"]?.cast() {
            XCTAssertEqual(minCol[0], 10.0)
        }
        if let maxCol: Series<Double> = desc["max"]?.cast() {
            XCTAssertEqual(maxCol[0], 50.0)
        }
        if let medianCol: Series<Double> = desc["50%"]?.cast() {
            XCTAssertEqual(medianCol[0], 30.0)
        }
    }

    func testEmptyAggregation() {
        let s = Series<Int>([])
        XCTAssert(s.mean().isNaN)
        XCTAssert(s.std().isNaN)
        XCTAssert(s.median().isNaN)
        XCTAssertNil(s.min())
        XCTAssertNil(s.max())
    }
}
