public final class NumericColumn<T: Numeric>: ColumnProtocol where T: Comparable {
    public let name: String?
    public let dtype: DType
    public private(set) var storage: ColumnStorage<T>

    public var count: Int { storage.count }

    public init(values: [T], name: String? = nil, dtype: DType, validity: [Bool]? = nil) {
        self.name = name
        self.dtype = dtype
        if let v = validity {
            self.storage = ColumnStorage(values: values, validity: v)
        } else {
            self.storage = ColumnStorage(values: values)
        }
    }

    public func scalar(at position: Int) -> PandasScalar {
        guard position >= 0, position < count else { return .missing }
        guard storage.validity[position] else { return .missing }
        let val = storage.values[position]
        if let d = val as? Double { return .float64(d) }
        if let f = val as? Float { return .float32(f) }
        if let i = val as? Int { return .int64(Int64(i)) }
        if let i = val as? Int64 { return .int64(i) }
        if let i = val as? Int32 { return .int32(i) }
        return .int64(Int64(val as! Int))
    }

    public func isna() -> [Bool] {
        if let doubles = storage.values as? [Double] {
            return (0..<count).map { !storage.validity[$0] || doubles[$0].isNaN }
        }
        if let floats = storage.values as? [Float] {
            return (0..<count).map { !storage.validity[$0] || floats[$0].isNaN }
        }
        return storage.isna()
    }

    public func take(_ positions: [Int]) -> AnySeries {
        AnySeries(NumericColumn(values: storage.take(positions).values,
                                name: name, dtype: dtype,
                                validity: storage.take(positions).validity))
    }

    public func filter(mask: [Bool]) -> AnySeries {
        let filtered = storage.filter(mask: mask)
        return AnySeries(NumericColumn(values: filtered.values, name: name,
                                       dtype: dtype, validity: filtered.validity))
    }

    public func fillna(_ value: PandasScalar) -> AnySeries {
        guard let d = value.doubleValue else { return AnySeries(self) }
        let fillVal: T = T(exactly: Int(d)) ?? T(exactly: Int64(d)) ?? (0 as! T)
        let filled = storage.fillna(fillVal)
        return AnySeries(NumericColumn(values: filled.values, name: name,
                                       dtype: dtype, validity: filled.validity))
    }

    public func dropna() -> AnySeries {
        let dropped = storage.dropna()
        return AnySeries(NumericColumn(values: dropped.values, name: name,
                                       dtype: dtype, validity: dropped.validity))
    }

    public func reorder(_ indices: [Int]) -> AnySeries {
        let reordered = storage.reorder(indices)
        return AnySeries(NumericColumn(values: reordered.values, name: name,
                                       dtype: dtype, validity: reordered.validity))
    }

    public func astype(_ targetDtype: DType) throws -> AnySeries {
        var resultValues: [PandasScalar] = []
        for i in 0..<count {
            if !storage.validity[i] {
                resultValues.append(.missing)
            } else {
                let scalar = self.scalar(at: i)
                resultValues.append(try scalar.asType(targetDtype))
            }
        }
        return AnySeries.fromScalars(resultValues, name: name, dtype: targetDtype)
    }

    public func toValues() -> [PandasScalar] {
        (0..<count).map { scalar(at: $0) }
    }
}

extension NumericColumn: CustomStringConvertible {
    public var description: String { storage.description }
}
