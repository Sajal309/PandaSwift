import Foundation

public struct GroupBy {
    let df: DataFrame
    let by: [String]
    let sort: Bool
    let dropna: Bool
    let asIndex: Bool

    init(dataframe: DataFrame, by columns: [String], sort: Bool = true, dropna: Bool = true, asIndex: Bool = true) {
        self.df = dataframe
        self.by = columns
        self.sort = sort
        self.dropna = dropna
        self.asIndex = asIndex
    }

    private func scalarKey(at row: Int) -> String {
        let parts: [String] = by.map { colName in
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

    func groups() -> [String: [Int]] {
        var groups: [String: [Int]] = [:]
        for i in 0..<df.rowCount {
            let key = scalarKey(at: i)
            if dropna && key.contains("NA") { continue }
            groups[key, default: []].append(i)
        }
        return groups
    }

    func orderedKeys(from groups: [String: [Int]]) -> [String] {
        if sort {
            return groups.keys.sorted()
        }
        var seen = Set<String>()
        var ordered: [String] = []
        for i in 0..<df.rowCount {
            let key = scalarKey(at: i)
            if !seen.contains(key), groups[key] != nil {
                seen.insert(key)
                ordered.append(key)
            }
        }
        return ordered
    }

    public func count() -> DataFrame {
        let grouped = groups()
        let keys = orderedKeys(from: grouped)
        let counts = keys.map { Double(grouped[$0]!.count) }
        return buildResult(keys: keys, aggColumn: "count", values: counts, dtype: .int64(nullable: false))
    }

    public func size() -> DataFrame {
        return count()
    }

    public func sum(_ column: String? = nil) -> DataFrame? {
        return aggregate(column: column, operation: .sum)
    }

    public func mean(_ column: String? = nil) -> DataFrame? {
        return aggregate(column: column, operation: .mean)
    }

    public func min(_ column: String? = nil) -> DataFrame? {
        return aggregate(column: column, operation: .min)
    }

    public func max(_ column: String? = nil) -> DataFrame? {
        return aggregate(column: column, operation: .max)
    }

    public func std(_ column: String? = nil) -> DataFrame? {
        return aggregate(column: column, operation: .std)
    }

    public func agg(_ column: String, _ op: AggOperation) -> DataFrame? {
        return aggregate(column: column, operation: op)
    }

    private func aggregate(column: String?, operation: AggOperation) -> DataFrame? {
        let grouped = groups()
        let keys = orderedKeys(from: grouped)

        let aggColumns: [String]
        if let col = column {
            aggColumns = [col]
        } else {
            aggColumns = self.df._columnOrder.filter { name in
                guard let c = self.df[name] else { return false }
                return c.dtype.isNumeric
            }
        }
        guard !aggColumns.isEmpty else { return nil }

        var resultCols: [(String, AnySeries)] = []

        for aggCol in aggColumns {
            guard let col = self.df[aggCol] else { continue }
            var aggValues: [Double] = []
            for key in keys {
                let indices = grouped[key]!
                let vals = indices.compactMap { i -> Double? in
                    col.scalar(at: i).doubleValue
                }
                aggValues.append(aggregateValues(vals, op: operation))
            }
            resultCols.append((aggCol, AnySeries.float(aggValues, name: aggCol)))
        }

        var resultDF = buildResult(keys: keys, extraCols: resultCols)
        if !asIndex {
            resultDF = resultDF.resetIndex(drop: true)
        }
        return resultDF
    }

    func aggregateValues(_ values: [Double], op: AggOperation) -> Double {
        guard !values.isEmpty else { return .nan }
        switch op {
        case .sum: return values.reduce(0, +)
        case .mean: return values.reduce(0, +) / Double(values.count)
        case .min: return values.min() ?? .nan
        case .max: return values.max() ?? .nan
        case .std:
            guard values.count > 1 else { return .nan }
            let m = values.reduce(0, +) / Double(values.count)
            let variance = values.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Double(values.count - 1)
            return sqrt(variance)
        case .count: return Double(values.count)
        }
    }

    func parseKeyLabel(_ key: String) -> PandasScalar? {
        if key == "NA" { return .missing }
        if key.hasPrefix("I:") { if let v = Int64(key.dropFirst(2)) { return .int64(v) } }
        if key.hasPrefix("i:") { if let v = Int32(key.dropFirst(2)) { return .int32(v) } }
        if key.hasPrefix("F:") { if let v = Double(key.dropFirst(2)) { return .float64(v) } }
        if key.hasPrefix("f:") { if let v = Float(key.dropFirst(2)) { return .float32(v) } }
        if key == "T" { return .bool(true) }
        if key == "F" { return .bool(false) }
        if key.hasPrefix("S:") { return .string(String(key.dropFirst(2))) }
        if key.hasPrefix("D:") { if let v = Double(key.dropFirst(2)) { return .datetime(Date(timeIntervalSince1970: v)) } }
        if key.hasPrefix("C:") { if let v = Int(key.dropFirst(2)) { return .categorical(code: v, categories: [], ordered: false) } }
        return .string(key)
    }

    func buildResult(keys: [String], aggColumn: String? = nil, values: [Double]? = nil, dtype: DType? = nil, extraCols: [(String, AnySeries)] = []) -> DataFrame {
        var cols: [(String, AnySeries)] = []

        let keyParts = keys.map { $0.components(separatedBy: "\0") }
        for (idx, byCol) in by.enumerated() {
            let keyVals = keyParts.map { $0.count > idx ? $0[idx] : "NA" }
            let scalars = keyVals.compactMap { parseKeyLabel($0) }
            if scalars.count == keyVals.count {
                cols.append((byCol, AnySeries.fromScalars(scalars, name: byCol)))
            } else {
                let strings = keyVals.map { parseKeyLabel($0)?.stringValue ?? $0 }
                cols.append((byCol, AnySeries.string(strings, name: byCol)))
            }
        }

        if let name = aggColumn, let vals = values {
            cols.append((name, AnySeries.float(vals, name: name)))
        }

        for (name, col) in extraCols {
            cols.append((name, col))
        }

        return DataFrame(cols: cols)
    }
}

extension DataFrame {
    public func groupby(_ columns: String..., sort: Bool = true, dropna: Bool = true, asIndex: Bool = true) -> GroupBy {
        GroupBy(dataframe: self, by: columns, sort: sort, dropna: dropna, asIndex: asIndex)
    }

    public func groupby(_ column: String, sort: Bool = true, dropna: Bool = true, asIndex: Bool = true) -> GroupBy {
        GroupBy(dataframe: self, by: [column], sort: sort, dropna: dropna, asIndex: asIndex)
    }
}
