import Foundation

// MARK: - StringAccessor

public struct StringAccessor {
    private let series: Series<String>
    private let values: [String]
    private let indexLabels: [String]
    private let seriesName: String?

    public init(_ series: Series<String>) {
        self.series = series
        self.values = series.values
        self.indexLabels = series.index.labels
        self.seriesName = series.name
    }

    private func makeStr(_ vals: [String]) -> Series<String> {
        Series(vals, index: indexLabels, name: seriesName)
    }

    private func makeBool(_ vals: [Bool]) -> Series<Bool> {
        Series<Bool>(vals, index: indexLabels, name: seriesName)
    }

    // MARK: - Existing methods (passthrough)

    public func lowercased() -> Series<String> { series.lowercased() }
    public func uppercased() -> Series<String> { series.uppercased() }
    public func contains(_ substring: String, caseSensitive: Bool = true) -> Series<Bool> { series.contains(substring, caseSensitive: caseSensitive) }
    public func replace(_ target: String, with replacement: String) -> Series<String> { series.replace(target, with: replacement) }
    public func strip() -> Series<String> { series.strip() }
    public func startsWith(_ prefix: String) -> Series<Bool> { series.startsWith(prefix) }
    public func endsWith(_ suffix: String) -> Series<Bool> { series.endsWith(suffix) }
    public func len() -> Series<Int64> { series.strLen() }
    public func matches(_ pattern: String) -> Series<Bool> { series.matches(pattern) }

    // MARK: - New methods

    public func split(_ separator: String = " ", expand: Bool = false) -> [Series<String>] {
        let allParts = values.map { $0.components(separatedBy: separator) }
        let maxCount = allParts.map { $0.count }.max() ?? 0
        guard maxCount > 0 else { return [Series([], name: seriesName)] }
        var result: [Series<String>] = []
        for i in 0..<maxCount {
            let col = allParts.map { i < $0.count ? $0[i] : "" }
            result.append(Series(col, index: indexLabels, name: "\(seriesName ?? "str")_\(i)"))
        }
        return result
    }

    public func extract(_ pattern: String) -> Series<String> {
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        let result = values.map { s -> String in
            guard let r = regex else { return "" }
            let range = NSRange(s.startIndex..<s.endIndex, in: s)
            guard let match = r.firstMatch(in: s, options: [], range: range), match.numberOfRanges > 1 else { return "" }
            let rng = match.range(at: 1)
            if rng.location != NSNotFound, let sr = Range(rng, in: s) {
                return String(s[sr])
            }
            return ""
        }
        return makeStr(result)
    }

    public func extractAll(_ pattern: String) -> [Series<String>] {
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        var allMatches: [[String]] = Array(repeating: [], count: values.count)
        var maxGroups = 0
        for (i, s) in values.enumerated() {
            guard let r = regex else { continue }
            let range = NSRange(s.startIndex..<s.endIndex, in: s)
            let matches = r.matches(in: s, options: [], range: range)
            for match in matches {
                for g in 1..<match.numberOfRanges {
                    let rng = match.range(at: g)
                    if rng.location != NSNotFound, let sr = Range(rng, in: s) {
                        allMatches[i].append(String(s[sr]))
                    }
                }
            }
            maxGroups = Swift.max(maxGroups, allMatches[i].count)
        }
        guard maxGroups > 0 else { return [Series([], name: seriesName)] }
        var result: [Series<String>] = []
        for g in 0..<maxGroups {
            let col = allMatches.map { g < $0.count ? $0[g] : "" }
            result.append(Series(col, index: indexLabels, name: "\(seriesName ?? "str")_\(g)"))
        }
        return result
    }

    public func findall(_ pattern: String) -> Series<String> {
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        let result = values.map { s -> String in
            guard let r = regex else { return "[]" }
            let range = NSRange(s.startIndex..<s.endIndex, in: s)
            let matches = r.matches(in: s, options: [], range: range)
            let found = matches.compactMap { match -> String? in
                if let rng = Range(match.range(at: 0), in: s) { return String(s[rng]) }
                return nil
            }
            return "[\(found.joined(separator: ", "))]"
        }
        return makeStr(result)
    }

