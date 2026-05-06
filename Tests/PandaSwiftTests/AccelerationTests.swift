import XCTest
@testable import PandaSwift

final class AccelerationTests: XCTestCase {

    func testAccelerateSumDouble() {
        let values: [Double] = [1, 2, 3, 4, 5]
        XCTAssertEqual(AccelerateOps.sum(values), 15.0, accuracy: 1e-10)
    }

    func testAccelerateSumLarge() {
        let values = (0..<1000).map(Double.init)
        XCTAssertEqual(AccelerateOps.sum(values), 499500.0, accuracy: 1.0)
    }

    func testAccelerateMeanDouble() {
        let values: [Double] = [10, 20, 30]
        XCTAssertEqual(AccelerateOps.mean(values), 20.0, accuracy: 1e-10)
    }

    func testAccelerateStdDouble() {
        let values: [Double] = [2, 4, 6]
        XCTAssertEqual(AccelerateOps.std(values), 2.0, accuracy: 1e-10)
    }

    func testAccelerateAdd() {
        let a: [Double] = [1, 2, 3]
        let b: [Double] = [10, 20, 30]
        XCTAssertEqual(AccelerateOps.add(a, b), [11, 22, 33])
    }

    func testAccelerateMultiply() {
        let a: [Double] = [1, 2, 3]
        let b: [Double] = [2, 3, 4]
        XCTAssertEqual(AccelerateOps.multiply(a, b), [2, 6, 12])
    }

    func testAccelerateScalarAdd() {
        let values: [Double] = [1, 2, 3]
        XCTAssertEqual(AccelerateOps.scalarAdd(values, 10), [11, 12, 13])
    }

    func testAccelerateScalarMultiply() {
        let values: [Double] = [1, 2, 3]
        XCTAssertEqual(AccelerateOps.scalarMultiply(values, 5), [5, 10, 15])
    }

    func testComputeEngineSumMatchesScalar() {
        let values = (0..<500).map(Double.init)
        let scalar = values.reduce(0, +)
        let accelerate = ComputeEngine.sum(values)
        XCTAssertEqual(scalar, accelerate, accuracy: 1e-8)
    }

    func testComputeEngineMeanMatchesScalar() {
        let values = (0..<500).map(Double.init)
        let scalar = values.reduce(0, +) / Double(values.count)
        let accelerate = ComputeEngine.mean(values)
        XCTAssertEqual(scalar, accelerate, accuracy: 1e-8)
    }

    func testComputeEngineStdMatchesScalar() {
        let values = (0..<500).map(Double.init)
        let m = values.reduce(0, +) / Double(values.count)
        let v = values.reduce(0.0) { acc, v in let d = v - m; return acc + d * d } / Double(values.count - 1)
        let scalar = sqrt(v)
        let accelerate = ComputeEngine.std(values)
        XCTAssertEqual(scalar, accelerate, accuracy: 1e-6)
    }

    func testSeriesDoubleUsesAccelerate() {
        let values = (0..<1000).map(Double.init)
        let s = Series(values)
        let result = s.sum()
        let expected = values.reduce(0, +)
        XCTAssertEqual(result, expected, accuracy: 1.0)
    }

    func testSeriesDoubleMeanAccelerate() {
        let values = (0..<1000).map(Double.init)
        let s = Series(values)
        let result = s.mean()
        let expected = values.reduce(0, +) / Double(values.count)
        XCTAssertEqual(result, expected, accuracy: 1e-4)
    }

    func testSeriesFloatUsesAccelerate() {
        let values = (0..<1000).map(Float.init)
        let s = Series(values)
        let result = s.sum()
        let expected = values.reduce(0, +)
        XCTAssertEqual(result, expected, accuracy: 0.01)
    }

    func testMetalBackendExists() {
        XCTAssertNotNil(MetalBackend.shared.device)
    }
}
