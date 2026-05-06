import Foundation

public struct DateParseOptions {
    public var columns: [String]
    public var inferFormat: Bool = true
    public var dateParser: ((String) -> Date?)?
    public var formats: [String]?
    public var dayFirst: Bool = false
    public var yearFirst: Bool = false
    public var utc: Bool = false

    public init(columns: [String], inferFormat: Bool = true) {
        self.columns = columns
        self.inferFormat = inferFormat
    }
}

extension DataFrame {

    public mutating func parseDates(_ options: DateParseOptions) {
        let columnSet = Set(options.columns)
        for name in _columnOrder {
            guard columnSet.contains(name), let col = _columns[name] else { continue }

            let parsed: [PandasScalar] = (0..<col.count).map { i in
                let s = col.scalar(at: i)
                if s.isMissing { return .missing }

                if let parser = options.dateParser {
                    let str = s.description
                    if let date = parser(str) { return .datetime(date) }
                    return .missing
                }

                if let date = s.dateValue { return .datetime(date) }

                let str = s.description
                if let date = parseDateWithFormats(str, options: options) {
                    return .datetime(date)
                }

                if options.inferFormat {
                    if let date = inferDateFormat(str, options: options) {
                        return .datetime(date)
                    }
                }

                return .missing
            }

            _columns[name] = AnySeries.fromScalars(parsed, name: col.name, dtype: .datetime(unit: .nanosecond, timezone: nil))
        }
    }

    private func parseDateWithFormats(_ str: String, options: DateParseOptions) -> Date? {
        guard let formats = options.formats else { return nil }
        let formatter = DateFormatter()
        if options.utc { formatter.timeZone = TimeZone(secondsFromGMT: 0) }
        for fmt in formats {
            formatter.dateFormat = fmt
            if let date = formatter.date(from: str) { return date }
        }
        return nil
    }

    private func inferDateFormat(_ str: String, options: DateParseOptions) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: str) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: str) { return date }
        formatter.formatOptions = [.withFullDate]
        if let date = formatter.date(from: str) { return date }

        let df = DateFormatter()
        df.isLenient = true
        if options.utc { df.timeZone = TimeZone(secondsFromGMT: 0) }

        let commonFormats = [
            "yyyy-MM-dd HH:mm:ss",
            "yyyy-MM-dd HH:mm",
            "MM/dd/yyyy HH:mm:ss",
            "MM/dd/yyyy",
            "dd/MM/yyyy HH:mm:ss",
            "dd/MM/yyyy",
            "yyyy/MM/dd HH:mm:ss",
            "yyyy/MM/dd",
            "MM-dd-yyyy",
            "dd-MM-yyyy",
            "yyyyMMdd",
            "MMM d, yyyy",
            "MMMM d, yyyy",
            "yyyy-MM-dd'T'HH:mm:ssZ",
            "yyyy-MM-dd'T'HH:mm:ss.SSSZ",
        ]

        if options.dayFirst {
            let dayFirstFormats = [
                "dd/MM/yyyy HH:mm:ss",
                "dd/MM/yyyy",
                "dd-MM-yyyy",
                "dd.MM.yyyy",
            ]
            for fmt in dayFirstFormats + commonFormats {
                df.dateFormat = fmt
                if let date = df.date(from: str) { return date }
            }
        } else if options.yearFirst {
            let yearFirstFormats = [
                "yyyy-MM-dd HH:mm:ss",
                "yyyy-MM-dd",
                "yyyy/MM/dd HH:mm:ss",
                "yyyy/MM/dd",
                "yyyyMMdd",
            ]
            for fmt in yearFirstFormats + commonFormats {
                df.dateFormat = fmt
                if let date = df.date(from: str) { return date }
            }
        } else {
            for fmt in commonFormats {
                df.dateFormat = fmt
                if let date = df.date(from: str) { return date }
            }
        }

        return nil
    }
}

extension CSVReadOptions {

    public mutating func withParseDates(_ columns: [String], inferFormat: Bool = true) {
        parseDatesColumns = columns
        parseDatesInferFormat = inferFormat
    }

    public var parseDatesColumns: [String]? {
        get { objc_getAssociatedObject(self, &CSVReadOptions.parseDatesColumnsKey) as? [String] }
        set { objc_setAssociatedObject(self, &CSVReadOptions.parseDatesColumnsKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }

    public var parseDatesInferFormat: Bool {
        get { (objc_getAssociatedObject(self, &CSVReadOptions.parseDatesInferFormatKey) as? Bool) ?? true }
        set { objc_setAssociatedObject(self, &CSVReadOptions.parseDatesInferFormatKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
    }

    private static var parseDatesColumnsKey: UInt8 = 0
    private static var parseDatesInferFormatKey: UInt8 = 0
}

import ObjectiveC
