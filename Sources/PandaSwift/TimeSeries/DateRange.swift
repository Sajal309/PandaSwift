import Foundation

public enum DateRangeFrequency: Equatable {
    case second(Int)
    case minute(Int)
    case hour(Int)
    case day(Int)
    case week(Int)
    case month(Int)
    case quarter(Int)
    case year(Int)
    case businessDay(Int)

    public init?(_ freq: String) {
        let upper = freq.uppercased()
        let numStr = upper.filter { $0.isNumber || $0 == "-" }
        let num = Int(numStr) ?? 1
        let unit = upper.filter { $0.isLetter }

        switch unit {
        case "S", "SEC": self = .second(num)
        case "T", "MIN": self = .minute(num)
        case "H": self = .hour(num)
        case "D": self = .day(num)
        case "W": self = .week(num)
        case "M", "ME", "MS": self = .month(num)
        case "Q": self = .quarter(num)
        case "Y", "A": self = .year(num)
        case "B", "BD": self = .businessDay(num)
        default: return nil
        }
    }

    public var stringValue: String {
        switch self {
        case .second(let n): return "\(n)S"
        case .minute(let n): return "\(n)T"
        case .hour(let n): return "\(n)H"
        case .day(let n): return "\(n)D"
        case .week(let n): return "\(n)W"
        case .month(let n): return "\(n)M"
        case .quarter(let n): return "\(n)Q"
        case .year(let n): return "\(n)Y"
        case .businessDay(let n): return "\(n)B"
        }
    }

    var calendarComponent: Calendar.Component {
        switch self {
        case .second: return .second
        case .minute: return .minute
        case .hour: return .hour
        case .day, .businessDay: return .day
        case .week: return .weekOfYear
        case .month: return .month
        case .quarter: return .quarter
        case .year: return .year
        }
    }
}

public func dateRange(
    start: Date,
    end: Date? = nil,
    periods: Int? = nil,
    freq: DateRangeFrequency = .day(1),
    tz: TimeZone? = nil,
    normalize: Bool = false
) -> DatetimeIndex {
    var cal = Calendar.current
    if let tz = tz { cal.timeZone = tz }

    var dates: [Date] = []
    var current = start

    if let periods = periods {
        for _ in 0..<periods {
            dates.append(normalize ? normalizeDate(current, cal: cal) : current)
            current = advance(current, by: freq, cal: cal)
        }
        return DatetimeIndex(dates, timezone: tz)
    }

    guard let end = end else {
        return DatetimeIndex([start], timezone: tz)
    }

    while current <= end {
        dates.append(normalize ? normalizeDate(current, cal: cal) : current)
        current = advance(current, by: freq, cal: cal)
    }

    return DatetimeIndex(dates, timezone: tz)
}

public func dateRange(
    start: String,
    end: String? = nil,
    periods: Int? = nil,
    freq: DateRangeFrequency = .day(1),
    tz: TimeZone? = nil
) -> DatetimeIndex? {
    guard let startDate = DatetimeIndex.parseDate(start) else { return nil }
    let endDate = end.flatMap { DatetimeIndex.parseDate($0) }
    return dateRange(start: startDate, end: endDate, periods: periods, freq: freq, tz: tz)
}

public func bdateRange(
    start: Date,
    end: Date? = nil,
    periods: Int? = nil,
    freq: DateRangeFrequency = .businessDay(1),
    tz: TimeZone? = nil
) -> DatetimeIndex {
    var cal = Calendar.current
    if let tz = tz { cal.timeZone = tz }

    var dates: [Date] = []
    var current = start

    if let periods = periods {
        var count = 0
        while count < periods {
            if isBusinessDay(current, cal: cal) {
                dates.append(current)
                count += 1
            }
            current = advance(current, by: freq, cal: cal)
        }
        return DatetimeIndex(dates, timezone: tz)
    }

    guard let end = end else {
        return DatetimeIndex([start], timezone: tz)
    }

    while current <= end {
        if isBusinessDay(current, cal: cal) {
            dates.append(current)
        }
        current = advance(current, by: freq, cal: cal)
    }

    return DatetimeIndex(dates, timezone: tz)
}

public func bdateRange(
    start: String,
    end: String? = nil,
    periods: Int? = nil,
    freq: DateRangeFrequency = .businessDay(1),
    tz: TimeZone? = nil
) -> DatetimeIndex? {
    guard let startDate = DatetimeIndex.parseDate(start) else { return nil }
    let endDate = end.flatMap { DatetimeIndex.parseDate($0) }
    return bdateRange(start: startDate, end: endDate, periods: periods, freq: freq, tz: tz)
}

private func advance(_ date: Date, by freq: DateRangeFrequency, cal: Calendar) -> Date {
    switch freq {
    case .second(let n):
        return cal.date(byAdding: .second, value: n, to: date) ?? date
    case .minute(let n):
        return cal.date(byAdding: .minute, value: n, to: date) ?? date
    case .hour(let n):
        return cal.date(byAdding: .hour, value: n, to: date) ?? date
    case .day(let n):
        return cal.date(byAdding: .day, value: n, to: date) ?? date
    case .week(let n):
        return cal.date(byAdding: .weekOfYear, value: n, to: date) ?? date
    case .month(let n):
        return cal.date(byAdding: .month, value: n, to: date) ?? date
    case .quarter(let n):
        return cal.date(byAdding: .month, value: n * 3, to: date) ?? date
    case .year(let n):
        return cal.date(byAdding: .year, value: n, to: date) ?? date
    case .businessDay(let n):
        var result = date
        for _ in 0..<abs(n) {
            repeat {
                result = cal.date(byAdding: .day, value: n > 0 ? 1 : -1, to: result) ?? result
            } while !isBusinessDay(result, cal: cal)
        }
        return result
    }
}

private func isBusinessDay(_ date: Date, cal: Calendar) -> Bool {
    let weekday = cal.component(.weekday, from: date)
    return weekday != 1 && weekday != 7
}

private func normalizeDate(_ date: Date, cal: Calendar) -> Date {
    let comps = cal.dateComponents([.year, .month, .day], from: date)
    return cal.date(from: comps) ?? date
}
