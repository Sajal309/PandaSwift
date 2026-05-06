import Foundation

public struct Rolling<T: PandasNumeric> {
    let series: Series<T>
    let window: Int

    public init(_ series: Series<T>, window: Int) {
        precondition(window > 0, "Window must be positive")
        self.series = series
        self.window = window
    }

    public func mean() -> Series<Double> {
        guard series.count >= window else {
            return Series<Double>([], name: series.name)
        }
        let values = series.values
        var result = [Double]()
        var currentSum: Double = 0
        for i in 0..<(window - 1) {
            currentSum += values[i].doubleValue
            result.append(.nan)
        }
        for i in (window - 1)..<series.count {
            currentSum += values[i].doubleValue
            result.append(currentSum / Double(window))
            currentSum -= values[i - window + 1].doubleValue
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }

    public func sum() -> Series<Double> {
        guard series.count >= window else {
            return Series<Double>([], name: series.name)
        }
        let values = series.values
        var result = [Double]()
        var currentSum: Double = 0
        for i in 0..<(window - 1) {
            currentSum += values[i].doubleValue
            result.append(.nan)
        }
        for i in (window - 1)..<series.count {
            currentSum += values[i].doubleValue
            result.append(currentSum)
            currentSum -= values[i - window + 1].doubleValue
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }

    public func std(ddof: Int = 1) -> Series<Double> {
        guard series.count >= window else {
            return Series<Double>([], name: series.name)
        }
        let values = series.values
        var result = [Double]()
        for i in 0..<series.count {
            let start = Swift.max(0, i - window + 1)
            let end = i + 1
            if end - start < window {
                result.append(.nan)
            } else {
                let slice = values[start...i]
                let m = slice.reduce(0.0) { $0 + $1.doubleValue } / Double(window)
                let variance = slice.reduce(0.0) { acc, v in
                    let diff = v.doubleValue - m
                    return acc + diff * diff
                } / Double(window - ddof)
                result.append(sqrt(variance))
            }
        }
        return Series<Double>(result, index: series.index.labels, name: series.name)
    }
}

extension Rolling where T: Comparable {
    public func min() -> Series<T> {
        guard series.count >= window else {
            return Series<T>([], name: series.name)
        }
        let values = series.values
        var result = [T]()
        for i in 0..<series.count {
            let start = Swift.max(0, i - window + 1)
            let end = i + 1
            if end - start < window {
                result.append(Rolling.sentinel(T.self))
            } else {
                result.append(values[start...i].min()!)
            }
        }
        return Series(result, index: series.index.labels, name: series.name)
    }

    public func max() -> Series<T> {
        guard series.count >= window else {
            return Series<T>([], name: series.name)
        }
        let values = series.values
        var result = [T]()
        for i in 0..<series.count {
            let start = Swift.max(0, i - window + 1)
            let end = i + 1
            if end - start < window {
                result.append(Rolling.sentinel(T.self))
            } else {
                result.append(values[start...i].max()!)
            }
        }
        return Series(result, index: series.index.labels, name: series.name)
    }

    private static func sentinel(_ type: T.Type) -> T {
        if T.self == Double.self { return Double.nan as! T }
        if T.self == Float.self { return Float.nan as! T }
        if T.self == Int.self { return 0 as! T }
        if T.self == Int64.self { return 0 as! T }
        if T.self == Int32.self { return 0 as! T }
        return 0 as! T
    }
}

extension Series where T: PandasNumeric {
    public func rolling(window: Int) -> Rolling<T> {
        Rolling(self, window: window)
    }
}
