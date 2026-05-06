import Accelerate
import Foundation

extension AccelerateOps {

    // MARK: - Subtract

    public static func subtract(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        a.withUnsafeBufferPointer { aPtr in
            b.withUnsafeBufferPointer { bPtr in
                result.withUnsafeMutableBufferPointer { rPtr in
                    var negB = [Double](repeating: 0, count: n)
                    negB.withUnsafeMutableBufferPointer { nPtr in
                        var negOne = -1.0
                        vDSP_vsmulD(bPtr.baseAddress!, 1, &negOne, nPtr.baseAddress!, 1, vDSP_Length(n))
                        vDSP_vaddD(aPtr.baseAddress!, 1, nPtr.baseAddress!, 1, rPtr.baseAddress!, 1, vDSP_Length(n))
                    }
                }
            }
        }
        return result
    }

    public static func subtract(_ a: [Float], _ b: [Float]) -> [Float] {
        precondition(a.count == b.count)
        let n = a.count
        var result = [Float](repeating: 0, count: n)
        a.withUnsafeBufferPointer { aPtr in
            b.withUnsafeBufferPointer { bPtr in
                result.withUnsafeMutableBufferPointer { rPtr in
                    var negB = [Float](repeating: 0, count: n)
                    negB.withUnsafeMutableBufferPointer { nPtr in
                        var negOne: Float = -1.0
                        vDSP_vsmul(bPtr.baseAddress!, 1, &negOne, nPtr.baseAddress!, 1, vDSP_Length(n))
                        vDSP_vadd(aPtr.baseAddress!, 1, nPtr.baseAddress!, 1, rPtr.baseAddress!, 1, vDSP_Length(n))
                    }
                }
            }
        }
        return result
    }

    // MARK: - Divide

    public static func divide(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        a.withUnsafeBufferPointer { aPtr in
            b.withUnsafeBufferPointer { bPtr in
                result.withUnsafeMutableBufferPointer { rPtr in
                    vDSP_vdivD(bPtr.baseAddress!, 1, aPtr.baseAddress!, 1, rPtr.baseAddress!, 1, vDSP_Length(n))
                }
            }
        }
        return result
    }

    public static func divide(_ a: [Float], _ b: [Float]) -> [Float] {
        precondition(a.count == b.count)
        let n = a.count
        var result = [Float](repeating: 0, count: n)
        a.withUnsafeBufferPointer { aPtr in
            b.withUnsafeBufferPointer { bPtr in
                result.withUnsafeMutableBufferPointer { rPtr in
                    vDSP_vdiv(bPtr.baseAddress!, 1, aPtr.baseAddress!, 1, rPtr.baseAddress!, 1, vDSP_Length(n))
                }
            }
        }
        return result
    }

    // MARK: - Min/Max values (position-blind)

    public static func minPos(_ values: [Double]) -> Int {
        guard !values.isEmpty else { return -1 }
        var minVal: Double = 0
        var minIdx: vDSP_Length = 0
        values.withUnsafeBufferPointer { ptr in
            vDSP_minviD(ptr.baseAddress!, 1, &minVal, &minIdx, vDSP_Length(values.count))
        }
        return Int(minIdx)
    }

    public static func maxPos(_ values: [Double]) -> Int {
        guard !values.isEmpty else { return -1 }
        var maxVal: Double = 0
        var maxIdx: vDSP_Length = 0
        values.withUnsafeBufferPointer { ptr in
            vDSP_maxviD(ptr.baseAddress!, 1, &maxVal, &maxIdx, vDSP_Length(values.count))
        }
        return Int(maxIdx)
    }

    // MARK: - Element-wise max/min between two arrays

    public static func elementMax(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        a.withUnsafeBufferPointer { aPtr in
            b.withUnsafeBufferPointer { bPtr in
                result.withUnsafeMutableBufferPointer { rPtr in
                    vDSP_vmaxD(aPtr.baseAddress!, 1, bPtr.baseAddress!, 1, rPtr.baseAddress!, 1, vDSP_Length(n))
                }
            }
        }
        return result
    }

