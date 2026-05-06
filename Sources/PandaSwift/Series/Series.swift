import Foundation

public struct Series<T: PandasType> {
    private var _storage: AnySeries
    private var _index: AnyIndex

    /// Returns a non-null `[T]` array of values, throwing if any element is missing.
    /// For lossy access to non-float nullable types, see ``values``.
    /// For correct missingness-preserving access, use ``optionalValues`` or ``scalars``.
    public var requiredValues: [T] {
        get throws {
            var result: [T] = []
            let anyS = _storage
            for i in 0..<anyS.count {
                let s = anyS.scalar(at: i)
                if s.isMissing {
                    throw PandaSwiftError.missingValue(at: i)
                }
                guard let v = convertScalar(s, to: T.self) else {
                    throw PandaSwiftError.missingValue(at: i)
                }
                result.append(v)
            }
            return result
        }
    }

    /// Returns a lossy `[T]` array of values.
    ///
    /// Missing values are replaced with type-specific sentinels:
    /// `Int` → `0`, `String` → `""`, `Bool` → `false`.
    /// For correct missingness handling, use ``optionalValues`` or ``scalars`` instead.
    public var values: [T] {
        var result: [T] = []
        let anyS = _storage
        for i in 0..<anyS.count {
            let s = anyS.scalar(at: i)
            if s.isMissing {
                if T.self == Double.self { result.append(Double.nan as! T) }
                else if T.self == Float.self { result.append(Float.nan as! T) }
                else if T.self == Int.self { result.append(0 as! T) }
                else if T.self == Int64.self { result.append(0 as! T) }
                else if T.self == Int32.self { result.append(0 as! T) }
                else if T.self == String.self { result.append("" as! T) }
                else if T.self == Bool.self { result.append(false as! T) }
                else { continue }
            } else if let v = convertScalar(s, to: T.self) {
                result.append(v)
            }
        }
        return result
    }

    public var index: AnyIndex { _index }
    public var name: String? { _storage.name }

    public var scalars: [PandasScalar] {
        (0..<count).map { _storage.scalar(at: $0) }
    }

    public var optionalValues: [T?] {
        scalars.map { s in
            if s.isMissing { return nil }
            return convertScalar(s, to: T.self)
        }
    }

    public init(_ values: [T], name: String? = nil) {
        let anyS = makeAnySeries(from: values, name: name)
        self._storage = anyS
        self._index = AnyIndex(count: values.count)
    }

    public init(_ values: [T], index labels: [String], name: String? = nil) {
        precondition(values.count == labels.count, "Values and index must have the same length")
        self._storage = makeAnySeries(from: values, name: name)
        self._index = AnyIndex(labels)
    }

    public init(_ values: [T], index intLabels: [Int], name: String? = nil) {
        precondition(values.count == intLabels.count, "Values and index must have the same length")
        self._storage = makeAnySeries(from: values, name: name)
        self._index = AnyIndex(intLabels)
    }

    public init(storage: AnySeries, index: AnyIndex) {
        self._storage = storage
        self._index = index
    }

    public var count: Int { _storage.count }
    public var dtype: DType { T.dtype }

    public subscript(position: Int) -> T {
        get {
            let s = _storage.scalar(at: position)
            if s.isMissing {
                if T.self == Double.self { return Double.nan as! T }
                if T.self == Float.self { return Float.nan as! T }
                if T.self == Int.self { return 0 as! T }
                if T.self == Int64.self { return 0 as! T }
                if T.self == Int32.self { return 0 as! T }
                if T.self == String.self { return "" as! T }
                if T.self == Bool.self { return false as! T }
                return values[0]
            }
            return convertScalar(s, to: T.self) ?? values[0]
        }
        set {
            let scalar: PandasScalar
            if let d = newValue as? Double { scalar = .float64(d) }
            else if let f = newValue as? Float { scalar = .float32(f) }
            else if let i = newValue as? Int { scalar = .int64(Int64(i)) }
            else if let i64 = newValue as? Int64 { scalar = .int64(i64) }
            else if let i32 = newValue as? Int32 { scalar = .int32(i32) }
            else if let b = newValue as? Bool { scalar = .bool(b) }
            else if let s = newValue as? String { scalar = .string(s) }
            else { scalar = .string(String(describing: newValue)) }
            _storage = rebuildStorage(with: scalar, at: position)
        }
    }

