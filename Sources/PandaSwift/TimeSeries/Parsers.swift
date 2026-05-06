import Foundation

public struct DateTimeParseOptions {
    public var format: String?
    public var inferFormat: Bool = true
    public var exact: Bool = true
    public var utc: Bool = false
    public var dayFirst: Bool = false
    public var yearFirst: Bool = false
    public var errors: String = "raise"

    public init(format: String? = nil, inferFormat: Bool = true) {
        self.format = format
        self.inferFormat = inferFormat
    }
}

public func toDatetime(_ values: [String], format: String? = nil, inferFormat: Bool = true, utc: Bool = false) -> [Date?] {
    var opts = DateTimeParseOptions()
    opts.format = format
    opts.inferFormat = inferFormat
    opts.utc = utc
    return toDatetime(values, options: opts)
}

public func toDatetime(_ values: [String], options: DateTimeParseOptions = DateTimeParseOptions()) -> [Date?] {
    if let format = options.format {
        let df = DateFormatter()
        df.dateFormat = format
        df.isLenient = !options.exact
        if let tz = options.utc ? TimeZone(secondsFromGMT: 0) : nil { df.timeZone = tz }
        return values.map { df.date(from: $0) }
    }

    if options.inferFormat {
        return values.map { inferDate($0, options: options) }
    }

    let df = DateFormatter()
    if options.utc { df.timeZone = TimeZone(secondsFromGMT: 0) }
    return values.map { df.date(from: $0) }
}

public func toDatetime(_ values: [Int64]) -> DatetimeIndex {
    DatetimeIndex(values.map { Date(timeIntervalSince1970: Double($0)) })
}

public func toDatetime(_ values: [Double]) -> DatetimeIndex {
    DatetimeIndex(values.map { Date(timeIntervalSince1970: $0) })
}

public func toDatetime(_ values: [Date]) -> DatetimeIndex {
    DatetimeIndex(values)
}

private func inferDate(_ str: String, options: DateTimeParseOptions) -> Date? {
    let trimmed = str.trimmingCharacters(in: .whitespaces)

    let isoFormatter = ISO8601DateFormatter()
    isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let d = isoFormatter.date(from: trimmed) { return d }
    isoFormatter.formatOptions = [.withInternetDateTime]
    if let d = isoFormatter.date(from: trimmed) { return d }
    isoFormatter.formatOptions = [.withFullDate]
    if let d = isoFormatter.date(from: trimmed) { return d }

    if let num = Double(trimmed) {
        if num > 1e12 {
            return Date(timeIntervalSince1970: num / 1000.0)
        }
        return Date(timeIntervalSince1970: num)
    }

    let df = DateFormatter()
    df.isLenient = true
    if options.utc { df.timeZone = TimeZone(secondsFromGMT: 0) }

    var formats = [
        "yyyy-MM-dd HH:mm:ss.SSS",
        "yyyy-MM-dd HH:mm:ss",
        "yyyy-MM-dd HH:mm",
        "yyyy-MM-dd",
        "MM/dd/yyyy HH:mm:ss",
        "MM/dd/yyyy",
        "dd/MM/yyyy HH:mm:ss",
        "dd/MM/yyyy",
        "yyyy/MM/dd HH:mm:ss",
        "yyyy/MM/dd",
        "dd-MM-yyyy HH:mm:ss",
        "dd-MM-yyyy",
        "MM-dd-yyyy",
        "yyyyMMdd",
        "MMM d, yyyy",
        "MMMM d, yyyy",
        "yyyy-MM-dd'T'HH:mm:ss",
        "yyyy-MM-dd'T'HH:mm:ss.SSS",
        "yyyy-MM-dd'T'HH:mm:ssZ",
        "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
        "EEE, dd MMM yyyy HH:mm:ss Z",
        "E, d MMM yyyy HH:mm:ss Z",
    ]

    if options.dayFirst {
        let dayFirstFormats = ["dd/MM/yyyy HH:mm:ss", "dd/MM/yyyy", "dd-MM-yyyy", "dd.MM.yyyy"]
        formats = dayFirstFormats + formats
    } else if options.yearFirst {
        let yearFirstFormats = ["yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd", "yyyy/MM/dd HH:mm:ss", "yyyy/MM/dd", "yyyyMMdd"]
        formats = yearFirstFormats + formats
    }

    for fmt in formats {
        df.dateFormat = fmt
        if let d = df.date(from: trimmed) { return d }
    }

    return nil
}
