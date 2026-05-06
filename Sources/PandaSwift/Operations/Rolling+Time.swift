import Foundation

public struct RollingTimeWindow<T: PandasNumeric> {
    let series: Series<T>
    let window: DateComponents
    let on: [Date]?
    let minPeriods: Int?
    let closed: String

    public func mean() -> Series<Double> {
        return applyWindow { slice in
            let vals = slice.compactMap { $0.doubleValue }
            return vals.isEmpty ? .nan : vals.reduce(0, +) / Double(vals.count)
        }
    }

    public func sum() -> Series<Double> {
        return applyWindow { slice in
            let vals = slice.compactMap { $0.doubleValue }
            return vals.isEmpty ? 0.0 : vals.reduce(0, +)
        }
    }

    public func std(ddof: Int = 1) -> Series<Double> {
        return applyWindow { slice in
            let vals = slice.compactMap { $0.doubleValue }
            guard vals.count > ddof else { return .nan }
            let m = vals.reduce(0, +) / Double(vals.count)
            let variance = vals.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Double(vals.count - ddof)
            return sqrt(variance)
        }
    }

    public func min() -> Series<T> {
        return applyWindow { slice in
            return slice.min(by: { a, b in a.doubleValue < b.doubleValue }) ?? slice.first ?? 0 as! T
        }
    }

    public func max() -> Series<T> {
        return applyWindow { slice in
            return slice.max(by: { a, b in a.doubleValue < b.doubleValue }) ?? slice.first ?? 0 as! T
        }
    }

    public func count() -> Series<Int> {
        return applyWindow { slice in
            return slice.count
        }
    }

    private func applyWindow<U: PandasType>(_ compute: ([T]) -> U) -> Series<U> {
        let dates: [Date]
        if let on = on {
            dates = on
        } else {
            dates = (0..<series.count).map { Date(timeIntervalSince1970: Double($0) * 86400) }
        }

        let cal = Calendar.current
        var negWindow = window
        negWindow.day = -(negWindow.day ?? 0)
        negWindow.hour = -(negWindow.hour ?? 0)
        negWindow.minute = -(negWindow.minute ?? 0)
        negWindow.second = -(negWindow.second ?? 0)
        negWindow.month = -(negWindow.month ?? 0)
        negWindow.year = -(negWindow.year ?? 0)

        var results: [U] = []

        for i in 0..<series.count {
            let currentDate = dates[i]
            let windowStart = cal.date(byAdding: negWindow, to: currentDate) ?? currentDate

            var slice: [T] = []
            for j in 0..<series.count {
                let d = dates[j]
                if d >= windowStart && d <= currentDate {
                    slice.append(series.values[j])
                }
            }

            if let minP = minPeriods, slice.count < minP {
                results.append(sentinelFor(U.self))
            } else {
                results.append(compute(slice))
            }
        }

        return Series<U>(results, index: series.index.labels, name: series.name)
    }

    private func sentinelFor<U: PandasType>(_ type: U.Type) -> U {
        if let d = Double.nan as? U { return d }
        if let f = Float.nan as? U { return f }
        if let i = 0 as? U { return i }
        if let i64 = Int64(0) as? U { return i64 }
        if let i32 = Int32(0) as? U { return i32 }
        if let b = false as? U { return b }
        return 0 as! U
    }
}

extension Series where T: PandasNumeric {

    public func rolling(window: String, on: [Date]? = nil, minPeriods: Int? = nil, closed: String = "right") -> RollingTimeWindow<T> {
        let comps = parseWindowComponents(window)
        return RollingTimeWindow(series: self, window: comps, on: on, minPeriods: minPeriods, closed: closed)
    }

    public func rolling(window: DateComponents, on: [Date]? = nil, minPeriods: Int? = nil, closed: String = "right") -> RollingTimeWindow<T> {
        return RollingTimeWindow(series: self, window: window, on: on, minPeriods: minPeriods, closed: closed)
    }
}

private func parseWindowComponents(_ window: String) -> DateComponents {
    let upper = window.uppercased()
    let numStr = upper.filter { $0.isNumber }
    let num = Int(numStr) ?? 1
    let unit = upper.filter { $0.isLetter }

    var comps = DateComponents()
    switch unit {
    case "D", "DAY", "DAYS": comps.day = num
    case "H", "HR", "HOUR", "HOURS": comps.hour = num
    case "T", "MIN", "MINUTE", "MINUTES": comps.minute = num
    case "S", "SEC", "SECOND", "SECONDS": comps.second = num
    case "W", "WEEK", "WEEKS": comps.day = num * 7
    case "M", "ME", "MONTH", "MONTHS": comps.month = num
    case "Q", "QUARTER", "QUARTERS": comps.month = num * 3
    case "Y", "YR", "YEAR", "YEARS": comps.year = num
    default: comps.day = 1
    }
    return comps
}
