import Foundation
import XCTest
import Metal
@testable import PandaSwift

final class AccelerationCorrectnessTests: XCTestCase {

    // MARK: - Scalar vs Accelerate parity

    func testSumParity() {
        let values = (0..<1000).map { Double($0) }
        let validity = [Bool](repeating: true, count: values.count)

        let scalarSum = values.reduce(0, +)
        let kernelSum = ColumnKernels.sum(values, validity: validity)
        XCTAssertEqual(scalarSum, kernelSum, accuracy: 0.01)
    }

    func testMeanParity() {
        let values = (0..<2000).map { Double($0) }
        let validity = [Bool](repeating: true, count: values.count)

        let scalarMean = values.reduce(0, +) / Double(values.count)
        let kernelMean = ColumnKernels.mean(values, validity: validity)
        XCTAssertEqual(scalarMean, kernelMean, accuracy: 0.01)
    }

    func testStdParity() {
        let values = (0..<1000).map { Double($0) }
        let validity = [Bool](repeating: true, count: values.count)

        let m = values.reduce(0, +) / Double(values.count)
        let scalarVar = values.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(values.count - 1)
        let scalarStd = sqrt(scalarVar)

        let kernelStd = ColumnKernels.std(values, validity: validity)
        XCTAssertEqual(scalarStd, kernelStd, accuracy: 0.1)
    }

