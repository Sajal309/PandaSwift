import Foundation

extension Series where T == String {

    public func lowercased() -> Series<String> {
        Series(values.map { $0.lowercased() }, index: index.labels, name: name)
    }

    public func uppercased() -> Series<String> {
        Series(values.map { $0.uppercased() }, index: index.labels, name: name)
    }

    public func contains(_ substring: String, caseSensitive: Bool = true) -> Series<Bool> {
        if caseSensitive {
            return Series<Bool>(values.map { $0.contains(substring) }, index: index.labels, name: name)
        } else {
            let lower = substring.lowercased()
            return Series<Bool>(values.map { $0.lowercased().contains(lower) }, index: index.labels, name: name)
        }
    }

    public func replace(_ target: String, with replacement: String) -> Series<String> {
        Series(values.map { $0.replacingOccurrences(of: target, with: replacement) },
               index: index.labels, name: name)
    }

    public func strip() -> Series<String> {
        Series(values.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) },
               index: index.labels, name: name)
    }

    public func stripLeft() -> Series<String> {
        var result: [String] = []
        for s in values {
            if let idx = s.firstIndex(where: { !$0.isWhitespace && !$0.isNewline }) {
                result.append(String(s[idx...]))
            } else {
                result.append("")
            }
        }
        return Series(result, index: index.labels, name: name)
    }

    public func stripRight() -> Series<String> {
        var result: [String] = []
        for s in values {
            if let idx = s.lastIndex(where: { !$0.isWhitespace && !$0.isNewline }) {
                result.append(String(s[...idx]))
            } else {
                result.append("")
            }
        }
        return Series(result, index: index.labels, name: name)
    }

    public func startsWith(_ prefix: String) -> Series<Bool> {
        Series<Bool>(values.map { $0.hasPrefix(prefix) }, index: index.labels, name: name)
    }

    public func endsWith(_ suffix: String) -> Series<Bool> {
        Series<Bool>(values.map { $0.hasSuffix(suffix) }, index: index.labels, name: name)
    }

    public func strLen() -> Series<Int64> {
        Series<Int64>(values.map { Int64($0.count) }, index: index.labels, name: name)
    }

    public func matches(_ pattern: String) -> Series<Bool> {
        let regex = try? NSRegularExpression(pattern: pattern, options: [])
        return Series<Bool>(values.map { s in
            guard let r = regex else { return false }
            let range = NSRange(s.startIndex..<s.endIndex, in: s)
            return r.firstMatch(in: s, options: [], range: range) != nil
        }, index: index.labels, name: name)
    }
}
