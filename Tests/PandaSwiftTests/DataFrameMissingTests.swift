import XCTest
@testable import PandaSwift

final class DataFrameMissingTests: XCTestCase {

    func testDataFrameIsna() {
        let df = DataFrame([
            "x": AnySeries(Series([1.0, Double.nan, 3.0])),
            "y": AnySeries(Series([4.0, Double.nan, 6.0])),
        ])
        let na = df.isna()
        XCTAssertEqual(na.shape.rows, 3)
        XCTAssertEqual(na.shape.cols, 2)

        if let xna: Series<Bool> = na["x"]?.cast() {
            XCTAssertEqual(xna.values, [false, true, false])
        }
        if let yna: Series<Bool> = na["y"]?.cast() {
            XCTAssertEqual(yna.values, [false, true, false])
        }
    }

    func testDropna() {
        let df = DataFrame([
            "x": AnySeries(Series([1.0, Double.nan, 3.0, 4.0])),
            "y": AnySeries(Series([10.0, 20.0, Double.nan, 40.0])),
        ])
        let clean = df.dropna()
        XCTAssertEqual(clean.shape.rows, 2)
        if let x: Series<Double> = clean["x"]?.cast() {
            XCTAssertEqual(x.values, [1.0, 4.0])
        }
    }

    func testDropnaAllValid() {
        let df = DataFrame([
            "x": AnySeries(Series([1.0, 2.0, 3.0])),
        ])
        let clean = df.dropna()
        XCTAssertEqual(clean.shape.rows, 3)
    }

    func testDropnaKeepsAllColumns() {
        let df = DataFrame([
            "a": AnySeries(Series([1.0, Double.nan, 3.0])),
            "b": AnySeries(Series([10.0, 20.0, Double.nan])),
        ])
        let clean = df.dropna()
        XCTAssertEqual(clean.shape.rows, 1)
        XCTAssertEqual(clean.shape.cols, 2)
    }
}
