import Foundation

// MARK: - Series.where and Series.mask

extension Series {
    public func `where`(_ cond: Series<Bool>, other: T) -> Series<T> {
        precondition(count == cond.count, "Condition must have same length as Series")
        var newScalars: [PandasScalar] = []
        for i in 0..<count {
            let s = scalars[i]
            let condTrue = cond.scalars[i].boolValue ?? false
            if condTrue {
                newScalars.append(s)
            } else {
                newScalars.append(scalarFromValue(other))
            }
        }
        return Series(storage: AnySeries.fromScalars(newScalars, name: name), index: index)
    }

    public func `where`(callable cond: (T) -> Bool, other: T) -> Series<T> {
        let bools = optionalValues.map { opt -> Bool in
            guard let v = opt else { return false }
            return cond(v)
        }
        return `where`(Series<Bool>(bools, index: index.labels, name: name), other: other)
    }

    public func mask(_ cond: Series<Bool>, other: T) -> Series<T> {
        precondition(count == cond.count, "Condition must have same length as Series")
        var newScalars: [PandasScalar] = []
        for i in 0..<count {
            let s = scalars[i]
            let condTrue = cond.scalars[i].boolValue ?? false
            if condTrue {
                newScalars.append(scalarFromValue(other))
            } else {
                newScalars.append(s)
            }
        }
        return Series(storage: AnySeries.fromScalars(newScalars, name: name), index: index)
    }

    public func mask(callable cond: (T) -> Bool, other: T) -> Series<T> {
        let bools = optionalValues.map { opt -> Bool in
            guard let v = opt else { return false }
            return cond(v)
        }
        return mask(Series<Bool>(bools, index: index.labels, name: name), other: other)
    }

    private func scalarFromValue(_ value: T) -> PandasScalar {
        if let d = value as? Double { return d.isNaN ? .missing : .float64(d) }
        if let f = value as? Float { return f.isNaN ? .missing : .float32(f) }
        if let i = value as? Int { return .int64(Int64(i)) }
        if let i64 = value as? Int64 { return .int64(i64) }
        if let i32 = value as? Int32 { return .int32(i32) }
        if let b = value as? Bool { return .bool(b) }
        if let s = value as? String { return .string(s) }
        return .string(String(describing: value))
    }
}

// MARK: - DataFrame.where and DataFrame.mask

extension DataFrame {
    public func `where`(_ cond: DataFrame, other: PandasScalar) -> DataFrame {
        precondition(shape == cond.shape, "Condition DataFrame must have same shape")
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name], let condCol = cond._columns[name] else { continue }
            var newScalars: [PandasScalar] = []
            for i in 0..<rowCount {
                let condVal = condCol.scalar(at: i)
                let isTrue = condVal.boolValue ?? false
                if isTrue {
                    newScalars.append(col.scalar(at: i))
                } else {
                    newScalars.append(other)
                }
            }
            cols.append((name, AnySeries.fromScalars(newScalars, name: name, dtype: col.dtype)))
        }
        return DataFrame(cols: cols, index: index)
    }

    public func mask(_ cond: DataFrame, other: PandasScalar) -> DataFrame {
        precondition(shape == cond.shape, "Condition DataFrame must have same shape")
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name], let condCol = cond._columns[name] else { continue }
            var newScalars: [PandasScalar] = []
            for i in 0..<rowCount {
                let condVal = condCol.scalar(at: i)
                let isTrue = condVal.boolValue ?? false
                if isTrue {
                    newScalars.append(other)
                } else {
                    newScalars.append(col.scalar(at: i))
                }
            }
            cols.append((name, AnySeries.fromScalars(newScalars, name: name, dtype: col.dtype)))
        }
        return DataFrame(cols: cols, index: index)
    }
}
