public struct RangeIndex: IndexProtocol, Equatable {
    public let name: String?
    public let range: Range<Int>

    public var count: Int { range.count }
    public var isRangeIndex: Bool { true }
    public var start: Int { range.lowerBound }
    public var end: Int { range.upperBound }

    public init(_ range: Range<Int>, name: String? = nil) {
        self.range = range
        self.name = name
    }

    public init(count: Int, name: String? = nil) {
        self.range = 0..<count
        self.name = name
    }

    public func label(at position: Int) -> String {
        String(range.lowerBound + position)
    }

    public func positions(for label: String) -> [Int] {
        guard let intLabel = Int(label),
              intLabel >= range.lowerBound,
              intLabel < range.upperBound else { return [] }
        return [intLabel - range.lowerBound]
    }

    public func slice(_ range: Range<Int>) -> AnyIndex {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(count, range.upperBound)
        guard lower < upper else {
            return AnyIndex(RangeIndex(count: 0, name: name))
        }
        let newStart = self.range.lowerBound + lower
        let newEnd = newStart + (upper - lower)
        return AnyIndex(RangeIndex(newStart..<newEnd, name: name))
    }

    public func reorder(_ indices: [Int]) -> AnyIndex {
        AnyIndex(LabelIndex(indices.map { label(at: $0) }, name: name))
    }

    public func appendLabel(_ label: String) -> AnyIndex {
        AnyIndex(LabelIndex((range.map(String.init)) + [label], name: name))
    }
}

extension RangeIndex: CustomStringConvertible {
    public var description: String {
        "RangeIndex(start=\(start), stop=\(end), step=1)"
    }
}
