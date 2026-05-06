import Accelerate

public enum AccelerateOps {

    public static func sum(_ values: [Double]) -> Double {
        var result: Double = 0
        vDSP_sveD(values, 1, &result, vDSP_Length(values.count))
        return result
    }

    public static func sum(_ values: [Float]) -> Float {
        var result: Float = 0
        vDSP_sve(values, 1, &result, vDSP_Length(values.count))
        return result
    }

    public static func sum(_ values: [Int32]) -> Double {
        let floats = values.map(Float.init)
        return Double(sum(floats))
    }

    public static func mean(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return .nan }
        var result: Double = 0
        vDSP_meanvD(values, 1, &result, vDSP_Length(values.count))
        return result
    }

    public static func mean(_ values: [Float]) -> Float {
        guard !values.isEmpty else { return .nan }
        var result: Float = 0
        vDSP_meanv(values, 1, &result, vDSP_Length(values.count))
        return result
    }

    public static func std(_ values: [Double], ddof: Int = 1) -> Double {
        guard values.count > ddof else { return .nan }
        let m = mean(values)
        var centered = [Double](repeating: 0, count: values.count)
        var mNeg = -m
        vDSP_vsaddD(values, 1, &mNeg, &centered, 1, vDSP_Length(values.count))
        var squared = [Double](repeating: 0, count: values.count)
        vDSP_vsqD(&centered, 1, &squared, 1, vDSP_Length(values.count))
        let variance = sum(squared) / Double(values.count - ddof)
        return sqrt(variance)
    }

    public static func std(_ values: [Float], ddof: Int = 1) -> Float {
        guard values.count > ddof else { return .nan }
        let m = mean(values)
        var centered = [Float](repeating: 0, count: values.count)
        var mNeg = -m
        vDSP_vsadd(values, 1, &mNeg, &centered, 1, vDSP_Length(values.count))
        var squared = [Float](repeating: 0, count: values.count)
        vDSP_vsq(&centered, 1, &squared, 1, vDSP_Length(values.count))
        let variance = sum(squared) / Float(values.count - ddof)
        return sqrt(variance)
    }

    public static func add(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        var result = [Double](repeating: 0, count: a.count)
        vDSP_vaddD(a, 1, b, 1, &result, 1, vDSP_Length(a.count))
        return result
    }

    public static func add(_ a: [Float], _ b: [Float]) -> [Float] {
        precondition(a.count == b.count)
        var result = [Float](repeating: 0, count: a.count)
        vDSP_vadd(a, 1, b, 1, &result, 1, vDSP_Length(a.count))
        return result
    }

    public static func multiply(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        var result = [Double](repeating: 0, count: a.count)
        vDSP_vmulD(a, 1, b, 1, &result, 1, vDSP_Length(a.count))
        return result
    }

    public static func multiply(_ a: [Float], _ b: [Float]) -> [Float] {
        precondition(a.count == b.count)
        var result = [Float](repeating: 0, count: a.count)
        vDSP_vmul(a, 1, b, 1, &result, 1, vDSP_Length(a.count))
        return result
    }

    public static func minValue(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return .nan }
        var result: Double = 0
        var idx: vDSP_Length = 0
        vDSP_minviD(values, 1, &result, &idx, vDSP_Length(values.count))
        return result
    }

    public static func maxValue(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return .nan }
        var result: Double = 0
        var idx: vDSP_Length = 0
        vDSP_maxviD(values, 1, &result, &idx, vDSP_Length(values.count))
        return result
    }

    public static func scalarAdd(_ values: [Double], _ scalar: Double) -> [Double] {
        var result = [Double](repeating: 0, count: values.count)
        var s = scalar
        vDSP_vsaddD(values, 1, &s, &result, 1, vDSP_Length(values.count))
        return result
    }

    public static func scalarAdd(_ values: [Float], _ scalar: Float) -> [Float] {
        var result = [Float](repeating: 0, count: values.count)
        var s = scalar
        vDSP_vsadd(values, 1, &s, &result, 1, vDSP_Length(values.count))
        return result
    }

    public static func scalarMultiply(_ values: [Double], _ scalar: Double) -> [Double] {
        var result = [Double](repeating: 0, count: values.count)
        var s = scalar
        vDSP_vsmulD(values, 1, &s, &result, 1, vDSP_Length(values.count))
        return result
    }

    public static func scalarMultiply(_ values: [Float], _ scalar: Float) -> [Float] {
        var result = [Float](repeating: 0, count: values.count)
        var s = scalar
        vDSP_vsmul(values, 1, &s, &result, 1, vDSP_Length(values.count))
        return result
    }
}
