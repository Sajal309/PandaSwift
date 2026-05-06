import Foundation

public struct Expanding<T: PandasNumeric> {
    let series: Series<T>

    public init(_ series: Series<T>) {
        self.series = series
    }

    private func asDoubles() -> [Double] {
        series.scalars.map { s in
            s.isMissing ? .nan : (s.doubleValue ?? .nan)
        }
    }

    public func mean() -> Series<Double> {
        let values = asDoubles()
        var result = [Double]()
        var currentSum: Double = 0
        for i in 0..<series.count {
            currentSum += values[i]
            result.append(currentSum / Double(i + 1))
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }

    public func sum() -> Series<Double> {
        let values = asDoubles()
        var result = [Double]()
        var currentSum: Double = 0
        for v in values {
            currentSum += v
            result.append(currentSum)
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }

    public func std(ddof: Int = 1) -> Series<Double> {
        let values = asDoubles()
        var result = [Double]()
        var currentSum: Double = 0
        var currentSumSq: Double = 0
        for i in 0..<series.count {
            let v = values[i]
            currentSum += v
            currentSumSq += v * v
            let n = Double(i + 1)
            if i < ddof {
                result.append(.nan)
            } else {
                let mean = currentSum / n
                let variance = (currentSumSq - n * mean * mean) / (n - Double(ddof))
                result.append(sqrt(Swift.max(variance, 0)))
            }
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }

    public func min() -> Series<T> where T: Comparable {
        let optVals = series.optionalValues
        var result = [T]()
        var currentMin: T?
        for val in optVals {
            if let v = val {
                if let m = currentMin {
                    currentMin = v < m ? v : m
                } else {
                    currentMin = v
                }
            }
            if let m = currentMin {
                result.append(m)
            } else {
                result.append(series.values[0])
            }
        }
        return Series(result, index: series.index.labels, name: series.name)
    }

    public func max() -> Series<T> where T: Comparable {
        let optVals = series.optionalValues
        var result = [T]()
        var currentMax: T?
        for val in optVals {
            if let v = val {
                if let m = currentMax {
                    currentMax = v > m ? v : m
                } else {
                    currentMax = v
                }
            }
            if let m = currentMax {
                result.append(m)
            } else {
                result.append(series.values[0])
            }
        }
        return Series(result, index: series.index.labels, name: series.name)
    }
}

extension Series where T: PandasNumeric {
    public func expanding() -> Expanding<T> {
        Expanding(self)
    }
}
