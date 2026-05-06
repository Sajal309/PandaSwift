import Foundation

public enum PandasScalar: Equatable, Hashable, CustomStringConvertible {
    case int64(Int64)
    case int32(Int32)
    case float64(Double)
    case float32(Float)
    case bool(Bool)
    case string(String)
    case datetime(Date)
    case categorical(code: Int, categories: [String], ordered: Bool)
    case missing

    public static func int(_ value: Int) -> PandasScalar { .int64(Int64(value)) }

    public var isMissing: Bool {
        if case .missing = self { return true }
        return false
    }

    public var isNaN: Bool {
        switch self {
        case .float64(let d): return d.isNaN
        case .float32(let f): return f.isNaN
        default: return false
        }
    }

    public var intValue: Int? {
        switch self {
        case .int64(let v): return Int(v)
        case .int32(let v): return Int(v)
        case .float64(let v): return Int(v)
        case .float32(let v): return Int(v)
        case .bool(let v): return v ? 1 : 0
        default: return nil
        }
    }

    public var doubleValue: Double? {
        switch self {
        case .int64(let v): return Double(v)
        case .int32(let v): return Double(v)
        case .float64(let v): return v
        case .float32(let v): return Double(v)
        case .bool(let v): return v ? 1.0 : 0.0
        default: return nil
        }
    }

    public var boolValue: Bool? {
        switch self {
        case .bool(let v): return v
        case .int64(let v): return v != 0
        case .int32(let v): return v != 0
        case .float64(let v): return v != 0.0
        case .float32(let v): return v != 0.0
        case .string(let v): return !v.isEmpty
        case .missing: return nil
        default: return nil
        }
    }

    public var stringValue: String? {
        switch self {
        case .string(let v): return v
        case .int64(let v): return String(v)
        case .int32(let v): return String(v)
        case .float64(let v): return String(v)
        case .float32(let v): return String(v)
        case .bool(let v): return String(v)
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .missing: return nil
        default: return nil
        }
    }

    public var dateValue: Date? {
        switch self {
        case .datetime(let v): return v
        default: return nil
        }
    }

    public var categoricalCode: Int? {
        if case .categorical(let code, _, _) = self { return code }
        return nil
    }

    public var categoricalCategories: [String]? {
        if case .categorical(_, let cats, _) = self { return cats }
        return nil
    }

    public var categoricalOrdered: Bool? {
        if case .categorical(_, _, let ordered) = self { return ordered }
        return nil
    }

    public var description: String {
        switch self {
        case .int64(let v): return String(v)
        case .int32(let v): return String(v)
        case .float64(let v):
            if v.isNaN { return "NaN" }
            return String(v)
        case .float32(let v):
            if v.isNaN { return "NaN" }
            return String(v)
        case .bool(let v): return String(v)
        case .string(let v): return v
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .categorical(let code, let cats, _):
            return code < cats.count ? cats[code] : "NA"
        case .missing: return "NA"
        }
    }

