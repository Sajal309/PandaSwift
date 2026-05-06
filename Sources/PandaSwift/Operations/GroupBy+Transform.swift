import Foundation

// MARK: - transform, apply, filter

extension GroupBy {

    // transform: broadcast group-level aggregate back to each row
    public func transform(_ column: String, _ op: AggOperation) -> Series<Double>? {
        guard df._columns[column] != nil else { return nil }
        let grp = groups()
        var result = [Double](repeating: .nan, count: df.rowCount)

        for (_, indices) in grp {
            let vals = indices.compactMap { i in df._columns[column]?.scalar(at: i).doubleValue }
                let aggVal = aggregateValues(vals, op: op)
            for idx in indices {
                result[idx] = aggVal
            }
        }

        return Series<Double>(result, index: df.index.labels, name: "\(column)_\(op.rawValue)")
    }

    // apply: apply an arbitrary function to each group sub-DataFrame (scalar result)
    public func apply(_ closure: (DataFrame) -> PandasScalar?) -> DataFrame? {
        let grp = groups()
        let keys = orderedKeys(from: grp)
        guard !keys.isEmpty else { return nil }

        var resultValues: [PandasScalar] = []
        for key in keys {
            let indices = grp[key] ?? []
            let subDF = extractGroup(indices)
            let val = closure(subDF) ?? .missing
            resultValues.append(val)
        }

        let resultDF = buildResult(keys: keys, extraCols: [("result", AnySeries.fromScalars(resultValues, name: "result"))])
        return resultDF
    }

    // apply: apply a function that returns a Series per group
    public func applySeries(_ closure: (DataFrame) -> AnySeries?) -> DataFrame? {
        let grp = groups()
        let keys = orderedKeys(from: grp)
        guard !keys.isEmpty else { return nil }

        var allKeyScalars: [[PandasScalar]] = Array(repeating: [], count: by.count)
        var resultScalars: [PandasScalar] = []
        var newLabels: [String] = []

        for (gi, key) in keys.enumerated() {
            let indices = grp[key] ?? []
            let subDF = extractGroup(indices)
            guard let series = closure(subDF), series.count > 0 else { continue }

            let parsed = parseKeyParts(key)
            for (bi, part) in parsed.enumerated() {
                allKeyScalars[bi].append(contentsOf: Array(repeating: part, count: series.count))
            }
            for i in 0..<series.count {
                resultScalars.append(series.scalar(at: i))
                newLabels.append("\(key)_\(i)")
            }
        }

        var cols: [(String, AnySeries)] = []
        for (bi, colName) in by.enumerated() {
            cols.append((colName, AnySeries.fromScalars(allKeyScalars[bi], name: colName)))
        }
        if !resultScalars.isEmpty {
            cols.append(("result", AnySeries.fromScalars(resultScalars, name: "result")))
        }
        return DataFrame(cols: cols, index: Index(newLabels))
    }

    // filter: keep groups that satisfy a predicate
    public func filter(_ predicate: (DataFrame) -> Bool) -> DataFrame {
        let grp = groups()
        var mask = [Bool](repeating: false, count: df.rowCount)
        var keepGroups = Set<String>()

        for (key, indices) in grp {
            let subDF = extractGroup(indices)
            if predicate(subDF) {
                keepGroups.insert(key)
            }
        }

        for (key, indices) in grp where keepGroups.contains(key) {
            for idx in indices {
                mask[idx] = true
            }
        }

        return df[mask]
    }

    // Helper: extract a sub-DataFrame for a set of row indices
    private func extractGroup(_ indices: [Int]) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in df._columnOrder {
            if let col = df._columns[name] {
                cols.append((name, col.take(indices)))
            }
        }
        let newLabels = indices.map { df.index.label(at: $0) }
        return DataFrame(cols: cols, index: Index(newLabels))
    }

    // Helper: parse a composite key string into individual PandasScalar parts
    private func parseKeyParts(_ key: String) -> [PandasScalar] {
        let parts = key.components(separatedBy: "\0")
        return parts.compactMap { part in
            guard part.count > 2 else { return PandasScalar.string(part) }
            let prefix = String(part.prefix(2))
            let value = String(part.dropFirst(2))
            switch prefix {
            case "I:": return Int64(value).map { .int64($0) } ?? .string(part)
            case "i:": return Int32(value).map { .int32($0) } ?? .string(part)
            case "F:": return Double(value).map { .float64($0) } ?? .string(part)
            case "f:": return Float(value).map { .float32($0) } ?? .string(part)
            case "S:": return .string(value)
            case "B:": return .bool(value == "true")
            default: return .string(part)
            }
        }
    }

}
