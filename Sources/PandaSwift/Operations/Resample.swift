import Foundation

public enum ResampleFrequency: String, CaseIterable {
    case day = "1D"
    case week = "1W"
    case month = "1M"
    case quarter = "1Q"
    case year = "1Y"

    var calendarComponent: Calendar.Component {
        switch self {
        case .day: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .quarter: return .quarter
        case .year: return .year
        }
    }
}

public struct Resampler {
    let dataframe: DataFrame
    let dateColumn: String?
    let dateIndex: DatetimeIndex?
    let frequency: ResampleFrequency

    init(df: DataFrame, dateColumn: String?, dateIndex: DatetimeIndex?, freq: ResampleFrequency) {
        self.dataframe = df
        self.dateColumn = dateColumn
        self.dateIndex = dateIndex
        self.frequency = freq
    }

    private func bucketDates() -> [Date: [Int]] {
        let dates: [Date]
        if let dtIdx = dateIndex {
            dates = dtIdx.dates
        } else if let colName = dateColumn, let col = dataframe[colName] {
            dates = (0..<dataframe.rowCount).compactMap { i -> Date? in
                let s = col.scalar(at: i)
                if let d = s.dateValue { return d }
                if let str = s.stringValue, let d = DatetimeIndex.parseDate(str) { return d }
                return nil
            }
        } else {
            dates = []
        }

        let calendar = Calendar.current
        var buckets: [Date: [Int]] = [:]
        for (i, date) in dates.enumerated() {
            guard let truncated = truncate(date, to: frequency, calendar: calendar) else { continue }
            buckets[truncated, default: []].append(i)
        }
        return buckets
    }

    private func truncate(_ date: Date, to freq: ResampleFrequency, calendar: Calendar) -> Date? {
        var components: Set<Calendar.Component>
        switch freq {
        case .day: components = [.year, .month, .day]
        case .week: components = [.yearForWeekOfYear, .weekOfYear]
        case .month: components = [.year, .month]
        case .quarter:
            var c = calendar.dateComponents([.year, .month], from: date)
            c.month = ((c.month! - 1) / 3) * 3 + 1
            return calendar.date(from: c)
        case .year: components = [.year]
        }
        return calendar.date(from: calendar.dateComponents(components, from: date))
    }

    public func mean() -> DataFrame? { return aggregate(operation: .mean) }
    public func sum() -> DataFrame? { return aggregate(operation: .sum) }
    public func min() -> DataFrame? { return aggregate(operation: .min) }
    public func max() -> DataFrame? { return aggregate(operation: .max) }
    public func count() -> DataFrame? { return aggregate(operation: .count) }

    private func aggregate(operation: AggOperation) -> DataFrame? {
        let buckets = bucketDates()
        guard !buckets.isEmpty else { return nil }

        let sortedKeys = buckets.keys.sorted()
        var dateLabels: [String] = []

        let numericCols = dataframe._columnOrder.filter {
            guard let col = dataframe[$0] else { return false }
            return col.dtype.isNumeric
        }

        var colResults: [String: [Double]] = [:]
        for name in numericCols { colResults[name] = [] }

        for key in sortedKeys {
            dateLabels.append(isoFormatter.string(from: key))
            let indices = buckets[key]!
            for name in numericCols {
                guard let col = dataframe[name] else { continue }
                let vals = indices.compactMap { col.scalar(at: $0).doubleValue }
                colResults[name]!.append(aggregateValues(vals, op: operation))
            }
        }

        var cols: [(String, AnySeries)] = []
        cols.append(("date", AnySeries.string(dateLabels, name: "date")))
        for (name, values) in colResults {
            cols.append((name, AnySeries.float(values, name: name)))
        }
        return DataFrame(cols: cols)
    }

    private func aggregateValues(_ values: [Double], op: AggOperation) -> Double {
        guard !values.isEmpty else { return .nan }
        switch op {
        case .sum: return values.reduce(0, +)
        case .mean: return values.reduce(0, +) / Double(values.count)
        case .min: return values.min() ?? .nan
        case .max: return values.max() ?? .nan
        case .std:
            guard values.count > 1 else { return .nan }
            let m = values.reduce(0, +) / Double(values.count)
            let variance = values.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Double(values.count - 1)
            return sqrt(variance)
        case .count: return Double(values.count)
        }
    }
}

extension DataFrame {
    public func resample(
        by dateColumn: String? = nil,
        with dateIndex: DatetimeIndex? = nil,
        frequency: ResampleFrequency
    ) -> Resampler {
        Resampler(df: self, dateColumn: dateColumn, dateIndex: dateIndex, freq: frequency)
    }

    public func resample(
        with dateIndex: DatetimeIndex,
        frequency: ResampleFrequency
    ) -> Resampler {
        Resampler(df: self, dateColumn: nil, dateIndex: dateIndex, freq: frequency)
    }
}