    public subscript(positions: Range<Int>) -> Series<T> {
        let lower = Swift.max(0, positions.lowerBound)
        let upper = Swift.min(count, positions.upperBound)
        guard lower < upper else {
            return Series([], name: name)
        }
        let taken = _storage.take(Array(lower..<upper))
        let slicedIndex = _index.slice(lower..<upper)
        return Series(storage: taken, index: slicedIndex)
    }

    public subscript(label: String) -> T? {
        get {
            guard let pos = _index.position(for: label) else { return nil }
            let s = _storage.scalar(at: pos)
            if s.isMissing { return nil }
            return convertScalar(s, to: T.self)
        }
    }

    public func values(forLabel label: String) -> [T] {
        let positions = _index.allPositions(for: label)
        return positions.compactMap { pos in
            let s = _storage.scalar(at: pos)
            if s.isMissing { return nil }
            return convertScalar(s, to: T.self)
        }
    }

    public func positions(forLabel label: String) -> [Int] {
        _index.allPositions(for: label)
    }

    public subscript(labels: [String]) -> Series<T> {
        var newStorage: [PandasScalar] = []
        var newIndex: [String] = []
        for label in labels {
            if let pos = _index.position(for: label) {
                newStorage.append(_storage.scalar(at: pos))
            } else {
                newStorage.append(.missing)
            }
            newIndex.append(label)
        }
        return Series(storage: AnySeries.fromScalars(newStorage, name: name), index: AnyIndex(newIndex))
    }

    public func head(_ n: Int = 5) -> Series<T> {
        self[0..<Swift.min(n, count)]
    }

    public func tail(_ n: Int = 5) -> Series<T> {
        let start = Swift.max(0, count - n)
        return self[start..<count]
    }

    public func toAnySeries() -> AnySeries {
        AnySeries(_storage._column, index: _index)
    }

    private func convertScalar(_ s: PandasScalar, to type: T.Type) -> T? {
        switch s {
        case .int64(let v): return v as? T ?? Int(v) as? T
        case .int32(let v): return v as? T ?? Int(v) as? T
        case .float64(let v): return v as? T
        case .float32(let v): return v as? T ?? Double(v) as? T
        case .bool(let v): return v as? T
        case .string(let v): return v as? T
        case .missing: return nil
        default: return nil
        }
    }

    private func rebuildStorage(with scalar: PandasScalar, at position: Int) -> AnySeries {
        var scalars = (0..<count).map { _storage.scalar(at: $0) }
        scalars[position] = scalar
        return AnySeries.fromScalars(scalars, name: name, dtype: _storage.dtype)
    }
}

private func makeAnySeries<T>(from values: [T], name: String?) -> AnySeries {
    if let doubles = values as? [Double] {
        let valid = doubles.map { !$0.isNaN }
        return AnySeries(NumericColumn<Double>(values: doubles, name: name, dtype: .float64(nullable: valid.contains(false)), validity: valid))
    } else if let floats = values as? [Float] {
        let valid = floats.map { !$0.isNaN }
        return AnySeries(NumericColumn<Float>(values: floats, name: name, dtype: .float32(nullable: valid.contains(false)), validity: valid))
    } else if let ints = values as? [Int] {
        return AnySeries(NumericColumn<Int64>(values: ints.map(Int64.init), name: name, dtype: .int64(nullable: false)))
    } else if let i64s = values as? [Int64] {
        return AnySeries(NumericColumn<Int64>(values: i64s, name: name, dtype: .int64(nullable: false)))
    } else if let i32s = values as? [Int32] {
        return AnySeries(NumericColumn<Int32>(values: i32s, name: name, dtype: .int32(nullable: false)))
    } else if let bools = values as? [Bool] {
        return AnySeries(BooleanColumn(values: bools, name: name, nullable: false))
    } else if let strings = values as? [String] {
        return AnySeries(StringColumn(values: strings, name: name, nullable: false))
    } else {
        var scalars: [PandasScalar] = []
        for v in values {
            scalars.append(scalarFromValue(v))
        }
        return AnySeries.fromScalars(scalars, name: name)
    }
}

