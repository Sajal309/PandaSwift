import Foundation

public enum ComputeBackend {
    case scalar
    case accelerate
    case metal
}

public struct ComputeEngine {

    public static let accelerateThreshold: Int = 128
    public static let metalThreshold: Int = 100_000

    public static var preferred: ComputeBackend = .accelerate

    public static func resolveBackend(for count: Int) -> ComputeBackend {
        switch preferred {
        case .metal where count >= metalThreshold:
            return .metal
        case .accelerate where count >= accelerateThreshold:
            return .accelerate
        default:
            return .scalar
        }
    }
}

extension ComputeEngine {

    public static func sum(_ values: [Double]) -> Double {
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.sum(values)
        case .metal:
            return AccelerateOps.sum(values)
        default:
            return values.reduce(0, +)
        }
    }

    public static func sum(_ values: [Float]) -> Float {
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.sum(values)
        default:
            return values.reduce(0, +)
        }
    }

    public static func mean(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return .nan }
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.mean(values)
        default:
            return sum(values) / Double(values.count)
        }
    }

    public static func mean(_ values: [Float]) -> Float {
        guard !values.isEmpty else { return .nan }
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.mean(values)
        default:
            return sum(values) / Float(values.count)
        }
    }

    public static func std(_ values: [Double], ddof: Int = 1) -> Double {
        guard values.count > ddof else { return .nan }
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.std(values, ddof: ddof)
        default:
            let m = mean(values)
            let variance = values.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Double(values.count - ddof)
            return sqrt(variance)
        }
    }

    public static func std(_ values: [Float], ddof: Int = 1) -> Float {
        guard values.count > ddof else { return .nan }
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.std(values, ddof: ddof)
        default:
            let m = mean(values)
            let variance = values.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Float(values.count - ddof)
            return sqrt(variance)
        }
    }

    public static func elementAdd(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        switch resolveBackend(for: a.count) {
        case .accelerate:
            return AccelerateOps.add(a, b)
        default:
            return zip(a, b).map(+)
        }
    }

    public static func elementMultiply(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        switch resolveBackend(for: a.count) {
        case .accelerate:
            return AccelerateOps.multiply(a, b)
        default:
            return zip(a, b).map(*)
        }
    }

    public static func scalarAdd(_ values: [Double], _ scalar: Double) -> [Double] {
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.scalarAdd(values, scalar)
        default:
            return values.map { $0 + scalar }
        }
    }

    public static func scalarMultiply(_ values: [Double], _ scalar: Double) -> [Double] {
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.scalarMultiply(values, scalar)
        default:
            return values.map { $0 * scalar }
        }
    }

    public static func scalarAdd(_ values: [Float], _ scalar: Float) -> [Float] {
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.scalarAdd(values, scalar)
        default:
            return values.map { $0 + scalar }
        }
    }

    public static func scalarMultiply(_ values: [Float], _ scalar: Float) -> [Float] {
        switch resolveBackend(for: values.count) {
        case .accelerate:
            return AccelerateOps.scalarMultiply(values, scalar)
        default:
            return values.map { $0 * scalar }
        }
    }
}
