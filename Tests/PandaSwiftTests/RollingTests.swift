import XCTest
@testable import PandaSwift

final class RollingTests: XCTestCase {

    func testRollingMean() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let rm = s.rolling(window: 3).mean()
        XCTAssertTrue(rm.values[0].isNaN)
        XCTAssertTrue(rm.values[1].isNaN)
        XCTAssertEqual(rm.values[2], 2.0, accuracy: 1e-10)
        XCTAssertEqual(rm.values[3], 3.0, accuracy: 1e-10)
        XCTAssertEqual(rm.values[4], 4.0, accuracy: 1e-10)
    }

    func testRollingSum() {
        let s = Series([1.0, 2.0, 3.0, 4.0])
        let rs = s.rolling(window: 2).sum()
        XCTAssertTrue(rs.values[0].isNaN)
        XCTAssertEqual(rs.values[1], 3.0, accuracy: 1e-10)
        XCTAssertEqual(rs.values[2], 5.0, accuracy: 1e-10)
        XCTAssertEqual(rs.values[3], 7.0, accuracy: 1e-10)
    }

    func testRollingStd() {
        let s = Series([1.0, 2.0, 3.0, 4.0, 5.0])
        let rstd = s.rolling(window: 3).std()
        XCTAssertTrue(rstd.values[0].isNaN)
        XCTAssertTrue(rstd.values[1].isNaN)
        XCTAssertEqual(rstd.values[2], 1.0, accuracy: 1e-10)
        XCTAssertEqual(rstd.values[3], 1.0, accuracy: 1e-10)
        XCTAssertEqual(rstd.values[4], 1.0, accuracy: 1e-10)
    }

    func testRollingMin() {
        let s = Series([3.0, 1.0, 4.0, 2.0, 5.0])
        let rmin = s.rolling(window: 3).min()
        XCTAssertEqual(rmin.values[2], 1.0)
        XCTAssertEqual(rmin.values[3], 1.0)
        XCTAssertEqual(rmin.values[4], 2.0)
    }

    func testRollingMax() {
        let s = Series([1.0, 3.0, 2.0, 5.0, 4.0])
        let rmax = s.rolling(window: 3).max()
        XCTAssertEqual(rmax.values[2], 3.0)
        XCTAssertEqual(rmax.values[3], 5.0)
        XCTAssertEqual(rmax.values[4], 5.0)
    }

    func testRollingSmallWindow() {
        let s = Series([1.0, 2.0])
        let rm = s.rolling(window: 2).mean()
        XCTAssertEqual(rm.count, 2)
        XCTAssertTrue(rm.values[0].isNaN)
        XCTAssertEqual(rm.values[1], 1.5)
    }

    func testRollingInt() {
        let s = Series([1, 2, 3, 4])
        let rm = s.rolling(window: 2).mean()
        XCTAssertEqual(rm.values[1], 1.5)
        XCTAssertEqual(rm.values[2], 2.5)
        XCTAssertEqual(rm.values[3], 3.5)
    }
}
