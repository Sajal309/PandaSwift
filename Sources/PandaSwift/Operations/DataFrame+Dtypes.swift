import Foundation

// MARK: - DataFrame dtypes, select_dtypes

extension DataFrame {

    public var dtypes: [String: DType] {
        var result: [String: DType] = [:]
        for name in _columnOrder {
            if let col = _columns[name] {
                result[name] = col.dtype
            }
        }
        return result
    }

    public func select_dtypes(include: [DType]? = nil, exclude: [DType]? = nil) -> DataFrame {
        let includedNames = _columnOrder.filter { name in
            guard let col = _columns[name] else { return false }
            let dt = col.dtype

            if let inc = include, !inc.isEmpty {
                let matches = inc.contains { includeType in
                    switch (includeType, dt) {
                    case (.int64, .int64): return true
                    case (.int32, .int32): return true
                    case (.float64, .float64): return true
                    case (.float32, .float32): return true
                    case (.bool, .bool): return true
                    case (.string, .string): return true
                    case (.categorical, .categorical): return true
                    case (.datetime, .datetime): return true
                    case (.object, .object): return true
                    case (.int64, .int32), (.int32, .int64): return true
                    case (.float64, .float32), (.float32, .float64): return true
                    default:
                        return includeType.isNumeric && dt.isNumeric
                    }
                }
                if !matches { return false }
            }

            if let exc = exclude, !exc.isEmpty {
                let shouldExclude = exc.contains { excludeType in
                    switch (excludeType, dt) {
                    case (.int64, .int64), (.int32, .int32): return true
                    case (.float64, .float64), (.float32, .float32): return true
                    case (.bool, .bool): return true
                    case (.string, .string): return true
                    case (.categorical, .categorical): return true
                    case (.datetime, .datetime): return true
                    case (.object, .object): return true
                    default: return excludeType.isNumeric && dt.isNumeric
                    }
                }
                if shouldExclude { return false }
            }

            return true
        }

        var cols: [(String, AnySeries)] = []
        for name in includedNames {
            if let col = _columns[name] {
                cols.append((name, col))
            }
        }
        return DataFrame(cols: cols, index: index)
    }
}
