extension DataFrame {

    public func merge(
        _ right: DataFrame,
        on key: String,
        how: JoinType = .inner,
        suffixes: (String, String) = ("_x", "_y")
    ) -> DataFrame? {
        return merge(right, on: [key], how: how, suffixes: suffixes)
    }

    public func merge(
        _ right: DataFrame,
        on keys: [String],
        how: JoinType = .inner,
        suffixes: (String, String) = ("_x", "_y")
    ) -> DataFrame? {
        for key in keys {
            guard _columns[key] != nil, right._columns[key] != nil else { return nil }
        }

        var leftGroups: [String: [Int]] = [:]
        var rightGroups: [String: [Int]] = [:]

        for i in 0..<rowCount {
            let k = typedScalarKey(at: i, columns: keys, df: self)
            leftGroups[k, default: []].append(i)
        }
        for i in 0..<right.rowCount {
            let k = typedScalarKey(at: i, columns: keys, df: right)
            rightGroups[k, default: []].append(i)
        }

        let keySet: Set<String>
        switch how {
        case .inner: keySet = Set(leftGroups.keys).intersection(rightGroups.keys)
        case .left: keySet = Set(leftGroups.keys)
        case .right: keySet = Set(rightGroups.keys)
        case .outer: keySet = Set(leftGroups.keys).union(rightGroups.keys)
        }

        let leftCols = _columnOrder.filter { !keys.contains($0) }
        let rightCols = right._columnOrder.filter { !keys.contains($0) }

        var colData: [String: [PandasScalar]] = [:]

        for col in leftCols {
            let name = rightCols.contains(col) ? col + suffixes.0 : col
            colData[name] = []
        }
        for col in rightCols {
            let name = leftCols.contains(col) ? col + suffixes.1 : col
            colData[name] = []
        }
        for key in keys { colData[key] = [] }

        var orderedKeys: [String]
        switch how {
        case .inner, .left:
            var seen = Set<String>()
            orderedKeys = []
            for i in 0..<rowCount {
                let k = typedScalarKey(at: i, columns: keys, df: self)
                if keySet.contains(k), !seen.contains(k) {
                    seen.insert(k)
                    orderedKeys.append(k)
                }
            }
        case .right:
            var seen = Set<String>()
            orderedKeys = []
            for i in 0..<right.rowCount {
                let k = typedScalarKey(at: i, columns: keys, df: right)
                if keySet.contains(k), !seen.contains(k) {
                    seen.insert(k)
                    orderedKeys.append(k)
                }
            }
        case .outer:
            orderedKeys = keySet.sorted()
        }

        for k in orderedKeys {
            let leftIdxs = leftGroups[k] ?? []
            let rightIdxs = rightGroups[k] ?? []

            if leftIdxs.isEmpty {
                if how == .outer || how == .right {
                    for ri in rightIdxs {
                        for col in leftCols {
                            let name = rightCols.contains(col) ? col + suffixes.0 : col
                            colData[name]!.append(.missing)
                        }
                        for col in rightCols {
                            let name = leftCols.contains(col) ? col + suffixes.1 : col
                            colData[name]!.append(right._columns[col]!.scalar(at: ri))
                        }
                        for key in keys {
                            colData[key]!.append(right._columns[key]!.scalar(at: ri))
                        }
                    }
                }
            } else if rightIdxs.isEmpty {
                if how == .outer || how == .left {
                    for li in leftIdxs {
                        for col in leftCols {
                            let name = rightCols.contains(col) ? col + suffixes.0 : col
                            colData[name]!.append(_columns[col]!.scalar(at: li))
                        }
                        for col in rightCols {
                            let name = leftCols.contains(col) ? col + suffixes.1 : col
                            colData[name]!.append(.missing)
                        }
                        for key in keys {
                            colData[key]!.append(_columns[key]!.scalar(at: li))
                        }
                    }
                }
            } else {
                for li in leftIdxs {
                    for ri in rightIdxs {
                        for col in leftCols {
                            let name = rightCols.contains(col) ? col + suffixes.0 : col
                            colData[name]!.append(_columns[col]!.scalar(at: li))
                        }
                        for col in rightCols {
                            let name = leftCols.contains(col) ? col + suffixes.1 : col
                            colData[name]!.append(right._columns[col]!.scalar(at: ri))
                        }
                        for key in keys {
                            colData[key]!.append(_columns[key]!.scalar(at: li))
                        }
                    }
                }
            }
        }

        let allColumns = colData.keys.sorted { a, b in
            (keys.contains(a) ? 0 : 1) < (keys.contains(b) ? 0 : 1)
        }

        var cols: [(String, AnySeries)] = []
        for col in allColumns {
            let values = colData[col]!
            if !values.isEmpty {
                cols.append((col, AnySeries.fromScalars(values, name: col)))
            }
        }
        return DataFrame(cols: cols)
    }
}

private func typedScalarKey(at row: Int, columns: [String], df: DataFrame) -> String {
    let parts: [String] = columns.map { colName in
        guard let col = df[colName] else { return "NA" }
        let s = col.scalar(at: row)
        if s.isMissing { return "NA" }
        switch s {
        case .int64(let v): return "I:\(v)"
        case .int32(let v): return "i:\(v)"
        case .float64(let v): return "F:\(v)"
        case .float32(let v): return "f:\(v)"
        case .bool(let v): return v ? "T" : "F"
        case .string(let v): return "S:\(v)"
        case .datetime(let v): return "D:\(v.timeIntervalSince1970)"
        case .categorical(let code, _, _): return "C:\(code)"
        case .missing: return "NA"
        }
    }
    return parts.joined(separator: "\0")
}
