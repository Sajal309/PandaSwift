import Foundation

public struct AnySeries {
    private let _storage: ColumnProtocol
    public let index: AnyIndex?

    public init(_ column: ColumnProtocol, index: AnyIndex? = nil) {
        self._storage = column
        self.index = index
    }

    internal var _column: ColumnProtocol { _storage }

    public static func int64(_ values: [Int64], name: String? = nil, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(NumericColumn<Int64>(values: values, name: name, dtype: .int64(nullable: validity != nil), validity: validity))
    }

    public static func int32(_ values: [Int32], name: String? = nil, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(NumericColumn<Int32>(values: values, name: name, dtype: .int32(nullable: validity != nil), validity: validity))
    }

    public static func float(_ values: [Double], name: String? = nil, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(NumericColumn<Double>(values: values, name: name, dtype: .float64(nullable: validity != nil), validity: validity))
    }

    public static func float32(_ values: [Float], name: String? = nil, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(NumericColumn<Float>(values: values, name: name, dtype: .float32(nullable: validity != nil), validity: validity))
    }

    public static func bool(_ values: [Bool], name: String? = nil, nullable: Bool = false, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(BooleanColumn(values: values, name: name, nullable: nullable, validity: validity))
    }

    public static func string(_ values: [String], name: String? = nil, nullable: Bool = false, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(StringColumn(values: values, name: name, nullable: nullable, validity: validity))
    }

    public static func datetime(_ values: [Date], name: String? = nil, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(DatetimeColumn(values: values, name: name, validity: validity))
    }

    public static func categorical(codes: [Int], categories: [String], ordered: Bool = false,
                                    name: String? = nil, validity: [Bool]? = nil) -> AnySeries {
        AnySeries(CategoricalColumn(codes: codes, categories: categories, ordered: ordered,
                                    name: name, validity: validity))
    }

    public static func fromScalars(_ values: [PandasScalar], name: String? = nil, dtype: DType? = nil) -> AnySeries {
        let targetDtype = dtype ?? inferDType(from: values)
        let validity = values.map { !$0.isMissing }

        switch targetDtype {
        case .int64:
            let ints: [Int64] = values.enumerated().map { i, s in
                if !validity[i], let v = s.intValue { return Int64(v) }
                return s.intValue.map(Int64.init) ?? 0
            }
            return AnySeries(NumericColumn<Int64>(values: ints, name: name, dtype: .int64(nullable: true), validity: validity))

        case .int32:
            let ints: [Int32] = values.enumerated().map { i, s in
                if !validity[i], let v = s.intValue { return Int32(v) }
                return s.intValue.map(Int32.init) ?? 0
            }
            return AnySeries(NumericColumn<Int32>(values: ints, name: name, dtype: .int32(nullable: true), validity: validity))

        case .float64:
            let doubles: [Double] = values.enumerated().map { i, s in
                s.doubleValue ?? (validity[i] ? 0 : .nan)
            }
            return AnySeries(NumericColumn<Double>(values: doubles, name: name, dtype: .float64(nullable: true), validity: validity))

        case .float32:
            let floats: [Float] = values.enumerated().map { i, s in
                Float(s.doubleValue ?? 0)
            }
            return AnySeries(NumericColumn<Float>(values: floats, name: name, dtype: .float32(nullable: true), validity: validity))

        case .bool:
            let bools: [Bool] = values.enumerated().map { i, s in
                s.boolValue ?? false
            }
            return AnySeries(BooleanColumn(values: bools, name: name, nullable: true, validity: validity))

        case .string:
            let strings: [String] = values.enumerated().map { i, s in
                s.stringValue ?? ""
            }
            return AnySeries(StringColumn(values: strings, name: name, nullable: true, validity: validity))

        case .datetime:
            let dates: [Date] = values.enumerated().compactMap { _, s in
                s.dateValue ?? Date(timeIntervalSince1970: 0)
            }
            return AnySeries(DatetimeColumn(values: dates, name: name, validity: validity))

        case .categorical:
            let cats = values.compactMap { $0.stringValue }
            let uniqueCats = Array(Set(cats)).sorted()
            let codes: [Int] = values.map { s in
                guard let str = s.stringValue else { return -1 }
                return uniqueCats.firstIndex(of: str) ?? -1
            }
            return AnySeries(CategoricalColumn(codes: codes, categories: uniqueCats,
                                               ordered: false, name: name, validity: validity))

        case .object:
            return AnySeries(StringColumn(
                values: values.map { $0.stringValue ?? $0.description },
                name: name, nullable: true, validity: validity
            ))
        }
    }

    private static func inferDType(from values: [PandasScalar]) -> DType {
        let valid = values.filter { !$0.isMissing }
        guard !valid.isEmpty else { return .string(nullable: true) }

        if valid.allSatisfy({ if case .int64 = $0 { return true }; return false }) ||
           valid.allSatisfy({ if case .int32 = $0 { return true }; return false }) {
            return .int64(nullable: true)
        }
        if valid.allSatisfy({ if case .bool = $0 { return true }; return false }) {
            return .bool(nullable: true)
        }
        if valid.allSatisfy({ $0.doubleValue != nil }) {
            return .float64(nullable: true)
        }
        if valid.allSatisfy({ if case .datetime = $0 { return true }; return false }) {
            return .datetime(unit: .nanosecond, timezone: nil)
        }
        return .string(nullable: true)
    }

    public var name: String? { _storage.name }
    public var count: Int { _storage.count }
    public var dtype: DType { _storage.dtype }

