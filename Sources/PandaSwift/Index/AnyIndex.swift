public struct AnyIndex: IndexProtocol, Equatable {
    let _storage: AnyIndexStorage

    class AnyIndexStorage {
        let name: String?
        let count: Int
        let isRangeIndex: Bool

        init(name: String?, count: Int, isRangeIndex: Bool = false) {
            self.name = name
            self.count = count
            self.isRangeIndex = isRangeIndex
        }

        func label(at position: Int) -> String { fatalError() }
        func positions(for label: String) -> [Int] { fatalError() }
        func slice(_ range: Range<Int>) -> AnyIndex { fatalError() }
        func reorder(_ indices: [Int]) -> AnyIndex { fatalError() }
        func appendLabel(_ label: String) -> AnyIndex { fatalError() }
    }

    private final class LabelIndexStorage: AnyIndexStorage {
        let index: LabelIndex

        init(_ index: LabelIndex) {
            self.index = index
            super.init(name: index.name, count: index.count, isRangeIndex: false)
        }

        override func label(at position: Int) -> String { index.label(at: position) }
        override func positions(for label: String) -> [Int] { index.positions(for: label) }
        override func slice(_ range: Range<Int>) -> AnyIndex { index.slice(range) }
        override func reorder(_ indices: [Int]) -> AnyIndex { index.reorder(indices) }
        override func appendLabel(_ label: String) -> AnyIndex { index.appendLabel(label) }
    }

    private final class RangeIndexStorage: AnyIndexStorage {
        let index: RangeIndex

        init(_ index: RangeIndex) {
            self.index = index
            super.init(name: index.name, count: index.count, isRangeIndex: true)
        }

        override func label(at position: Int) -> String { index.label(at: position) }
        override func positions(for label: String) -> [Int] { index.positions(for: label) }
        override func slice(_ range: Range<Int>) -> AnyIndex { index.slice(range) }
        override func reorder(_ indices: [Int]) -> AnyIndex { index.reorder(indices) }
        override func appendLabel(_ label: String) -> AnyIndex { index.appendLabel(label) }
    }

    private final class IntLabelIndexStorage: AnyIndexStorage {
        let index: IntLabelIndex

        init(_ index: IntLabelIndex) {
            self.index = index
            super.init(name: index.name, count: index.count, isRangeIndex: false)
        }

        override func label(at position: Int) -> String { index.label(at: position) }
        override func positions(for label: String) -> [Int] { index.positions(for: label) }
        override func slice(_ range: Range<Int>) -> AnyIndex { index.slice(range) }
        override func reorder(_ indices: [Int]) -> AnyIndex { index.reorder(indices) }
        override func appendLabel(_ label: String) -> AnyIndex { index.appendLabel(label) }
    }

    public init(_ index: LabelIndex) {
        _storage = LabelIndexStorage(index)
    }

    public init(_ index: RangeIndex) {
        _storage = RangeIndexStorage(index)
    }

    public init(_ index: IntLabelIndex) {
        _storage = IntLabelIndexStorage(index)
    }

    public init(_ labels: [String]) {
        self.init(LabelIndex(labels))
    }

    public init(_ intLabels: [Int]) {
        self.init(IntLabelIndex(intLabels))
    }

    public init(count: Int) {
        self.init(RangeIndex(count: count))
    }

    public init(range: Range<Int>) {
        self.init(RangeIndex(range))
    }

    public var name: String? { _storage.name }
    public var count: Int { _storage.count }
    public var isRangeIndex: Bool { _storage.isRangeIndex }

    public func label(at position: Int) -> String { _storage.label(at: position) }
    public func positions(for label: String) -> [Int] { _storage.positions(for: label) }
    public func firstPosition(for label: String) -> Int? { positions(for: label).first }
    public func position(for label: String) -> Int? { firstPosition(for: label) }
    public func allPositions(for label: String) -> [Int] { positions(for: label) }
    public func slice(_ range: Range<Int>) -> AnyIndex { _storage.slice(range) }
    public func reorder(_ indices: [Int]) -> AnyIndex { _storage.reorder(indices) }
    public func appendLabel(_ label: String) -> AnyIndex { _storage.appendLabel(label) }

    public var labels: [String] {
        (0..<count).map { label(at: $0) }
    }

    public var intLabels: [Int]? {
        guard let storage = _storage as? IntLabelIndexStorage else { return nil }
        return storage.index.intLabels
    }

    public func positions(forInt label: Int) -> [Int] {
        if let storage = _storage as? IntLabelIndexStorage {
            return storage.index.positions(forInt: label)
        }
        return []
    }

    public func firstPosition(forInt label: Int) -> Int? {
        positions(forInt: label).first
    }

    public static func == (lhs: AnyIndex, rhs: AnyIndex) -> Bool {
        guard lhs.count == rhs.count else { return false }
        for i in 0..<lhs.count {
            if lhs.label(at: i) != rhs.label(at: i) { return false }
        }
        return true
    }

    public static func allEqual(count: Int) -> AnyIndex {
        AnyIndex(RangeIndex(count: count))
    }

    public static func fromStrings(_ labels: [String]) -> AnyIndex {
        AnyIndex(LabelIndex(labels))
    }
}

extension AnyIndex: ExpressibleByArrayLiteral {
    public init(arrayLiteral elements: String...) {
        self.init(LabelIndex(elements))
    }
}

extension AnyIndex: CustomStringConvertible {
    public var description: String {
        _storage.isRangeIndex
            ? "RangeIndex(start=0, stop=\(count), step=1)"
            : "Index(\(labels))"
    }
}
