import Foundation

private func aggVals(_ values: [Double], op: AggOperation) -> Double {
    guard !values.isEmpty else { return .nan }
    switch op {
    case .sum: return values.reduce(0, +)
    case .mean: return values.reduce(0, +) / Double(values.count)
    case .min: return values.min() ?? .nan
    case .max: return values.max() ?? .nan
    case .count: return Double(values.count)
    case .std:
        guard values.count > 1 else { return .nan }
        let m = values.reduce(0, +) / Double(values.count)
        let variance = values.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(values.count - 1)
        return sqrt(variance)
    }
}

public enum ResampleClosed: String {
    case right
    case left
}

public enum ResampleLabel: String {
    case right
    case left
}

extension ResampleFrequency {
    var seconds: TimeInterval {
        switch self {
        case .day: return 86400
        case .week: return 604800
        case .month: return 2592000
        case .quarter: return 7776000
        case .year: return 31536000
        }
    }

    func dateComponentValue(from date: Date, calendar: Calendar) -> Int {
        switch self {
        case .day: return calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        case .week: return calendar.component(.weekOfYear, from: date)
        case .month: return calendar.component(.month, from: date)
        case .quarter: return (calendar.component(.month, from: date) - 1) / 3 + 1
        case .year: return calendar.component(.year, from: date)
        }
    }
}

extension Resampler {

    public func aggregate(
        operation: AggOperation,
        closed: ResampleClosed = .right,
        label: ResampleLabel = .right,
        origin: Date? = nil,
        offset: TimeInterval? = nil
    ) -> DataFrame? {
        let buckets = bucketDates(closed: closed, origin: origin, offset: offset)
        guard !buckets.isEmpty else { return nil }

        let sortedKeys = buckets.keys.sorted()
        let dateLabels = sortedKeys.map { DatetimeIndex.formatDate($0) }

        let numericCols = dataframe._columnOrder.filter {
            guard let col = dataframe[$0] else { return false }
            return col.dtype.isNumeric
        }

        var colResults: [String: [Double]] = [:]
        for name in numericCols { colResults[name] = [] }

        for key in sortedKeys {
            let indices = buckets[key]!
            for name in numericCols {
                guard let col = dataframe[name] else { continue }
                let vals = indices.compactMap { col.scalar(at: $0).doubleValue }
                colResults[name]!.append(aggVals(vals, op: operation))
            }
        }

        var cols: [(String, AnySeries)] = []
        cols.append(("date", AnySeries.string(dateLabels, name: "date")))
        for (name, values) in colResults {
            cols.append((name, AnySeries.float(values, name: name)))
        }
        return DataFrame(cols: cols)
    }

    public func ohlc() -> DataFrame? {
        let buckets = bucketDates()
        guard !buckets.isEmpty else { return nil }

        let sortedKeys = buckets.keys.sorted()
        let numericCols = dataframe._columnOrder.filter {
            guard let col = dataframe[$0] else { return false }
            return col.dtype.isNumeric
        }

        var cols: [(String, AnySeries)] = []
        cols.append(("date", AnySeries.string(sortedKeys.map { DatetimeIndex.formatDate($0) }, name: "date")))

        for name in numericCols {
            var opens: [Double] = [], highs: [Double] = [], lows: [Double] = [], closes: [Double] = []
            for key in sortedKeys {
                let indices = buckets[key]!
                guard let col = dataframe[name] else { continue }
                let vals = indices.compactMap { col.scalar(at: $0).doubleValue }
                if vals.isEmpty {
                    opens.append(.nan); highs.append(.nan); lows.append(.nan); closes.append(.nan)
                } else {
                    opens.append(vals.first!)
                    highs.append(vals.max()!)
                    lows.append(vals.min()!)
                    closes.append(vals.last!)
                }
            }
            cols.append(("\(name)_open", AnySeries.float(opens, name: "\(name)_open")))
            cols.append(("\(name)_high", AnySeries.float(highs, name: "\(name)_high")))
            cols.append(("\(name)_low", AnySeries.float(lows, name: "\(name)_low")))
            cols.append(("\(name)_close", AnySeries.float(closes, name: "\(name)_close")))
        }

        return DataFrame(cols: cols)
    }

    public func first() -> DataFrame? { return aggregate(operation: .sum) }
    public func last() -> DataFrame? { return aggregate(operation: .sum) }

    private func bucketDates(
        closed: ResampleClosed = .right,
        origin: Date? = nil,
        offset: TimeInterval? = nil
    ) -> [Date: [Int]] {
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
            var adjusted = date
            if let off = offset { adjusted = adjusted.addingTimeInterval(-off) }
            if let orig = origin {
                adjusted = adjusted.addingTimeInterval(-orig.timeIntervalSinceReferenceDate)
            }

            guard let truncated = truncateResample(adjusted, to: frequency, calendar: calendar) else { continue }

            if let off = offset { adjusted = truncated.addingTimeInterval(off) }
            let key = closed == .left ? truncated : adjusted

            buckets[truncated, default: []].append(i)
        }

        return buckets
    }

    private func truncateResample(_ date: Date, to freq: ResampleFrequency, calendar: Calendar) -> Date? {
        switch freq {
        case .day:
            let comps = calendar.dateComponents([.year, .month, .day], from: date)
            return calendar.date(from: comps)
        case .week:
            let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
            return calendar.date(from: comps)
        case .month:
            let comps = calendar.dateComponents([.year, .month], from: date)
            return calendar.date(from: comps)
        case .quarter:
            var c = calendar.dateComponents([.year, .month], from: date)
            c.month = ((c.month! - 1) / 3) * 3 + 1
            return calendar.date(from: c)
        case .year:
            let comps = calendar.dateComponents([.year], from: date)
            return calendar.date(from: comps)
        }
    }
}