    func testAddParity() {
        let a = (0..<500).map { Double($0) }
        let b = (500..<1000).map { Double($0) }
        let v = [Bool](repeating: true, count: a.count)

        let scalar = zip(a, b).map(+)
        let kernel = ColumnKernels.add(a, b, aValidity: v, bValidity: v)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], kernel.result[i], accuracy: 0.01)
            XCTAssertTrue(kernel.validity[i])
        }
    }

    func testSubtractParity() {
        let a = (0..<500).map { Double($0 * 2) }
        let b = (0..<500).map { Double($0) }
        let v = [Bool](repeating: true, count: a.count)

        let scalar = zip(a, b).map(-)
        let kernel = ColumnKernels.subtract(a, b, aValidity: v, bValidity: v)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], kernel.result[i], accuracy: 0.01)
        }
    }

    func testMultiplyParity() {
        let a = (0..<300).map { Double($0) }
        let b = (300..<600).map { Double($0) }
        let v = [Bool](repeating: true, count: a.count)

        let scalar = zip(a, b).map(*)
        let kernel = ColumnKernels.multiply(a, b, aValidity: v, bValidity: v)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], kernel.result[i], accuracy: 0.1)
        }
    }

    func testDivideParity() {
        let a = (0..<300).map { Double($0 + 1) }
        let b = (0..<300).map { Double($0 + 1) }
        let v = [Bool](repeating: true, count: a.count)

        let scalar = zip(a, b).map(/)
        let kernel = ColumnKernels.divide(a, b, aValidity: v, bValidity: v)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], kernel.result[i], accuracy: 0.01)
        }
    }

    func testScalarAddParity() {
        let values = (0..<500).map { Double($0) }
        let v = [Bool](repeating: true, count: values.count)
        let scalar = values.map { $0 + 42.0 }
        let kernel = ColumnKernels.scalarAdd(values, 42.0, validity: v)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], kernel.result[i], accuracy: 0.01)
        }
    }

    func testScalarMultiplyParity() {
        let values = (0..<500).map { Double($0) }
        let v = [Bool](repeating: true, count: values.count)
        let scalar = values.map { $0 * 3.0 }
        let kernel = ColumnKernels.scalarMultiply(values, 3.0, validity: v)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], kernel.result[i], accuracy: 0.01)
        }
    }

    // MARK: - NA handling parity

    func testSumWithNA() {
        let values: [Double] = [1, 2, 3, 4, 5]
        let validity: [Bool] = [true, false, true, false, true]
        let scalarSum = values.enumerated().reduce(0.0) { $0 + (validity[$1.0] ? $1.1 : 0) }
        let kernelSum = ColumnKernels.sum(values, validity: validity)
        XCTAssertEqual(scalarSum, kernelSum, accuracy: 0.01)
    }

    func testMeanWithNA() {
        let values: [Double] = [1, 2, 3, 4, 5]
        let validity: [Bool] = [true, false, true, false, true]
        let validVals = values.enumerated().compactMap { validity[$0] ? $1 : nil }
        let scalarMean = validVals.reduce(0, +) / Double(validVals.count)
        let kernelMean = ColumnKernels.mean(values, validity: validity)
        XCTAssertEqual(scalarMean, kernelMean, accuracy: 0.01)
    }

    func testArithmeticWithNA() {
        let a: [Double] = [1, 2, 3, 4]
        let b: [Double] = [5, 6, 7, 8]
        let aV: [Bool] = [true, false, true, false]
        let bV: [Bool] = [true, true, false, false]

        let result = ColumnKernels.add(a, b, aValidity: aV, bValidity: bV)
        XCTAssertFalse(result.validity[1]) // a[1] is NA
        XCTAssertFalse(result.validity[2]) // b[2] is NA
        XCTAssertFalse(result.validity[3]) // both NA
        XCTAssertTrue(result.validity[0])  // both valid
    }

    // MARK: - Metal parity (Float only, small arrays skip Metal)

    func testMetalAddParity() {
        let a: [Float] = (0..<2000000).map { Float($0) }
        let b: [Float] = (0..<2000000).map { Float($0 * 2) }
        guard let metalResult = MetalBackend.shared.elementAdd(a, b) else { return }
        let scalar = zip(a, b).map(+)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], metalResult[i], accuracy: 1e-5)
        }
    }

    func testMetalSubtractParity() {
        let a: [Float] = (0..<2000000).map { Float($0 * 3) }
        let b: [Float] = (0..<2000000).map { Float($0) }
        guard let metalResult = MetalBackend.shared.elementSubtract(a, b) else { return }
        let scalar = zip(a, b).map(-)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], metalResult[i], accuracy: 1e-5)
        }
    }

    func testMetalMultiplyParity() {
        let a: [Float] = (0..<2000000).map { Float($0 + 1) }
        let b: [Float] = (0..<2000000).map { Float($0 + 1) }
        guard let metalResult = MetalBackend.shared.elementMultiply(a, b) else { return }
        let scalar = zip(a, b).map(*)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], metalResult[i], accuracy: 1e-5)
        }
    }

    func testMetalDivideParity() {
        let a: [Float] = (0..<2000000).map { Float($0 + 1) }
        let b: [Float] = (0..<2000000).map { Float($0 + 1) }
        guard let metalResult = MetalBackend.shared.elementDivide(a, b) else { return }
        let scalar = zip(a, b).map(/)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], metalResult[i], accuracy: 1e-5)
        }
    }

    func testMetalScalarOps() {
        let a: [Float] = (0..<2000000).map { Float($0) }
        guard let addResult = MetalBackend.shared.scalarAdd(a, scalar: 42.0) else { return }
        guard let mulResult = MetalBackend.shared.scalarMultiply(a, scalar: 3.0) else { return }
        let scalarAdd = a.map { $0 + 42.0 }
        let scalarMul = a.map { $0 * 3.0 }
        for i in 0..<a.count {
            XCTAssertEqual(scalarAdd[i], addResult[i], accuracy: 1e-4)
            XCTAssertEqual(scalarMul[i], mulResult[i], accuracy: 1e-4)
        }
    }

    func testMetalGreaterThan() {
        let a: [Float] = (0..<2000000).map { Float($0 % 5) }
        guard let result = MetalBackend.shared.greaterThan(a, threshold: 2.0) else { return }
        let expect = a.map { $0 > 2.0 }
        XCTAssertEqual(expect, result)
    }

    // MARK: - AccelerateOps extended parity

    func testAccelerateSubtract() {
        let a = (0..<1000).map { Double($0 * 3) }
        let b = (0..<1000).map { Double($0) }
        let fast = AccelerateOps.subtract(a, b)
        let slow = zip(a, b).map(-)
        for i in 0..<fast.count {
            XCTAssertEqual(slow[i], fast[i], accuracy: 0.01)
        }
    }

    func testAccelerateDivide() {
        let a = (0..<1000).map { Double($0 + 1) }
        let b = (0..<1000).map { Double($0 + 1) }
        let fast = AccelerateOps.divide(a, b)
        let slow = zip(a, b).map(/)
        for i in 0..<fast.count {
            XCTAssertEqual(slow[i], fast[i], accuracy: 0.01)
        }
    }

    func testAccelerateElementMaxMin() {
        let a = (0..<1000).map { Double($0) }
        let b = (0..<1000).map { Double(1000 - $0) }
        let maxV = AccelerateOps.elementMax(a, b)
        let minV = AccelerateOps.elementMin(a, b)
        for i in 0..<1000 {
            XCTAssertEqual(maxV[i], Swift.max(a[i], b[i]))
            XCTAssertEqual(minV[i], Swift.min(a[i], b[i]))
        }
    }

    func testAccelerateCorrelation() {
        let x = (0..<500).map { Double($0) * 0.1 + Double(($0 % 7)) }
        let y = (0..<500).map { Double($0) * 0.1 + Double(($0 % 3)) }
        let c = AccelerateOps.correlation(x, y)
        XCTAssertGreaterThan(c, 0.8) // should be strongly correlated
    }

    func testAccelerateWindowSum() {
        let v = [1.0, 2, 3, 4, 5]
        let w3 = AccelerateOps.windowSum(v, window: 3)
        XCTAssertTrue(w3[0].isNaN)
        XCTAssertTrue(w3[1].isNaN)
        XCTAssertEqual(w3[2], 6.0, accuracy: 0.01)
        XCTAssertEqual(w3[3], 9.0, accuracy: 0.01)
        XCTAssertEqual(w3[4], 12.0, accuracy: 0.01)
    }

    func testAccelerateL2Norm() {
        let v = [3.0, 4.0]
        let norm = AccelerateOps.l2Norm(v)
        XCTAssertEqual(norm, 5.0, accuracy: 0.01)
    }

    func testAccelerateAbsNeg() {
        let v = [-1.0, 2.0, -3.0]
        let absV = AccelerateOps.abs(v)
        let negV = AccelerateOps.negate(v)
        XCTAssertEqual(absV, [1.0, 2.0, 3.0])
        XCTAssertEqual(negV, [1.0, -2.0, 3.0])
    }

    // MARK: - ConcurrentOps parity

    func testConcurrentSumParity() async {
        let values = (0..<500000).map { Double($0) }
        let scalarSum = values.reduce(0, +)
        let parallelSum = await ConcurrentOps.parallelSum(values)
        XCTAssertEqual(scalarSum, parallelSum, accuracy: 1.0)
    }

    func testConcurrentElementOpParity() async {
        let a = (0..<100000).map { Double($0) }
        let b = (0..<100000).map { Double($0 * 2) }
        let scalar = zip(a, b).map(+)
        let parallel = await ConcurrentOps.parallelElementOp(a, b, op: +)
        for i in 0..<scalar.count {
            XCTAssertEqual(scalar[i], parallel[i], accuracy: 0.01)
        }
    }

    func testConcurrentGroupByParity() async {
        var groups: [String: [Int]] = [:]
        for i in 0..<1000 {
            let key = "g\(i % 10)"
            groups[key, default: []].append(i)
        }
        let result = await ConcurrentOps.parallelGroupBy(groups) { key, indices in
            let sum = Double(indices.reduce(0, +))
            return (key, sum)
        }
        XCTAssertEqual(result.count, 10)
    }

    func testConcurrentSortParity() async {
        let values = (0..<50000).map { _ in Double.random(in: 0...10000) }
        let sorted = await ConcurrentOps.parallelSort(values)
        for i in 1..<sorted.count {
            XCTAssertLessThanOrEqual(sorted[i - 1], sorted[i])
        }
        XCTAssertEqual(Set(sorted), Set(values))
    }

    // MARK: - Column kernel vs scalar dispatch selection

    func testBackendSelectsScalar() {
        let v: [Double] = [1.0, 2.0, 3.0]
        let validity = [Bool](repeating: true, count: 3)
        let b = ColumnKernels.resolve(3)
        XCTAssertEqual(b, .scalar)
        _ = ColumnKernels.add(v, v, aValidity: validity, bValidity: validity)
    }

    func testBackendSelectsAccelerate() {
        let b = ColumnKernels.resolve(500)
        XCTAssertEqual(b, .accelerate)
    }

    func testBackendSelectsMetal() {
        let b = ColumnKernels.resolve(200_000)
        if MetalBackend.shared.isAvailable {
            XCTAssertEqual(b, .metal)
        }
    }

    // MARK: - Metal shader compilation guard

    /// Ensure Metal shader source compiles without errors when Metal is available.
    func testMetalShaderCompilationSucceeds() {
        guard MetalBackend.shared.isAvailable else { return }
        let shader = MetalBackend.shaderSource
        guard let device = MTLCreateSystemDefaultDevice() else {
            XCTFail("Metal device not available")
            return
        }
        do {
            let library = try device.makeLibrary(source: shader, options: nil)
            XCTAssertNotNil(library)
            // Verify all expected kernel functions compile
            let expectedKernels = [
                "elementAdd", "elementSubtract", "elementMultiply", "elementDivide",
                "scalarAdd", "scalarMultiply", "greaterThan"
            ]
            for name in expectedKernels {
                let fn = library.makeFunction(name: name)
                XCTAssertNotNil(fn, "Metal kernel function '\(name)' not found in compiled library")
            }
        } catch {
            XCTFail("Metal shader compilation failed: \(error)")
        }
    }
}