    public func compare(_ other: PandasScalar) -> ComparisonResult {
        if self.isMissing && other.isMissing { return .orderedSame }
        if self.isMissing { return .orderedAscending }
        if other.isMissing { return .orderedDescending }
        switch (self, other) {
        case (.int64(let a), .int64(let b)): return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
        case (.int32(let a), .int32(let b)): return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
        case (.float64(let a), .float64(let b)):
            if a.isNaN && b.isNaN { return .orderedSame }
            if a.isNaN { return .orderedAscending }
            if b.isNaN { return .orderedDescending }
            return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
        case (.float32(let a), .float32(let b)):
            if a.isNaN && b.isNaN { return .orderedSame }
            if a.isNaN { return .orderedAscending }
            if b.isNaN { return .orderedDescending }
            return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
        case (.bool(let a), .bool(let b)): return a == b ? .orderedSame : (a ? .orderedDescending : .orderedAscending)
        case (.string(let a), .string(let b)): return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
        case (.datetime(let a), .datetime(let b)): return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
        case (.int64(let a), .int32(let b)): return a < Int64(b) ? .orderedAscending : a > Int64(b) ? .orderedDescending : .orderedSame
        case (.int32(let a), .int64(let b)): return Int64(a) < b ? .orderedAscending : Int64(a) > b ? .orderedDescending : .orderedSame
        case (.int64(let a), .float64(let b)):
            if b.isNaN { return .orderedDescending }
            return Double(a) < b ? .orderedAscending : Double(a) > b ? .orderedDescending : .orderedSame
        case (.float64(let a), .int64(let b)):
            if a.isNaN { return .orderedAscending }
            return a < Double(b) ? .orderedAscending : a > Double(b) ? .orderedDescending : .orderedSame
        case (.int32(let a), .float64(let b)):
            if b.isNaN { return .orderedDescending }
            return Double(a) < b ? .orderedAscending : Double(a) > b ? .orderedDescending : .orderedSame
        case (.float64(let a), .int32(let b)):
            if a.isNaN { return .orderedAscending }
            return a < Double(b) ? .orderedAscending : a > Double(b) ? .orderedDescending : .orderedSame
        case (.int64(let a), .float32(let b)):
            if b.isNaN { return .orderedDescending }
            return Double(a) < Double(b) ? .orderedAscending : Double(a) > Double(b) ? .orderedDescending : .orderedSame
        case (.float32(let a), .int64(let b)):
            if a.isNaN { return .orderedAscending }
            return Double(a) < Double(b) ? .orderedAscending : Double(a) > Double(b) ? .orderedDescending : .orderedSame
        case (.int32(let a), .float32(let b)):
            if b.isNaN { return .orderedDescending }
            return Double(a) < Double(b) ? .orderedAscending : Double(a) > Double(b) ? .orderedDescending : .orderedSame
        case (.float32(let a), .int32(let b)):
            if a.isNaN { return .orderedAscending }
            return Double(a) < Double(b) ? .orderedAscending : Double(a) > Double(b) ? .orderedDescending : .orderedSame
        case (.bool(let a), .int64(let b)): return Int64(a ? 1 : 0) < b ? .orderedAscending : Int64(a ? 1 : 0) > b ? .orderedDescending : .orderedSame
        case (.int64(let a), .bool(let b)): return a < Int64(b ? 1 : 0) ? .orderedAscending : a > Int64(b ? 1 : 0) ? .orderedDescending : .orderedSame
        case (.bool(let a), .float64(let b)):
            let da = Double(a ? 1 : 0)
            if b.isNaN { return .orderedDescending }
            return da < b ? .orderedAscending : da > b ? .orderedDescending : .orderedSame
        case (.float64(let a), .bool(let b)):
            let db = Double(b ? 1 : 0)
            if a.isNaN { return .orderedAscending }
            return a < db ? .orderedAscending : a > db ? .orderedDescending : .orderedSame
        default:
            let ls = self.description; let rs = other.description
            return ls < rs ? .orderedAscending : ls > rs ? .orderedDescending : .orderedSame
        }
    }

    public func asType(_ dtype: DType) throws -> PandasScalar {
        switch dtype {
        case .int64:
            guard let v = intValue else { throw PandaSwiftError.dtypeMismatch("Cannot convert \(self) to int64") }
            return .int64(Int64(v))
        case .int32:
            guard let v = intValue else { throw PandaSwiftError.dtypeMismatch("Cannot convert \(self) to int32") }
            return .int32(Int32(v))
        case .float64:
            guard let v = doubleValue else { throw PandaSwiftError.dtypeMismatch("Cannot convert \(self) to float64") }
            return .float64(v)
        case .float32:
            guard let v = doubleValue else { throw PandaSwiftError.dtypeMismatch("Cannot convert \(self) to float32") }
            return .float32(Float(v))
        case .bool:
            guard let v = boolValue else { throw PandaSwiftError.dtypeMismatch("Cannot convert \(self) to bool") }
            return .bool(v)
        case .string:
            return .string(description)
        case .categorical:
            return .categorical(code: 0, categories: [description], ordered: false)
        case .datetime:
            if let v = dateValue { return .datetime(v) }
            throw PandaSwiftError.dtypeMismatch("Cannot convert \(self) to datetime")
        case .object:
            return self
        }
    }
}