    public func scalar(at position: Int) -> PandasScalar { _storage.scalar(at: position) }
    public func isna() -> [Bool] { _storage.isna() }
    public func take(_ positions: [Int]) -> AnySeries { _storage.take(positions) }
    public func filter(mask: [Bool]) -> AnySeries { _storage.filter(mask: mask) }
    public func fillna(_ value: PandasScalar) -> AnySeries { _storage.fillna(value) }
    public func dropna() -> AnySeries { _storage.dropna() }
    public func reorder(_ indices: [Int]) -> AnySeries { _storage.reorder(indices) }
    public func astype(_ dtype: DType) throws -> AnySeries { try _storage.astype(dtype) }
    public func toValues() -> [PandasScalar] { _storage.toValues() }

    public func value(at position: Int) -> Any {
        let s = scalar(at: position)
        switch s {
        case .int64(let v): return v
        case .int32(let v): return v
        case .float64(let v): return v
        case .float32(let v): return v
        case .bool(let v): return v
        case .string(let v): return v
        case .datetime(let v): return v
        case .categorical(let code, let cats, _):
            return code < cats.count ? cats[code] : "NA"
        case .missing: return Double.nan
        }
    }

    public subscript(positions: Range<Int>) -> AnySeries {
        let lower = Swift.max(0, positions.lowerBound)
        let upper = Swift.min(count, positions.upperBound)
        guard lower < upper else { return AnySeries.fromScalars([], name: name) }
        return take(Array(lower..<upper))
    }

    public func head(_ n: Int = 5) -> AnySeries {
        self[0..<Swift.min(n, count)]
    }

    public func tail(_ n: Int = 5) -> AnySeries {
        let start = Swift.max(0, count - n)
        return self[start..<count]
    }

    public func sortValues(ascending: Bool = true) -> AnySeries {
        let indices: [Int]
        switch dtype {
        case .int64:
            if let col = _storage as? NumericColumn<Int64> {
                indices = col.storage.sortedIndices(ascending: ascending)
            } else { indices = Array(0..<count) }
        case .int32:
            if let col = _storage as? NumericColumn<Int32> {
                indices = col.storage.sortedIndices(ascending: ascending)
            } else { indices = Array(0..<count) }
        case .float64:
            if let col = _storage as? NumericColumn<Double> {
                indices = col.storage.sortedIndices(ascending: ascending)
            } else { indices = Array(0..<count) }
        case .float32:
            if let col = _storage as? NumericColumn<Float> {
                indices = col.storage.sortedIndices(ascending: ascending)
            } else { indices = Array(0..<count) }
        case .string:
            if let col = _storage as? StringColumn {
                indices = col.storage.sortedIndices(ascending: ascending)
            } else { indices = Array(0..<count) }
        case .bool:
            indices = Array(0..<count).sorted {
                let a = Bool(scalar(at: $0).boolValue ?? false)
                let b = Bool(scalar(at: $1).boolValue ?? false)
                return ascending ? (!a && b) : (a && !b)
            }
        default:
            indices = Array(0..<count)
        }
        return take(indices)
    }

    public func sum(skipna: Bool = true) -> Double? {
        let values = toValues()
        if skipna {
            let valid = values.compactMap { $0.doubleValue }
            return valid.isEmpty ? (skipna ? 0.0 : nil) : valid.reduce(0, +)
        }
        if values.contains(where: { $0.isMissing }) { return nil }
        return values.compactMap { $0.doubleValue }.reduce(0, +)
    }

    public func mean(skipna: Bool = true) -> Double? {
        let values = toValues()
        if skipna {
            let valid = values.compactMap { $0.doubleValue }
            return valid.isEmpty ? .nan : valid.reduce(0, +) / Double(valid.count)
        }
        if values.contains(where: { $0.isMissing }) { return nil }
        let valid = values.compactMap { $0.doubleValue }
        return valid.isEmpty ? nil : valid.reduce(0, +) / Double(valid.count)
    }
}

extension AnySeries {
    public init<T: PandasType>(_ series: Series<T>) {
        self = series.toAnySeries()
    }

    public func cast<T: PandasType>() -> Series<T>? {
        var values: [T] = []
        for i in 0..<count {
            let s = scalar(at: i)
            if s.isMissing { return nil }
            guard let val = convertScalar(s, to: T.self) else { return nil }
            values.append(val)
        }
        return Series(values, name: name)
    }

    public func castOrFill<T: PandasType>(_ fill: T) -> Series<T>? {
        var values: [T] = []
        for i in 0..<count {
            let s = scalar(at: i)
            if s.isMissing {
                values.append(fill)
            } else if let val = convertScalar(s, to: T.self) {
                values.append(val)
            } else {
                return nil
            }
        }
        return Series(values, name: name)
    }

    private func convertScalar<T>(_ s: PandasScalar, to type: T.Type) -> T? {
        switch s {
        case .int64(let v): return v as? T ?? Int(v) as? T ?? Int64(v) as? T
        case .int32(let v): return v as? T ?? Int(v) as? T
        case .float64(let v): return v as? T ?? Double(v) as? T
        case .float32(let v): return v as? T ?? Float(v) as? T ?? Double(v) as? T
        case .bool(let v): return v as? T
        case .string(let v): return v as? T
        case .datetime(let v): return v as? T
        case .categorical(_, let cats, _): return cats.joined() as? T
        case .missing: return nil
        }
    }
}

extension AnySeries: CustomStringConvertible {
    public var description: String {
        let header = name.map { "\($0) " } ?? ""
        var lines = ["\(header)(\(count),) dtype: \(dtype)"]
        let show = Swift.min(count, 60)
        for i in 0..<show {
            let s = scalar(at: i)
            if s.isMissing {
                lines.append("\(i)    NaN")
            } else {
                lines.append("\(i)    \(s.description)")
            }
        }
        if count > show {
            lines.append("... \(count - show) more rows")
        }
        return lines.joined(separator: "\n")
    }
}