    public func fullmatch(_ pattern: String) -> Series<Bool> {
        let regex = try? NSRegularExpression(pattern: "^\(pattern)$", options: [])
        return makeBool(values.map { s in
            guard let r = regex else { return false }
            let range = NSRange(s.startIndex..<s.endIndex, in: s)
            return r.firstMatch(in: s, options: [], range: range) != nil
        })
    }

    public func get(_ index: Int) -> Series<String> {
        let result = values.map { s -> String in
            if index >= 0, index < s.count {
                let idx = s.index(s.startIndex, offsetBy: index)
                return String(s[idx])
            }
            return ""
        }
        return makeStr(result)
    }

    public func join(_ separator: String) -> String {
        values.joined(separator: separator)
    }

    public func pad(_ width: Int, side: String = "left", pad: String = " ") -> Series<String> {
        let pads = String(repeating: pad, count: Swift.max(0, width))
        let result = values.map { s -> String in
            if s.count >= width { return String(s.prefix(width)) }
            let needed = width - s.count
            let p = pads.prefix(needed)
            switch side {
            case "right", "both":
                let half = needed / 2
                let rightHalf = needed - half
                if side == "both" {
                    return String(pads.prefix(half)) + s + String(pads.prefix(rightHalf))
                }
                return s + String(p)
            default:
                return String(p) + s
            }
        }
        return makeStr(result)
    }

    public func `repeat`(_ repeats: Int) -> Series<String> {
        let result = values.map { String(repeating: $0, count: repeats) }
        return makeStr(result)
    }

    public func slice(start: Int = 0, stop: Int? = nil, step: Int = 1) -> Series<String> {
        let result = values.map { s -> String in
            let len = s.count
            let actualStop = stop ?? len
            var out = ""
            var i = Swift.max(0, start < 0 ? len + start : start)
            let end = Swift.min(len, actualStop < 0 ? len + actualStop : actualStop)
            while i < end {
                let idx = s.index(s.startIndex, offsetBy: i)
                out.append(s[idx])
                i += step
            }
            return out
        }
        return makeStr(result)
    }

    public func wrap(_ width: Int) -> Series<String> {
        let result = values.map { s -> String in
            var out = ""
            var remaining = s
            while remaining.count > width {
                out += String(remaining.prefix(width)) + "\n"
                remaining = String(remaining.dropFirst(width))
            }
            out += remaining
            return out
        }
        return makeStr(result)
    }

    public func zfill(_ width: Int) -> Series<String> {
        let result = values.map { s -> String in
            if s.count >= width { return s }
            return String(repeating: "0", count: width - s.count) + s
        }
        return makeStr(result)
    }

    public func isAlpha() -> Series<Bool> {
        makeBool(values.map { !$0.isEmpty && $0.allSatisfy { $0.isLetter } })
    }

    public func isNumeric() -> Series<Bool> {
        makeBool(values.map { !$0.isEmpty && $0.allSatisfy { $0.isNumber } })
    }

    public func isAlnum() -> Series<Bool> {
        makeBool(values.map { !$0.isEmpty && $0.allSatisfy { $0.isLetter || $0.isNumber } })
    }

    public func isDigit() -> Series<Bool> {
        makeBool(values.map { !$0.isEmpty && $0.allSatisfy { $0.isNumber } })
    }

    public func isSpace() -> Series<Bool> {
        makeBool(values.map { !$0.isEmpty && $0.allSatisfy { $0.isWhitespace } })
    }

    public func isLower() -> Series<Bool> {
        makeBool(values.map { !$0.isEmpty && $0 == $0.lowercased() && $0.contains { $0.isLetter } })
    }

    public func isUpper() -> Series<Bool> {
        makeBool(values.map { !$0.isEmpty && $0 == $0.uppercased() && $0.contains { $0.isLetter } })
    }

    public func isTitle() -> Series<Bool> {
        makeBool(values.map { s in
            let words = s.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
            return !words.isEmpty && words.allSatisfy { w in
                guard let first = w.first else { return false }
                return first.isUppercase && w.dropFirst().allSatisfy { $0.isLowercase }
            }
        })
    }

    public var count: Int { values.count }
}

extension Series where T == String {
    public var str: StringAccessor { StringAccessor(self) }
}
