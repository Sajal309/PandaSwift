import Foundation

extension Series where T: PandasNumeric {

    public func ewma(span: Int, adjust: Bool = true) -> Series<Double> {
        let dv = scalars.map { s in
            s.isMissing ? Double.nan : (s.doubleValue ?? .nan)
        }
        guard span > 0, !dv.isEmpty else {
            return Series<Double>([], name: name)
        }
        let alpha = 2.0 / (Double(span) + 1.0)
        var result = [Double](repeating: 0, count: dv.count)

        if adjust {
            var weightedSum: Double = 0
            var weightTotal: Double = 0
            for i in 0..<dv.count {
                let w = pow(1.0 - alpha, Double(dv.count - 1 - i))
                weightedSum += dv[i] * w
                weightTotal += w
                if i >= span - 1 {
                    result[i] = weightedSum / weightTotal
                } else {
                    result[i] = .nan
                }
            }
        } else {
            var ema = dv[0]
            result[0] = ema
            for i in 1..<dv.count {
                ema = alpha * dv[i] + (1.0 - alpha) * ema
                result[i] = ema
            }
        }
        return Series<Double>(result, index: index.labels, name: name)
    }

    public func ewmaStd(span: Int, adjust: Bool = true) -> Series<Double> {
        let dv = scalars.map { s in
            s.isMissing ? Double.nan : (s.doubleValue ?? .nan)
        }
        guard span > 0, !dv.isEmpty else {
            return Series<Double>([], name: name)
        }
        let alpha = 2.0 / (Double(span) + 1.0)
        let n = dv.count
        let ewmaVals = ewma(span: span, adjust: adjust).values
        var result = [Double](repeating: .nan, count: n)

        if adjust {
            for i in 0..<n {
                let end = i + 1
                let start = Swift.max(0, end - span)
                let slice = Array(dv[start..<end])
                let ema = ewmaVals[i]
                let variance = slice.reduce(0.0) { acc, v in
                    let diff = v - ema; return acc + diff * diff
                } / Double(Swift.max(1, slice.count - 1))
                result[i] = i >= span - 1 ? sqrt(variance) : .nan
            }
        } else {
            var emaVar: Double = 0
            for i in 0..<n {
                if i == 0 {
                    emaVar = 0
                } else {
                    emaVar = alpha * pow(dv[i] - ewmaVals[i], 2) + (1.0 - alpha) * emaVar
                }
                result[i] = i >= span - 1 ? sqrt(emaVar) : .nan
            }
        }
        return Series<Double>(result, index: index.labels, name: name)
    }
}
