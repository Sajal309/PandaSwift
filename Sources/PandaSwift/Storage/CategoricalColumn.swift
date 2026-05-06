public final class CategoricalColumn: ColumnProtocol {
    public let name: String?
    public let dtype: DType
    public private(set) var storage: ColumnStorage<Int>
    public let categories: [String]
    public let ordered: Bool

    public var count: Int { storage.count }

    public init(codes: [Int], categories: [String], ordered: Bool = false,
                name: String? = nil, validity: [Bool]? = nil) {
        self.name = name
        self.dtype = .categorical(ordered: ordered)
        self.categories = categories
        self.ordered = ordered
        if let v = validity {
            self.storage = ColumnStorage(values: codes, validity: v)
        } else {
            self.storage = ColumnStorage(values: codes)
        }
    }

    public func scalar(at position: Int) -> PandasScalar {
        guard position >= 0, position < count else { return .missing }
        guard storage.validity[position] else { return .missing }
        let code = storage.values[position]
        return .categorical(code: code, categories: categories, ordered: ordered)
    }

    public func isna() -> [Bool] { storage.isna() }

    public func take(_ positions: [Int]) -> AnySeries {
        let taken = storage.take(positions)
        return AnySeries(CategoricalColumn(codes: taken.values, categories: categories,
                                           ordered: ordered, name: name,
                                           validity: taken.validity))
    }

    public func filter(mask: [Bool]) -> AnySeries {
        let filtered = storage.filter(mask: mask)
        return AnySeries(CategoricalColumn(codes: filtered.values, categories: categories,
                                           ordered: ordered, name: name,
                                           validity: filtered.validity))
    }

    public func fillna(_ value: PandasScalar) -> AnySeries {
        let fillCode: Int
        if let code = value.categoricalCode {
            fillCode = code
        } else if let cat = value.categoricalCategories?.first,
                  let idx = categories.firstIndex(of: cat) {
            fillCode = idx
        } else {
            return AnySeries(self)
        }
        let filled = storage.fillna(fillCode)
        return AnySeries(CategoricalColumn(codes: filled.values, categories: categories,
                                           ordered: ordered, name: name,
                                           validity: filled.validity))
    }

    public func dropna() -> AnySeries {
        let dropped = storage.dropna()
        return AnySeries(CategoricalColumn(codes: dropped.values, categories: categories,
                                           ordered: ordered, name: name,
                                           validity: dropped.validity))
    }

    public func reorder(_ indices: [Int]) -> AnySeries {
        let reordered = storage.reorder(indices)
        return AnySeries(CategoricalColumn(codes: reordered.values, categories: categories,
                                           ordered: ordered, name: name,
                                           validity: reordered.validity))
    }

    public func astype(_ targetDtype: DType) throws -> AnySeries {
        var resultValues: [PandasScalar] = []
        for i in 0..<count {
            if !storage.validity[i] {
                resultValues.append(.missing)
            } else {
                let code = storage.values[i]
                resultValues.append(try .categorical(code: code, categories: categories, ordered: ordered).asType(targetDtype))
            }
        }
        return AnySeries.fromScalars(resultValues, name: name, dtype: targetDtype)
    }

    public func toValues() -> [PandasScalar] {
        (0..<count).map { scalar(at: $0) }
    }
}

extension CategoricalColumn: CustomStringConvertible {
    public var description: String {
        var parts: [String] = []
        for i in 0..<count {
            if storage.validity[i] {
                let code = storage.values[i]
                parts.append(code < categories.count ? categories[code] : "NA")
            } else {
                parts.append("NA")
            }
        }
        return "[\(parts.joined(separator: ", "))]"
    }
}
