public final class StringColumn: ColumnProtocol {
    public let name: String?
    public let dtype: DType
    public private(set) var storage: ColumnStorage<String>

    public var count: Int { storage.count }

    public init(values: [String], name: String? = nil, nullable: Bool = false, validity: [Bool]? = nil) {
        self.name = name
        self.dtype = .string(nullable: nullable)
        if let v = validity {
            self.storage = ColumnStorage(values: values, validity: v)
        } else {
            self.storage = ColumnStorage(values: values)
        }
    }

    public func scalar(at position: Int) -> PandasScalar {
        guard position >= 0, position < count else { return .missing }
        guard storage.validity[position] else { return .missing }
        return .string(storage.values[position])
    }

    public func isna() -> [Bool] { storage.isna() }

    public func take(_ positions: [Int]) -> AnySeries {
        let taken = storage.take(positions)
        return AnySeries(StringColumn(values: taken.values, name: name,
                                      nullable: true, validity: taken.validity))
    }

    public func filter(mask: [Bool]) -> AnySeries {
        let filtered = storage.filter(mask: mask)
        return AnySeries(StringColumn(values: filtered.values, name: name,
                                      nullable: true, validity: filtered.validity))
    }

    public func fillna(_ value: PandasScalar) -> AnySeries {
        let fillVal = value.stringValue ?? value.description
        let filled = storage.fillna(fillVal)
        return AnySeries(StringColumn(values: filled.values, name: name,
                                      nullable: true, validity: filled.validity))
    }

    public func dropna() -> AnySeries {
        let dropped = storage.dropna()
        return AnySeries(StringColumn(values: dropped.values, name: name,
                                      nullable: false, validity: dropped.validity))
    }

    public func reorder(_ indices: [Int]) -> AnySeries {
        let reordered = storage.reorder(indices)
        return AnySeries(StringColumn(values: reordered.values, name: name,
                                      nullable: true, validity: reordered.validity))
    }

    public func astype(_ targetDtype: DType) throws -> AnySeries {
        var resultValues: [PandasScalar] = []
        for i in 0..<count {
            if !storage.validity[i] {
                resultValues.append(.missing)
            } else {
                resultValues.append(try .string(storage.values[i]).asType(targetDtype))
            }
        }
        return AnySeries.fromScalars(resultValues, name: name, dtype: targetDtype)
    }

    public func toValues() -> [PandasScalar] {
        (0..<count).map { scalar(at: $0) }
    }
}

extension StringColumn: CustomStringConvertible {
    public var description: String { storage.description }
}
