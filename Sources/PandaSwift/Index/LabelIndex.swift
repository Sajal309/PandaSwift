public struct LabelIndex: IndexProtocol, Equatable, ExpressibleByArrayLiteral {
    public let name: String?
    public let labels: [String]

    public var count: Int { labels.count }

    public init(_ labels: [String], name: String? = nil) {
        self.labels = labels
        self.name = name
    }

    public init(range: Range<Int>) {
        self.labels = range.map(String.init)
        self.name = nil
    }

    public init(count: Int) {
        self.init(range: 0..<count)
    }

    public init(arrayLiteral elements: String...) {
        self.labels = elements
        self.name = nil
    }

    public func label(at position: Int) -> String {
        guard position >= 0, position < count else { return "" }
        return labels[position]
    }

    public func positions(for label: String) -> [Int] {
        var result: [Int] = []
        for (i, lbl) in labels.enumerated() where lbl == label {
            result.append(i)
        }
        return result
    }

    public func firstPosition(for label: String) -> Int? {
        labels.firstIndex(of: label)
    }

    public func slice(_ range: Range<Int>) -> AnyIndex {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(count, range.upperBound)
        guard lower < upper else { return AnyIndex(LabelIndex([], name: name)) }
        return AnyIndex(LabelIndex(Array(labels[lower..<upper]), name: name))
    }

    public func reorder(_ indices: [Int]) -> AnyIndex {
        AnyIndex(LabelIndex(indices.map { label(at: $0) }, name: name))
    }

    public func appendLabel(_ label: String) -> AnyIndex {
        AnyIndex(LabelIndex(labels + [label], name: name))
    }
}

extension LabelIndex: CustomStringConvertible {
    public var description: String {
        labels.description
    }
}

extension AnyIndex {
    public func toIndex() -> Index {
        self
    }
}
