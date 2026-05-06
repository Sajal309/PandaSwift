public protocol IndexProtocol {
    var name: String? { get }
    var count: Int { get }
    var isRangeIndex: Bool { get }
    func label(at position: Int) -> String
    func positions(for label: String) -> [Int]
    func slice(_ range: Range<Int>) -> AnyIndex
    func reorder(_ indices: [Int]) -> AnyIndex
    func appendLabel(_ label: String) -> AnyIndex
}

extension IndexProtocol {
    public var isRangeIndex: Bool { false }
}
