import Foundation

public struct DatetimeIndex {
    public let name: String?
    public let dates: [Date]
    public let timezone: TimeZone?

    public var count: Int { dates.count }

    public init(_ dates: [Date], name: String? = nil, timezone: TimeZone? = nil) {
        self.dates = dates
        self.name = name
        self.timezone = timezone
    }

    public func label(at position: Int) -> String {
        DatetimeIndex.formatDate(dates[position])
    }

    public static func formatDate(_ date: Date) -> String {
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime]
        return fmt.string(from: date)
    }

    public init(from strings: [String], name: String? = nil, timezone: TimeZone? = nil) {
        self.dates = strings.compactMap { DatetimeIndex.parseDate($0) }
        self.name = name
        self.timezone = timezone
    }

    public func dtYear() -> [Int] { dates.map { Calendar.current.component(.year, from: $0) } }
    public func dtMonth() -> [Int] { dates.map { Calendar.current.component(.month, from: $0) } }
    public func dtDay() -> [Int] { dates.map { Calendar.current.component(.day, from: $0) } }
    public func dtWeekday() -> [Int] { dates.map { Calendar.current.component(.weekday, from: $0) } }
    public func dtQuarter() -> [Int] { dates.map { (Calendar.current.component(.month, from: $0) - 1) / 3 + 1 } }

    public func dtFloor(_ component: Calendar.Component) -> DatetimeIndex {
        let cal = Calendar.current
        let compsSet = DatetimeIndex.truncComponents(for: component)
        let truncated = dates.map { cal.date(from: cal.dateComponents(compsSet, from: $0)) ?? $0 }
        return DatetimeIndex(truncated, name: name, timezone: timezone)
    }

    public func dtCeil(_ component: Calendar.Component) -> DatetimeIndex {
        let cal = Calendar.current
        let compsSet = DatetimeIndex.truncComponents(for: component)
        let ceiled = dates.map { date in
            let floored = cal.date(from: cal.dateComponents(compsSet, from: date)) ?? date
            return cal.date(byAdding: component, value: 1, to: floored) ?? date
        }
        return DatetimeIndex(ceiled, name: name, timezone: timezone)
    }

    public func dtRound(_ component: Calendar.Component) -> DatetimeIndex {
        let f = dtFloor(component)
        let c = dtCeil(component)
        let rounded = (0..<dates.count).map { i -> Date in
            abs(dates[i].timeIntervalSince(f.dates[i])) <= abs(c.dates[i].timeIntervalSince(dates[i])) ? f.dates[i] : c.dates[i]
        }
        return DatetimeIndex(rounded, name: name, timezone: timezone)
    }

    public func strftime(_ format: String) -> [String] {
        let df = DateFormatter()
        df.dateFormat = format
        if let tz = timezone { df.timeZone = tz }
        return dates.map { df.string(from: $0) }
    }

    public func toIndex() -> Index {
        Index(dates.map { DatetimeIndex.formatDate($0) })
    }

    public static func parseDate(_ str: String) -> Date? {
        let fmt = ISO8601DateFormatter()
        fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = fmt.date(from: str) { return d }
        fmt.formatOptions = [.withInternetDateTime]
        if let d = fmt.date(from: str) { return d }
        fmt.formatOptions = [.withFullDate]
        return fmt.date(from: str)
    }

    private static func truncComponents(for component: Calendar.Component) -> Set<Calendar.Component> {
        switch component {
        case .year: return [.year]
        case .month: return [.year, .month]
        case .day: return [.year, .month, .day]
        case .hour: return [.year, .month, .day, .hour]
        case .minute: return [.year, .month, .day, .hour, .minute]
        case .second: return [.year, .month, .day, .hour, .minute, .second]
        case .weekOfYear: return [.yearForWeekOfYear, .weekOfYear]
        default: return [.year, .month, .day]
        }
    }
}

extension DatetimeIndex: IndexProtocol {
    public var isRangeIndex: Bool { false }

    public func positions(for label: String) -> [Int] {
        dates.enumerated().compactMap { i, d in
            DatetimeIndex.formatDate(d) == label ? i : nil
        }
    }

    public func slice(_ range: Range<Int>) -> AnyIndex {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(count, range.upperBound)
        if lower < upper {
            return AnyIndex(LabelIndex(Array(dates[lower..<upper]).map { DatetimeIndex.formatDate($0) }))
        }
        return AnyIndex(LabelIndex([]))
    }

    public func reorder(_ indices: [Int]) -> AnyIndex {
        return AnyIndex(LabelIndex(indices.map { label(at: $0) }))
    }

    public func appendLabel(_ label: String) -> AnyIndex {
        var newDates = dates
        if let d = DatetimeIndex.parseDate(label) { newDates.append(d) }
        return AnyIndex(LabelIndex(newDates.map { DatetimeIndex.formatDate($0) }))
    }
}

extension DatetimeIndex: CustomStringConvertible {
    public var description: String {
        "DatetimeIndex([\(dates.prefix(3).map { DatetimeIndex.formatDate($0) }.joined(separator: ", "))\(dates.count > 3 ? ", ..." : "")])"
    }
}

extension AnyIndex {
    public init(_ dtIndex: DatetimeIndex) {
        self = AnyIndex(LabelIndex(dtIndex.dates.map { DatetimeIndex.formatDate($0) }, name: dtIndex.name))
    }
}
