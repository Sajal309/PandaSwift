import Foundation

extension DatetimeIndex {

    public func tzLocalize(_ timezone: TimeZone, ambiguous: String = "raise") -> DatetimeIndex {
        let cal = Calendar.current
        let localized = dates.map { date -> Date in
            var comps = cal.dateComponents(in: timezone, from: date)
            comps.timeZone = timezone
            return cal.date(from: comps) ?? date
        }
        return DatetimeIndex(localized, name: name, timezone: timezone)
    }

    public func tzLocalize(_ timezoneID: String, ambiguous: String = "raise") -> DatetimeIndex? {
        guard let tz = TimeZone(identifier: timezoneID) else { return nil }
        return tzLocalize(tz, ambiguous: ambiguous)
    }

    public func tzConvert(_ timezone: TimeZone) -> DatetimeIndex {
        let localized = dates.map { date in
            date.addingTimeInterval(TimeInterval(timezone.secondsFromGMT(for: date) - (self.timezone?.secondsFromGMT(for: date) ?? 0)))
        }
        return DatetimeIndex(localized, name: name, timezone: timezone)
    }

    public func tzConvert(_ timezoneID: String) -> DatetimeIndex? {
        guard let tz = TimeZone(identifier: timezoneID) else { return nil }
        return tzConvert(tz)
    }

    public var isUtc: Bool {
        timezone?.secondsFromGMT() == 0
    }

    public var isDaylightSaving: [Bool] {
        guard let tz = timezone else { return dates.map { _ in false } }
        return dates.map { tz.isDaylightSavingTime(for: $0) }
    }

    public var utcOffsets: [Int] {
        guard let tz = timezone else { return dates.map { _ in 0 } }
        return dates.map { tz.secondsFromGMT(for: $0) }
    }
}

extension Date {

    public func tzLocalize(_ timezone: TimeZone) -> Date {
        var cal = Calendar.current
        cal.timeZone = timezone
        var comps = cal.dateComponents(in: timezone, from: self)
        comps.timeZone = timezone
        return cal.date(from: comps) ?? self
    }

    public func tzConvert(from sourceTZ: TimeZone, to targetTZ: TimeZone) -> Date {
        let offset = targetTZ.secondsFromGMT(for: self) - sourceTZ.secondsFromGMT(for: self)
        return addingTimeInterval(TimeInterval(offset))
    }

    public func inTimezone(_ timezone: TimeZone) -> DateComponents {
        var cal = Calendar.current
        cal.timeZone = timezone
        return cal.dateComponents([.year, .month, .day, .hour, .minute, .second, .nanosecond, .weekday, .weekOfYear], from: self)
    }
}
