import Foundation

extension DataFrame {

    public func asfreq(_ freq: DateRangeFrequency, method: String? = nil) -> DataFrame? {
        guard let dateCol = findDateColumn() else { return nil }

        let dates = extractDates(from: dateCol)
        guard !dates.isEmpty else { return nil }

        let cal = Calendar.current
        let fullRange = dateRange(start: dates.first!, end: dates.last!, freq: freq)
        let targetDates = fullRange.dates

        var dateIndexMap: [Date: Int] = [:]
        for (i, d) in dates.enumerated() {
            let truncated = truncateToFreq(d, freq: freq, cal: cal)
            dateIndexMap[truncated] = i
        }

        var cols: [(String, AnySeries)] = []
        cols.append(("date", AnySeries.string(targetDates.map { DatetimeIndex.formatDate($0) }, name: "date")))

        for colName in _columnOrder {
            guard colName != dateCol, let col = _columns[colName] else { continue }
            if !col.dtype.isNumeric { continue }

            var values: [PandasScalar] = []
            for targetDate in targetDates {
                let truncated = truncateToFreq(targetDate, freq: freq, cal: cal)
                if let idx = dateIndexMap[truncated] {
                    values.append(col.scalar(at: idx))
                } else {
                    if let m = method {
                        values.append(fillMethod(col, method: m, freq: freq, cal: cal))
                    } else {
                        values.append(.missing)
                    }
                }
            }
            cols.append((colName, AnySeries.fromScalars(values, name: col.name, dtype: col.dtype)))
        }

        return DataFrame(cols: cols)
    }

    public func atTime(_ time: String) -> DataFrame? {
        guard let dateCol = findDateColumn() else { return nil }
        let dates = extractDates(from: dateCol)

        let targetComps = parseTime(time)
        let cal = Calendar.current

        var keepIndices: [Int] = []
        for (i, date) in dates.enumerated() {
            let comps = cal.dateComponents([.hour, .minute, .second], from: date)
            if comps.hour == targetComps.hour && comps.minute == targetComps.minute && comps.second == targetComps.second {
                keepIndices.append(i)
            }
        }

        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            cols.append((name, col.take(keepIndices)))
        }
        return DataFrame(cols: cols, index: Index(keepIndices.map { index.label(at: $0) }))
    }

    public func betweenTime(_ startTime: String, _ endTime: String, includeStart: Bool = true, includeEnd: Bool = true) -> DataFrame? {
        guard let dateCol = findDateColumn() else { return nil }
        let dates = extractDates(from: dateCol)

        let startComps = parseTime(startTime)
        let endComps = parseTime(endTime)
        let cal = Calendar.current

        let startSeconds = startComps.hour! * 3600 + startComps.minute! * 60 + startComps.second!
        let endSeconds = endComps.hour! * 3600 + endComps.minute! * 60 + endComps.second!

        var keepIndices: [Int] = []
        for (i, date) in dates.enumerated() {
            let comps = cal.dateComponents([.hour, .minute, .second], from: date)
            let seconds = comps.hour! * 3600 + comps.minute! * 60 + comps.second!

            if includeStart && includeEnd {
                if seconds >= startSeconds && seconds <= endSeconds { keepIndices.append(i) }
            } else if includeStart {
                if seconds >= startSeconds && seconds < endSeconds { keepIndices.append(i) }
            } else if includeEnd {
                if seconds > startSeconds && seconds <= endSeconds { keepIndices.append(i) }
            } else {
                if seconds > startSeconds && seconds < endSeconds { keepIndices.append(i) }
            }
        }

        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            cols.append((name, col.take(keepIndices)))
        }
        return DataFrame(cols: cols, index: Index(keepIndices.map { index.label(at: $0) }))
    }

    private func findDateColumn() -> String? {
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if case .datetime = col.dtype { return name }
        }
        return nil
    }

    private func extractDates(from colName: String) -> [Date] {
        guard let col = _columns[colName] else { return [] }
        return (0..<col.count).compactMap { i in
            let s = col.scalar(at: i)
            if let d = s.dateValue { return d }
            if let str = s.stringValue, let d = DatetimeIndex.parseDate(str) { return d }
            return nil
        }
    }

    private func truncateToFreq(_ date: Date, freq: DateRangeFrequency, cal: Calendar) -> Date {
        var comps: Set<Calendar.Component>
        switch freq {
        case .second: comps = [.year, .month, .day, .hour, .minute, .second]
        case .minute: comps = [.year, .month, .day, .hour, .minute]
        case .hour: comps = [.year, .month, .day, .hour]
        case .day, .businessDay: comps = [.year, .month, .day]
        case .week: comps = [.yearForWeekOfYear, .weekOfYear]
        case .month: comps = [.year, .month]
        case .quarter:
            var c = cal.dateComponents([.year, .month], from: date)
            c.month = ((c.month! - 1) / 3) * 3 + 1
            return cal.date(from: c) ?? date
        case .year: comps = [.year]
        }
        return cal.date(from: cal.dateComponents(comps, from: date)) ?? date
    }

    private func fillMethod(_ col: AnySeries, method: String, freq: DateRangeFrequency, cal: Calendar) -> PandasScalar {
        return .missing
    }

    private func parseTime(_ time: String) -> DateComponents {
        let parts = time.components(separatedBy: ":")
        var comps = DateComponents()
        if parts.count >= 1 { comps.hour = Int(parts[0]) }
        if parts.count >= 2 { comps.minute = Int(parts[1]) }
        if parts.count >= 3 { comps.second = Int(parts[2]) }
        return comps
    }
}

extension Series {
    public func asfreq(_ freq: DateRangeFrequency) -> DataFrame? {
        let df = DataFrame(["values": toAnySeries()])
        return df.asfreq(freq)
    }
}
