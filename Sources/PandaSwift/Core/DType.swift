import Foundation

public enum DType: Equatable, Hashable, CustomStringConvertible {
    case int64(nullable: Bool)
    case int32(nullable: Bool)
    case float64(nullable: Bool)
    case float32(nullable: Bool)
    case bool(nullable: Bool)
    case string(nullable: Bool)
    case categorical(ordered: Bool)
    case datetime(unit: DateTimeUnit, timezone: String?)
    case object

    public var description: String {
        switch self {
        case .int64(let nullable): return nullable ? "Int64?" : "int64"
        case .int32(let nullable): return nullable ? "Int32?" : "int32"
        case .float64(let nullable): return nullable ? "Float64?" : "float64"
        case .float32(let nullable): return nullable ? "Float32?" : "float32"
        case .bool(let nullable): return nullable ? "boolean" : "bool"
        case .string(let nullable): return nullable ? "String?" : "string"
        case .categorical(let ordered): return ordered ? "category(ordered)" : "category"
        case .datetime(let unit, let tz):
            let tzStr = tz.map { ", tz=\($0)" } ?? ""
            return "datetime64[\(unit.rawValue)\(tzStr)]"
        case .object: return "object"
        }
    }

    public var isNullable: Bool {
        switch self {
        case .int64(let n): return n
        case .int32(let n): return n
        case .float64(let n): return n
        case .float32(let n): return n
        case .bool(let n): return n
        case .string(let n): return n
        case .categorical: return true
        case .datetime: return true
        case .object: return true
        }
    }

    public var isNumeric: Bool {
        switch self {
        case .int64, .int32, .float64, .float32: return true
        default: return false
        }
    }

    public var defaultMissingValue: PandasScalar { .missing }
}
