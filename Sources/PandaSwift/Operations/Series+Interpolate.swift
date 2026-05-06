import Foundation

public enum InterpolationMethod {
    case linear
    case spline
    case time
}

extension Series where T: PandasNumeric {

    public func interpolate(method: InterpolationMethod = .linear) -> Series<T> {
        switch method {
        case .linear:
            return interpolateLinear()
        case .spline:
            return interpolateSpline()
        case .time:
            return interpolateTime()
        }
    }

    public func ffill() -> Series<T> {
        let storage = toAnySeries()
        var lastValid: PandasScalar?
        let result: [PandasScalar] = (0..<count).map { i in
            let s = storage.scalar(at: i)
            if s.isMissing, let lv = lastValid {
                return lv
            }
            if !s.isMissing { lastValid = s }
            return s
        }
        return Series<T>(storage: AnySeries.fromScalars(result, name: name), index: index)
    }

    public func bfill() -> Series<T> {
        let storage = toAnySeries()
        var result = [PandasScalar](repeating: .missing, count: count)
        var nextValid: PandasScalar?
        for i in stride(from: count - 1, through: 0, by: -1) {
            let s = storage.scalar(at: i)
            if s.isMissing, let nv = nextValid {
                result[i] = nv
            } else {
                if !s.isMissing { nextValid = s }
                result[i] = s
            }
        }
        return Series<T>(storage: AnySeries.fromScalars(result, name: name), index: index)
    }

    private func interpolateLinear() -> Series<T> {
        let storage = toAnySeries()
        var result = [PandasScalar](repeating: .missing, count: count)

        var prevIdx: Int?
        var prevVal: Double?

        for i in 0..<count {
            let s = storage.scalar(at: i)
            if !s.isMissing, let v = s.doubleValue {
                if let pi = prevIdx, let pv = prevVal, pi + 1 < i {
                    let step = (v - pv) / Double(i - pi)
                    for j in (pi + 1)..<i {
                        result[j] = .float64(pv + step * Double(j - pi))
                    }
                }
                result[i] = s
                prevIdx = i
                prevVal = v
            }
        }

        for i in 0..<count where result[i].isMissing {
            result[i] = .missing
        }

        return Series<T>(storage: AnySeries.fromScalars(result, name: name), index: index)
    }

    private func interpolateSpline() -> Series<T> {
        let storage = toAnySeries()
        var xs: [Double] = []
        var ys: [Double] = []
        var positions: [Int] = []

        for i in 0..<count {
            let s = storage.scalar(at: i)
            if !s.isMissing, let v = s.doubleValue {
                xs.append(Double(i))
                ys.append(v)
                positions.append(i)
            }
        }

        guard xs.count >= 2 else { return interpolateLinear() }

        let n = xs.count
        var a = ys
        var b = [Double](repeating: 0, count: n - 1)
        var d = [Double](repeating: 0, count: n - 1)
        var h = [Double](repeating: 0, count: n - 1)
        var alpha = [Double](repeating: 0, count: n - 1)
        var c = [Double](repeating: 0, count: n)
        var mu = [Double](repeating: 0, count: n)
        var z = [Double](repeating: 0, count: n)

        for i in 0..<(n - 1) {
            h[i] = xs[i + 1] - xs[i]
        }

        for i in 1..<(n - 1) {
            alpha[i] = (3.0 / h[i]) * (a[i + 1] - a[i]) - (3.0 / h[i - 1]) * (a[i] - a[i - 1])
        }

        var l = [Double](repeating: 0, count: n)
        l[0] = 1.0
        mu[0] = 0.0
        z[0] = 0.0

        for i in 1..<(n - 1) {
            l[i] = 2.0 * (xs[i + 1] - xs[i - 1]) - h[i - 1] * mu[i - 1]
            mu[i] = h[i] / l[i]
            z[i] = (alpha[i] - h[i - 1] * z[i - 1]) / l[i]
        }

        l[n - 1] = 1.0
        z[n - 1] = 0.0

        for j in stride(from: n - 2, through: 0, by: -1) {
            c[j] = z[j] - mu[j] * c[j + 1]
            b[j] = (a[j + 1] - a[j]) / h[j] - h[j] * (c[j + 1] + 2.0 * c[j]) / 3.0
            d[j] = (c[j + 1] - c[j]) / (3.0 * h[j])
        }

        var result = [PandasScalar](repeating: .missing, count: count)
        for i in 0..<count {
            if let pos = positions.firstIndex(of: i) {
                result[i] = storage.scalar(at: i)
            } else {
                var seg = 0
                for j in 0..<(n - 1) {
                    if Double(i) >= xs[j] && Double(i) <= xs[j + 1] {
                        seg = j
                        break
                    }
                }
                if seg < n - 1 {
                    let dx = Double(i) - xs[seg]
                    let val = a[seg] + b[seg] * dx + c[seg] * dx * dx + d[seg] * dx * dx * dx
                    result[i] = .float64(val)
                }
            }
        }

        return Series<T>(storage: AnySeries.fromScalars(result, name: name), index: index)
    }

    private func interpolateTime() -> Series<T> {
        let storage = toAnySeries()
        var xs: [Double] = []
        var ys: [Double] = []

        for i in 0..<count {
            let s = storage.scalar(at: i)
            if !s.isMissing, let v = s.doubleValue {
                xs.append(Double(i))
                ys.append(v)
            }
        }

        guard xs.count >= 2 else { return interpolateLinear() }

        let n = xs.count
        let meanX = xs.reduce(0, +) / Double(n)
        let meanY = ys.reduce(0, +) / Double(n)
        var num: Double = 0, den: Double = 0
        for i in 0..<n {
            let dx = xs[i] - meanX
            num += dx * (ys[i] - meanY)
            den += dx * dx
        }
        let slope = den != 0 ? num / den : 0
        let intercept = meanY - slope * meanX

        var result = [PandasScalar](repeating: .missing, count: count)
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if !s.isMissing {
                result[i] = s
            } else {
                result[i] = .float64(intercept + slope * Double(i))
            }
        }

        return Series<T>(storage: AnySeries.fromScalars(result, name: name), index: index)
    }
}
