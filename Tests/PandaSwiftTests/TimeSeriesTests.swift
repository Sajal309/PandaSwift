import XCTest
@testable import PandaSwift

final class TimeSeriesTests: XCTestCase {

    func testShiftPositive() {
        let s = Series([1.0, 2.0, 3.0, 4.0])
        let shifted = s.shift(periods: 1)
        XCTAssertTrue(shifted.values[0].isNaN)
        XCTAssertEqual(shifted.values[1], 1.0)
        XCTAssertEqual(shifted.values[2], 2.0)
        XCTAssertEqual(shifted.values[3], 3.0)
    }

    func testShiftNegative() {
        let s = Series([1.0, 2.0, 3.0, 4.0])
        let shifted = s.shift(periods: -1)
        XCTAssertEqual(shifted.values[0], 2.0)
        XCTAssertEqual(shifted.values[1], 3.0)
        XCTAssertEqual(shifted.values[2], 4.0)
        XCTAssertTrue(shifted.values[3].isNaN)
    }

    func testShiftZero() {
        let s = Series([1.0, 2.0, 3.0])
        XCTAssertEqual(s.shift(periods: 0).values, [1.0, 2.0, 3.0])
    }

    func testShiftInt() {
        let s = Series([1, 2, 3, 4])
        let shifted = s.shift(periods: 1)
        XCTAssertEqual(shifted.values, [0, 1, 2, 3])
    }

    func testShiftString() {
        let s = Series(["a", "b", "c"])
        let shifted = s.shift(periods: 1)
        XCTAssertEqual(shifted.values, ["", "a", "b"])
    }

    func testDiff() {
        let s = Series([10.0, 20.0, 15.0, 30.0])
        let d = s.diff()
        XCTAssertTrue(d.values[0].isNaN)
        XCTAssertEqual(d.values[1], 10.0)
        XCTAssertEqual(d.values[2], -5.0)
        XCTAssertEqual(d.values[3], 15.0)
    }

    func testPctChange() {
        let s = Series([100.0, 110.0, 99.0, 121.0])
        let pc = s.pctChange()
        XCTAssertTrue(pc.values[0].isNaN)
        XCTAssertEqual(pc.values[1], 0.1, accuracy: 1e-10)
        XCTAssertEqual(pc.values[2], -0.1, accuracy: 1e-10)
        XCTAssertEqual(pc.values[3], 0.2222, accuracy: 1e-4)
    }

    func testDataFrameShift() {
        let df = DataFrame([
            "a": AnySeries(Series([1.0, 2.0, 3.0])),
            "b": AnySeries(Series(["x", "y", "z"])),
        ])
        let shifted = df.shift(periods: 1)
        let a: Series<Double>? = shifted["a"]?.castOrFill(Double.nan)
        XCTAssertTrue(a!.values[0].isNaN)
        XCTAssertEqual(a!.values[1], 1.0)
    }
}
