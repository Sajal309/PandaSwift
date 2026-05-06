import Foundation

// MARK: - Multi-function aggregation

extension GroupBy {

    // Single dict: column -> single operation
    public func agg(operations: [String: AggOperation]) -> DataFrame? {
        guard !operations.isEmpty else { return nil }
        let grp = groups()
        let keys = orderedKeys(from: grp)

        var extraCols: [(String, AnySeries)] = []
        for (col, op) in operations {
            guard let _ = df._columns[col] else { continue }
            var values: [Double] = []
            for key in keys {
                let indices = grp[key] ?? []
                let vals = indices.compactMap { i in df._columns[col]?.scalar(at: i).doubleValue }
                values.append(aggregateValues(vals, op: op))
            }
            let colName = "\(col)_\(op.rawValue)"
            extraCols.append((colName, AnySeries.float(values, name: colName)))
        }

        return buildResult(keys: keys, extraCols: extraCols)
    }

    // Multi-function per column: [String: [AggOperation]]
    public func agg(_ aggregations: [String: [AggOperation]]) -> DataFrame? {
        guard !aggregations.isEmpty else { return nil }
        let grp = groups()
        let keys = orderedKeys(from: grp)

        var extraCols: [(String, AnySeries)] = []
        for (col, ops) in aggregations {
            guard let _ = df._columns[col] else { continue }
            for op in ops {
                var values: [Double] = []
                for key in keys {
                    let indices = grp[key] ?? []
                    let vals = indices.compactMap { i in df._columns[col]?.scalar(at: i).doubleValue }
                    values.append(aggregateValues(vals, op: op))
                }
                let colName = "\(col)_\(op.rawValue)"
                extraCols.append((colName, AnySeries.float(values, name: colName)))
            }
        }

        return buildResult(keys: keys, extraCols: extraCols)
    }

    // Named aggregation tuples: [(column, operation, resultName)]
    public func agg(_ namedAggs: [(String, AggOperation, String)]) -> DataFrame? {
        guard !namedAggs.isEmpty else { return nil }
        let grp = groups()
        let keys = orderedKeys(from: grp)

        var extraCols: [(String, AnySeries)] = []
        for (col, op, resultName) in namedAggs {
            guard let _ = df._columns[col] else { continue }
            var values: [Double] = []
            for key in keys {
                let indices = grp[key] ?? []
                let vals = indices.compactMap { i in df._columns[col]?.scalar(at: i).doubleValue }
                values.append(aggregateValues(vals, op: op))
            }
            extraCols.append((resultName, AnySeries.float(values, name: resultName)))
        }

        return buildResult(keys: keys, extraCols: extraCols)
    }
}
