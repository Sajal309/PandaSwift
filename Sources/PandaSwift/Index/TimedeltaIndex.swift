import Foundation

public struct TimedeltaIndex {
    public let name: String?
    public let deltas: [TimeInterval]
    public let unit: DateTimeUnit

    public var count: Int { deltas.count }

    public init(_ deltas: [TimeInterval], unit: DateTimeUnit = .second, name: String? = nil) {
        self.deltas = deltas
        self.unit = unit
        self.name = name
    }

    public init(from strings: [String], unit: DateTimeUnit = .second, name: String? = nil) {
        self.deltas = strings.compactMap { TimedeltaIndex.parseDelta($0, to: unit) }
        self.unit = unit
        self.name = name
    }

    public var totalSeconds: [Double] {
        deltas.map { $0 / unitScale * secondsPerUnit() }
    }

    public var totalNanoseconds: [Double] {
        deltas.map { $0 / unitScale * nanosecondsPerUnit() }
    }

    public var days: [Int] {
        deltas.map { Int($0 / unitScale * secondsPerUnit() / 86400.0) }
    }

    public func label(at position: Int) -> String {
        formatDelta(deltas[position])
    }

    public func slice(_ range: Range<Int>) -> TimedeltaIndex {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(deltas.count, range.upperBound)
        guard lower < upper else { return TimedeltaIndex([], unit: unit, name: name) }
        return TimedeltaIndex(Array(deltas[lower..<upper]), unit: unit, name: name)
    }

    private var unitScale: Double {
        switch unit {
        case .nanosecond: return 1_000_000_000.0
        case .microsecond: return 1_000_000.0
        case .millisecond: return 1_000.0
        case .second: return 1.0
        case .day: return 1.0 / 86400.0
        }
    }

    private func secondsPerUnit() -> Double {
        switch unit { case .nanosecond: return 1e-9; case .microsecond: return 1e-6; case .millisecond: return 0.001; case .second: return 1; case .day: return 86400 }
    }

    private func nanosecondsPerUnit() -> Double {
        switch unit { case .nanosecond: return 1; case .microsecond: return 1_000; case .millisecond: return 1_000_000; case .second: return 1_000_000_000; case .day: return 86_400_000_000_000.0 }
    }

    public static func parseDelta(_ str: String, to unit: DateTimeUnit) -> TimeInterval? {
        let trimmed = str.trimmingCharacters(in: .whitespaces)
        let patterns: [(String, Double)] = [
            ("days", 86400.0), ("day", 86400.0), ("d", 86400.0),
            ("hours", 3600.0), ("hour", 3600.0), ("h", 3600.0),
            ("minutes", 60.0), ("minute", 60.0), ("min", 60.0), ("m", 60.0),
            ("seconds", 1.0), ("second", 1.0), ("s", 1.0),
            ("ms", 0.001), ("us", 1e-6), ("ns", 1e-9),
        ]
        let lower = trimmed.lowercased()
        for (suffix, multiplier) in patterns {
            if lower.hasSuffix(suffix) {
                let numStr = lower.replacingOccurrences(of: suffix, with: "").trimmingCharacters(in: .whitespaces)
                if let num = Double(numStr) {
                    return num * multiplier / TimedeltaIndex.secsToUnit(unit)
                }
            }
        }
        if let num = Double(trimmed) { return num / TimedeltaIndex.secsToUnit(unit) }
        return nil
    }

    private static func secsToUnit(_ unit: DateTimeUnit) -> Double {
        switch unit { case .second: return 1; case .millisecond: return 1_000; case .microsecond: return 1_000_000; case .nanosecond: return 1_000_000_000; case .day: return 1.0 / 86400 }
    }

    private func formatDelta(_ delta: TimeInterval) -> String {
        let secs = delta * unitScale * secondsPerUnit()
        let absSec = abs(secs)
        if absSec >= 86400 { return "\(Int(secs / 86400)) days" }
        if absSec >= 3600 {
            let h = Int(secs / 3600); let m = Int((secs.truncatingRemainder(dividingBy: 3600)) / 60)
            return "\(h):\(String(format: "%02d", m))"
        }
        return "\(secs)s"
    }
}

extension TimedeltaIndex: Equatable {
    public static func == (lhs: TimedeltaIndex, rhs: TimedeltaIndex) -> Bool {
        lhs.deltas == rhs.deltas
    }
}
