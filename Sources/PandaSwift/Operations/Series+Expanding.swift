import Foundation

public struct Expanding<T: PandasNumeric> {
    let series: Series<T>

    public init(_ series: Series<T>) {
        self.series = series
    }

    public func mean() -> Series<Double> {
        var result = [Double]()
        var currentSum: Double = 0
        for i in 0..<series.count {
            currentSum += series.values[i].doubleValue
            result.append(currentSum / Double(i + 1))
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }

    public func sum() -> Series<Double> {
        var result = [Double]()
        var currentSum: Double = 0
        for val in series.values {
            currentSum += val.doubleValue
            result.append(currentSum)
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }

    public func std(ddof: Int = 1) -> Series<Double> {
        var result = [Double]()
        var currentSum: Double = 0
        var currentSumSq: Double = 0
        for i in 0..<series.count {
            let v = series.values[i].doubleValue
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
        var result = [T]()
        var currentMin: T?
        for val in series.values {
            if let m = currentMin {
                currentMin = val < m ? val : m
            } else {
                currentMin = val
            }
            result.append(currentMin!)
        }
        return Series(result, index: series.index.labels, name: series.name)
    }

    public func max() -> Series<T> where T: Comparable {
        var result = [T]()
        var currentMax: T?
        for val in series.values {
            if let m = currentMax {
                currentMax = val > m ? val : m
            } else {
                currentMax = val
            }
            result.append(currentMax!)
        }
        return Series(result, index: series.index.labels, name: series.name)
    }
}

extension Series where T: PandasNumeric {
    public func expanding() -> Expanding<T> {
        Expanding(self)
    }
}
