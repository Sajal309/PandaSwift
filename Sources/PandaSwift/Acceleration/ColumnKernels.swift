import Accelerate
import Foundation

public struct ColumnKernels {

    public enum Backend { case scalar, accelerate, metal }
    public static var accelerateThreshold = 128
    public static var metalThreshold = 100_000

    public static func resolve(_ count: Int) -> Backend {
        if count >= metalThreshold { return .metal }
        if count >= accelerateThreshold { return .accelerate }
        return .scalar
    }

    // MARK: - Reductions (skip NA via validity mask)

    public static func sum(_ values: [Double], validity: [Bool]) -> Double {
        let valid = validity.filter { $0 }
        guard valid.count == values.count else {
            var total = 0.0
            for i in 0..<values.count where validity[i] { total += values[i] }
            return total
        }
        if resolve(values.count) == .accelerate {
            return AccelerateOps.sum(values)
        }
        return values.reduce(0, +)
    }

    public static func sum(_ values: [Float], validity: [Bool]) -> Float {
        let valid = validity.filter { $0 }
        guard valid.count == values.count else {
            var total: Float = 0
            for i in 0..<values.count where validity[i] { total += values[i] }
            return total
        }
        if resolve(values.count) == .accelerate {
            return AccelerateOps.sum(values)
        }
        return values.reduce(0, +)
    }

    public static func mean(_ values: [Double], validity: [Bool]) -> Double {
        let count = validity.filter { $0 }.count
        guard count > 0 else { return .nan }
        let s = sum(values, validity: validity)
        return s / Double(count)
    }

    public static func mean(_ values: [Float], validity: [Bool]) -> Float {
        let count = validity.filter { $0 }.count
        guard count > 0 else { return .nan }
        let s = sum(values, validity: validity)
        return s / Float(count)
    }

    public static func minValue(_ values: [Double], validity: [Bool]) -> Double {
        var best = Double.infinity
        for i in 0..<values.count where validity[i] && values[i] < best { best = values[i] }
        return best.isInfinite ? .nan : best
    }

    public static func maxValue(_ values: [Double], validity: [Bool]) -> Double {
        var best = -Double.infinity
        for i in 0..<values.count where validity[i] && values[i] > best { best = values[i] }
        return best.isInfinite ? .nan : best
    }

    public static func std(_ values: [Double], validity: [Bool], ddof: Int = 1) -> Double {
        let n = validity.filter { $0 }.count
        guard n > ddof else { return .nan }
        let m = mean(values, validity: validity)
        var variance = 0.0
        for i in 0..<values.count where validity[i] {
            let diff = values[i] - m
            variance += diff * diff
        }
        variance /= Double(n - ddof)
        return sqrt(variance)
    }

    // MARK: - Element-wise arithmetic

    public static func add(_ a: [Double], _ b: [Double], aValidity: [Bool], bValidity: [Bool]) -> (result: [Double], validity: [Bool]) {
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        var validity = [Bool](repeating: false, count: n)
        if resolve(n) == .accelerate {
            result = AccelerateOps.add(a, b)
        } else {
            for i in 0..<n { result[i] = a[i] + b[i] }
        }
        for i in 0..<n { validity[i] = aValidity[i] && bValidity[i] }
        return (result, validity)
    }

    public static func subtract(_ a: [Double], _ b: [Double], aValidity: [Bool], bValidity: [Bool]) -> (result: [Double], validity: [Bool]) {
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        var validity = [Bool](repeating: false, count: n)
        if resolve(n) == .accelerate {
            result = AccelerateOps.subtract(a, b)
        } else {
            for i in 0..<n { result[i] = a[i] - b[i] }
        }
        for i in 0..<n { validity[i] = aValidity[i] && bValidity[i] }
        return (result, validity)
    }

    public static func multiply(_ a: [Double], _ b: [Double], aValidity: [Bool], bValidity: [Bool]) -> (result: [Double], validity: [Bool]) {
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        var validity = [Bool](repeating: false, count: n)
        if resolve(n) == .accelerate {
            result = AccelerateOps.multiply(a, b)
        } else {
            for i in 0..<n { result[i] = a[i] * b[i] }
        }
        for i in 0..<n { validity[i] = aValidity[i] && bValidity[i] }
        return (result, validity)
    }

    public static func divide(_ a: [Double], _ b: [Double], aValidity: [Bool], bValidity: [Bool]) -> (result: [Double], validity: [Bool]) {
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        var validity = [Bool](repeating: false, count: n)
        if resolve(n) == .accelerate {
            result = AccelerateOps.divide(a, b)
        } else {
            for i in 0..<n { result[i] = a[i] / b[i] }
        }
        for i in 0..<n { validity[i] = aValidity[i] && bValidity[i] }
        return (result, validity)
    }

    // MARK: - Scalar operations

    public static func scalarAdd(_ values: [Double], _ scalar: Double, validity: [Bool]) -> (result: [Double], validity: [Bool]) {
        let n = values.count
        var result = [Double](repeating: 0, count: n)
        if resolve(n) == .accelerate {
            result = AccelerateOps.scalarAdd(values, scalar)
        } else {
            for i in 0..<n { result[i] = values[i] + scalar }
        }
        return (result, validity)
    }

    public static func scalarMultiply(_ values: [Double], _ scalar: Double, validity: [Bool]) -> (result: [Double], validity: [Bool]) {
        let n = values.count
        var result = [Double](repeating: 0, count: n)
        if resolve(n) == .accelerate {
            result = AccelerateOps.scalarMultiply(values, scalar)
        } else {
            for i in 0..<n { result[i] = values[i] * scalar }
        }
        return (result, validity)
    }

    // MARK: - Comparison

    public static func greaterThan(_ values: [Double], _ threshold: Double) -> [Bool] {
        let n = values.count
        var result = [Bool](repeating: false, count: n)
        for i in 0..<n { result[i] = values[i] > threshold }
        return result
    }

    public static func equalTo<T: Equatable>(_ values: [T], _ target: T) -> [Bool] {
        values.map { $0 == target }
    }

    // MARK: - take / reorder / filter

    public static func take<T>(_ values: [T], _ validity: [Bool], _ indices: [Int]) -> (result: [T], validity: [Bool]) {
        return (indices.map { values[$0] }, indices.map { validity[$0] })
    }

    public static func filter<T>(_ values: [T], _ validity: [Bool], mask: [Bool]) -> (result: [T], validity: [Bool]) {
        var r: [T] = []
        var v: [Bool] = []
        for i in 0..<values.count where mask[i] { r.append(values[i]); v.append(validity[i]) }
        return (r, v)
    }

    public static func reorder<T>(_ values: [T], _ validity: [Bool], _ indices: [Int]) -> (result: [T], validity: [Bool]) {
        return (indices.map { values[$0] }, indices.map { validity[$0] })
    }

    // MARK: - isNA testing (handles NaN for floats)

    public static func isNA(_ values: [Double], validity: [Bool]) -> [Bool] {
        var result = [Bool](repeating: false, count: values.count)
        for i in 0..<values.count { result[i] = !validity[i] || values[i].isNaN }
        return result
    }

    public static func isNA(_ values: [Float], validity: [Bool]) -> [Bool] {
        var result = [Bool](repeating: false, count: values.count)
        for i in 0..<values.count { result[i] = !validity[i] || values[i].isNaN }
        return result
    }
}