    public static func elementMin(_ a: [Double], _ b: [Double]) -> [Double] {
        precondition(a.count == b.count)
        let n = a.count
        var result = [Double](repeating: 0, count: n)
        a.withUnsafeBufferPointer { aPtr in
            b.withUnsafeBufferPointer { bPtr in
                result.withUnsafeMutableBufferPointer { rPtr in
                    vDSP_vminD(aPtr.baseAddress!, 1, bPtr.baseAddress!, 1, rPtr.baseAddress!, 1, vDSP_Length(n))
                }
            }
        }
        return result
    }

    // MARK: - Cumsum

    public static func cumsum(_ values: [Double]) -> [Double] {
        var result = values
        var running: Double = 0
        for i in 0..<result.count {
            running += result[i]
            result[i] = running
        }
        return result
    }

    // MARK: - Dot product

    public static func dot(_ a: [Double], _ b: [Double]) -> Double {
        precondition(a.count == b.count)
        var result: Double = 0
        a.withUnsafeBufferPointer { aPtr in
            b.withUnsafeBufferPointer { bPtr in
                vDSP_dotprD(aPtr.baseAddress!, 1, bPtr.baseAddress!, 1, &result, vDSP_Length(a.count))
            }
        }
        return result
    }

    // MARK: - L2 norm / abs / neg

    public static func l2Norm(_ values: [Double]) -> Double {
        var result: Double = 0
        values.withUnsafeBufferPointer { ptr in
            var squares = [Double](repeating: 0, count: values.count)
            squares.withUnsafeMutableBufferPointer { sqPtr in
                vDSP_vsqD(ptr.baseAddress!, 1, sqPtr.baseAddress!, 1, vDSP_Length(values.count))
                vDSP_sveD(sqPtr.baseAddress!, 1, &result, vDSP_Length(values.count))
            }
        }
        return sqrt(result)
    }

    public static func abs(_ values: [Double]) -> [Double] {
        var result = [Double](repeating: 0, count: values.count)
        values.withUnsafeBufferPointer { ptr in
            result.withUnsafeMutableBufferPointer { rPtr in
                vDSP_vabsD(ptr.baseAddress!, 1, rPtr.baseAddress!, 1, vDSP_Length(values.count))
            }
        }
        return result
    }

    public static func negate(_ values: [Double]) -> [Double] {
        var result = [Double](repeating: 0, count: values.count)
        var negOne = -1.0
        values.withUnsafeBufferPointer { ptr in
            result.withUnsafeMutableBufferPointer { rPtr in
                vDSP_vsmulD(ptr.baseAddress!, 1, &negOne, rPtr.baseAddress!, 1, vDSP_Length(values.count))
            }
        }
        return result
    }

    // MARK: - Pearson correlation helper

    public static func correlation(_ x: [Double], _ y: [Double]) -> Double {
        precondition(x.count == y.count)
        let n = Double(x.count)
        let meanX = mean(x)
        let meanY = mean(y)
        let centeredX = x.map { $0 - meanX }
        let centeredY = y.map { $0 - meanY }
        let cov = dot(centeredX, centeredY) / n
        let stdX = std(x)
        let stdY = std(y)
        guard stdX > 0, stdY > 0 else { return .nan }
        return cov / (stdX * stdY)
    }

    // MARK: - Windowed operations (rolling)

    public static func windowSum(_ values: [Double], window: Int) -> [Double] {
        guard window > 0, !values.isEmpty else { return [] }
        var result = [Double](repeating: 0, count: values.count)
        var sum: Double = 0
        for i in 0..<values.count {
            sum += values[i]
            if i >= window { sum -= values[i - window] }
            result[i] = i < window - 1 ? .nan : sum
        }
        return result
    }

    public static func windowMean(_ values: [Double], window: Int) -> [Double] {
        let sums = windowSum(values, window: window)
        return sums.enumerated().map { i, s in
            if i < window - 1 { return .nan }
            return s / Double(window)
        }
    }
}
