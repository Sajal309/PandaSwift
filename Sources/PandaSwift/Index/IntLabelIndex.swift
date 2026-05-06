public struct IntLabelIndex: IndexProtocol, Equatable {
    public let name: String?
    public let intLabels: [Int]

    public var count: Int { intLabels.count }

    public init(_ intLabels: [Int], name: String? = nil) {
        self.intLabels = intLabels
        self.name = name
    }

    public func label(at position: Int) -> String {
        guard position >= 0, position < count else { return "" }
        return String(intLabels[position])
    }

    public func intLabel(at position: Int) -> Int {
        guard position >= 0, position < count else { return 0 }
        return intLabels[position]
    }

    public func positions(for label: String) -> [Int] {
        return []
    }

    public func positions(forInt label: Int) -> [Int] {
        var result: [Int] = []
        for (i, lbl) in intLabels.enumerated() where lbl == label {
            result.append(i)
        }
        return result
    }

    public func slice(_ range: Range<Int>) -> AnyIndex {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(count, range.upperBound)
        guard lower < upper else { return AnyIndex(IntLabelIndex([], name: name)) }
        return AnyIndex(IntLabelIndex(Array(intLabels[lower..<upper]), name: name))
    }

    public func reorder(_ indices: [Int]) -> AnyIndex {
        AnyIndex(IntLabelIndex(indices.map { intLabel(at: $0) }, name: name))
    }

    public func appendLabel(_ label: String) -> AnyIndex {
        if let i = Int(label) {
            return AnyIndex(IntLabelIndex(intLabels + [i], name: name))
        }
        return AnyIndex(LabelIndex(intLabels.map(String.init) + [label], name: name))
    }
}

extension IntLabelIndex: CustomStringConvertible {
    public var description: String { intLabels.description }
}