private func scalarFromValue<T>(_ value: T) -> PandasScalar {
    if let d = value as? Double {
        return d.isNaN ? .missing : .float64(d)
    } else if let f = value as? Float {
        return f.isNaN ? .missing : .float32(f)
    } else if let i = value as? Int {
        return .int64(Int64(i))
    } else if let i64 = value as? Int64 {
        return .int64(i64)
    } else if let i32 = value as? Int32 {
        return .int32(i32)
    } else if let b = value as? Bool {
        return .bool(b)
    } else if let s = value as? String {
        return .string(s)
    }
    return .string(String(describing: value))
}

extension Series: Equatable where T: Equatable {
    public static func == (lhs: Series<T>, rhs: Series<T>) -> Bool {
        guard lhs.count == rhs.count else { return false }
        for i in 0..<lhs.count {
            let ls = lhs._storage.scalar(at: i)
            let rs = rhs._storage.scalar(at: i)
            if ls != rs { return false }
        }
        return true
    }
}

extension Series: Hashable where T: Hashable {
    public func hash(into hasher: inout Hasher) {
        for i in 0..<count {
            _storage.scalar(at: i).hash(into: &hasher)
        }
    }
}

extension Series: CustomStringConvertible {
    public var description: String {
        let header = name.map { "\($0) " } ?? ""
        var lines = ["\(header)(\(count),) dtype: \(dtype)"]
        let show = Swift.min(count, 60)
        for i in 0..<show {
            let s = _storage.scalar(at: i)
            lines.append("\(_index.label(at: i))    \(s.description)")
        }
        if count > show {
            lines.append("... \(count - show) more rows")
        }
        return lines.joined(separator: "\n")
    }
}

extension Series {
    public func align(_ other: Series<T>, join: JoinType = .outer) -> (Series<T>, Series<T>) {
        let allLabels = joinLabelSets(labels: _index.labels, otherLabels: other._index.labels, join: join)
        return (reindex(to: allLabels), other.reindex(to: allLabels))
    }

    public func reindex(to labels: [String]) -> Series<T> {
        var newScalars: [PandasScalar] = []
        for label in labels {
            if let pos = _index.position(for: label) {
                newScalars.append(_storage.scalar(at: pos))
            } else {
                newScalars.append(.missing)
            }
        }
        return Series(storage: AnySeries.fromScalars(newScalars, name: name), index: AnyIndex(labels))
    }

    private func joinLabelSets(labels: [String], otherLabels: [String], join: JoinType) -> [String] {
        var result: [String] = []
        var seen = Set<String>()
        switch join {
        case .outer:
            for l in labels {
                if !seen.contains(l) { result.append(l); seen.insert(l) }
            }
            for l in otherLabels {
                if !seen.contains(l) { result.append(l); seen.insert(l) }
            }
        case .inner:
            let otherSet = Set(otherLabels)
            for l in labels where otherSet.contains(l) && !seen.contains(l) {
                result.append(l); seen.insert(l)
            }
        case .left:
            for l in labels where !seen.contains(l) {
                result.append(l); seen.insert(l)
            }
        case .right:
            for l in otherLabels where !seen.contains(l) {
                result.append(l); seen.insert(l)
            }
        }
        return result
    }
}
