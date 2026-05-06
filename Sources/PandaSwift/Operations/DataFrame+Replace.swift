import Foundation

extension DataFrame {

    public func replace(_ dict: [String: [PandasScalar: PandasScalar]]) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if let mapping = dict[name] {
                let result: [PandasScalar] = (0..<col.count).map { i in
                    let s = col.scalar(at: i)
                    return mapping[s] ?? s
                }
                cols.append((name, AnySeries.fromScalars(result, name: col.name, dtype: col.dtype)))
            } else {
                cols.append((name, col))
            }
        }
        return DataFrame(cols: cols, index: index)
    }

    public func replace(toReplace: PandasScalar, value: PandasScalar) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            let result: [PandasScalar] = (0..<col.count).map { i in
                let s = col.scalar(at: i)
                return s == toReplace ? value : s
            }
            cols.append((name, AnySeries.fromScalars(result, name: col.name, dtype: col.dtype)))
        }
        return DataFrame(cols: cols, index: index)
    }

    public func replace(_ mapping: [PandasScalar: PandasScalar]) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            let result: [PandasScalar] = (0..<col.count).map { i in
                let s = col.scalar(at: i)
                return mapping[s] ?? s
            }
            cols.append((name, AnySeries.fromScalars(result, name: col.name, dtype: col.dtype)))
        }
        return DataFrame(cols: cols, index: index)
    }
}

extension Series where T: PandasType {

    public func replace(_ dict: [T: T]) -> Series<T> {
        let storage = toAnySeries()
        let result: [PandasScalar] = (0..<count).map { i in
            let s = storage.scalar(at: i)
            if !s.isMissing, let val = convertScalar(s, to: T.self) {
                if let replacement = dict[val] {
                    return scalarFromValue(replacement)
                }
            }
            return s
        }
        return Series<T>(storage: AnySeries.fromScalars(result, name: name), index: index)
    }

    public func replace(toReplace: T, value: T) -> Series<T> {
        return replace([toReplace: value])
    }

    private func convertScalar(_ s: PandasScalar, to type: T.Type) -> T? {
        switch s {
        case .int64(let v): return v as? T ?? Int(v) as? T
        case .int32(let v): return v as? T ?? Int(v) as? T
        case .float64(let v): return v as? T
        case .float32(let v): return v as? T ?? Double(v) as? T
        case .bool(let v): return v as? T
        case .string(let v): return v as? T
        default: return nil
        }
    }

    private func scalarFromValue(_ value: T) -> PandasScalar {
        if let d = value as? Double { return .float64(d) }
        if let f = value as? Float { return .float32(f) }
        if let i = value as? Int { return .int64(Int64(i)) }
        if let i64 = value as? Int64 { return .int64(i64) }
        if let i32 = value as? Int32 { return .int32(i32) }
        if let b = value as? Bool { return .bool(b) }
        if let s = value as? String { return .string(s) }
        return .string(String(describing: value))
    }
}
