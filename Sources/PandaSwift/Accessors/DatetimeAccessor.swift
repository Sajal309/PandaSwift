import Foundation

public struct DatetimeAccessor {
    private let series: Series<Double>
    private let dates: [Date]
    private let indexLabels: [String]
    private let seriesName: String?

    public init?(_ anySeries: AnySeries, index: Index) {
        let count = anySeries.count
        self.series = Series<Double>(Array(repeating: 0.0, count: count), index: index.labels)
        let rawDates: [Date] = (0..<count).compactMap { i in
            let s = anySeries.scalar(at: i)
            if let d = s.dateValue { return d }
            if let str = s.stringValue, let d = DatetimeIndex.parseDate(str) { return d }
            return nil
        }
        if rawDates.count != count { return nil }
        self.dates = rawDates
        self.indexLabels = index.labels
        self.seriesName = anySeries.name
    }

    private var calendar: Calendar { Calendar.current }

    private func intSeries(_ vals: [Int64]) -> Series<Int64> {
        Series<Int64>(vals, index: indexLabels, name: seriesName)
    }

    private func boolSeries(_ vals: [Bool]) -> Series<Bool> {
        Series<Bool>(vals, index: indexLabels, name: seriesName)
    }

    private func components(_ key: Calendar.Component) -> [Int64] {
        dates.map { Int64(calendar.component(key, from: $0)) }
    }

    public var year: Series<Int64> { intSeries(components(.year)) }
    public var month: Series<Int64> { intSeries(components(.month)) }
    public var day: Series<Int64> { intSeries(components(.day)) }
    public var hour: Series<Int64> { intSeries(components(.hour)) }
    public var minute: Series<Int64> { intSeries(components(.minute)) }
    public var second: Series<Int64> { intSeries(components(.second)) }
    public var nanosecond: Series<Int64> { intSeries(components(.nanosecond)) }

    public var weekday: Series<Int64> {
        intSeries(dates.map { Int64(calendar.component(.weekday, from: $0)) })
    }

    public var quarter: Series<Int64> {
        intSeries(dates.map {
            let m = calendar.component(.month, from: $0)
            return Int64((m - 1) / 3 + 1)
        })
    }

    public var dayofyear: Series<Int64> {
        intSeries(dates.map { Int64(calendar.ordinality(of: .day, in: .year, for: $0) ?? 0) })
    }

    public var weekofyear: Series<Int64> {
        intSeries(dates.map { Int64(calendar.component(.weekOfYear, from: $0)) })
    }

    public var microsecond: Series<Int64> {
        intSeries(dates.map { d in
            let ns = calendar.component(.nanosecond, from: d)
            return Int64(ns / 1000)
        })
    }

    public var isLeapYear: Series<Bool> {
        boolSeries(dates.map { d in
            let y = calendar.component(.year, from: d)
            return (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
        })
    }

    public var daysInMonth: Series<Int64> {
        intSeries(dates.map { d in
            let range = calendar.range(of: .day, in: .month, for: d)
            return Int64(range?.count ?? 0)
        })
    }

    public var date: Series<String> {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return Series(dates.map { df.string(from: $0) }, index: indexLabels, name: seriesName)
    }

    public var time: Series<String> {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        return Series(dates.map { df.string(from: $0) }, index: indexLabels, name: seriesName)
    }

    public func strftime(_ format: String) -> Series<String> {
        let df = DateFormatter()
        df.dateFormat = format
        return Series(dates.map { df.string(from: $0) }, index: indexLabels, name: seriesName)
    }

    public func floor(_ freq: String) -> Series<String> {
        let comp = calendarComponent(freq)
        let truncated = dates.map { d -> Date in
            let comps = truncComponents(comp, from: d)
            return calendar.date(from: comps) ?? d
        }
        return dateStrings(truncated)
    }

    public func ceil(_ freq: String) -> Series<String> {
        let comp = calendarComponent(freq)
        let ceiled = dates.map { d -> Date in
            let floorComp = truncComponents(comp, from: d)
            let fl = calendar.date(from: floorComp) ?? d
            return calendar.date(byAdding: comp, value: 1, to: fl) ?? d
        }
        return dateStrings(ceiled)
    }

    public func round(_ freq: String) -> Series<String> {
        let comp = calendarComponent(freq)
        let rounded = dates.map { d -> Date in
            let floorComp = truncComponents(comp, from: d)
            let fl = calendar.date(from: floorComp) ?? d
            let ce = calendar.date(byAdding: comp, value: 1, to: fl) ?? d
            return abs(d.timeIntervalSince(fl)) <= abs(ce.timeIntervalSince(d)) ? fl : ce
        }
        return dateStrings(rounded)
    }

    public func isMonthStart() -> Series<Bool> {
        boolSeries(dates.map { calendar.component(.day, from: $0) == 1 })
    }

    public func isMonthEnd() -> Series<Bool> {
        boolSeries(dates.map { d in
            let range = calendar.range(of: .day, in: .month, for: d)
            return calendar.component(.day, from: d) == (range?.count ?? 0)
        })
    }

    public func isQuarterStart() -> Series<Bool> {
        boolSeries(dates.map { d in
            let m = calendar.component(.month, from: d)
            return calendar.component(.day, from: d) == 1 && (m - 1) % 3 == 0
        })
    }

    public func isQuarterEnd() -> Series<Bool> {
        boolSeries(dates.map { d in
            let m = calendar.component(.month, from: d)
            if m % 3 != 0 { return false }
            let range = calendar.range(of: .day, in: .month, for: d)
            return calendar.component(.day, from: d) == (range?.count ?? 0)
        })
    }

    public func normalize() -> Series<String> {
        let normalized = dates.map { d -> Date in
            let comps = calendar.dateComponents([.year, .month, .day], from: d)
            return calendar.date(from: comps) ?? d
        }
        return dateStrings(normalized)
    }

    private func dateStrings(_ dates: [Date]) -> Series<String> {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return Series(dates.map { df.string(from: $0) }, index: indexLabels, name: seriesName)
    }

    private func calendarComponent(_ freq: String) -> Calendar.Component {
        switch freq.uppercased() {
        case "Y", "YEAR": return .year
        case "M", "MONTH": return .month
        case "W", "WEEK": return .weekOfYear
        case "D", "DAY": return .day
        case "H", "HOUR": return .hour
        case "T", "MIN", "MINUTE": return .minute
        case "S", "SEC", "SECOND": return .second
        default: return .day
        }
    }

    private func truncComponents(_ comp: Calendar.Component, from date: Date) -> DateComponents {
        switch comp {
        case .year: return calendar.dateComponents([.year], from: date)
        case .month: return calendar.dateComponents([.year, .month], from: date)
        case .day: return calendar.dateComponents([.year, .month, .day], from: date)
        case .hour: return calendar.dateComponents([.year, .month, .day, .hour], from: date)
        case .minute: return calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        case .second: return calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        default: return calendar.dateComponents([.year, .month, .day], from: date)
        }
    }
}

extension Series {
    public var dt: DatetimeAccessor? {
        DatetimeAccessor(toAnySeries(), index: index)
    }
}

extension AnySeries {
    public var dt: DatetimeAccessor? {
        let idx = Index(count: count)
        return DatetimeAccessor(self, index: idx)
    }
}
