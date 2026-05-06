import Foundation

public enum PandaSwiftError: Error, LocalizedError, CustomStringConvertible {
    case indexNotFound(String)
    case columnNotFound(String)
    case labelNotFound(String)
    case invalidOperation(String)
    case castError(String)
    case typeError(String)
    case shapeMismatch(String)
    case ioError(String)
    case dtypeMismatch(String)
    case missingValue(at: Int)

    public var errorDescription: String? { description }
    public var description: String {
        switch self {
        case .indexNotFound(let msg): return "Index error: \(msg)"
        case .columnNotFound(let msg): return "Column not found: \(msg)"
        case .labelNotFound(let msg): return "Label not found: \(msg)"
        case .invalidOperation(let msg): return "Invalid operation: \(msg)"
        case .castError(let msg): return "Cast error: \(msg)"
        case .typeError(let msg): return "Type error: \(msg)"
        case .shapeMismatch(let msg): return "Shape mismatch: \(msg)"
        case .ioError(let msg): return "I/O error: \(msg)"
        case .dtypeMismatch(let msg): return "Dtype mismatch: \(msg)"
        case .missingValue(let pos): return "Missing value at position \(pos)"
        }
    }
}

public enum DateTimeUnit: String, Equatable, Hashable {
    case nanosecond = "ns"
    case microsecond = "us"
    case millisecond = "ms"
    case second = "s"
    case day = "D"
}

public enum Axis: Equatable, Hashable {
    case index
    case columns
}

public enum JoinType: String {
    case inner, left, right, outer
}
