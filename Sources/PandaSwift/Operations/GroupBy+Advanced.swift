import Foundation

// MARK: - Advanced aggregation: first, last, nth, median, var, quantile

extension GroupBy {

    // First value in each group (all columns, preserving types)
    public func first() -> DataFrame? {
        let grp = groups()
        let keys = orderedKeys(from: grp)
        guard !keys.isEmpty else { return nil }

        var extraCols: [(String, AnySeries)] = []
        for colName in df._columnOrder where !by.contains(colName) {
            guard let col = df._columns[colName] else { continue }
            var scalars: [PandasScalar] = []
            for key in keys {
                let indices = grp[key] ?? []
                if let firstIdx = indices.first {
                    scalars.append(col.scalar(at: firstIdx))
                } else {
                    scalars.append(.missing)
                }
            }
            extraCols.append((colName, AnySeries.fromScalars(scalars, name: colName, dtype: col.dtype)))
        }

        return buildResult(keys: keys, extraCols: extraCols)
    }

    // Last value in each group
    public func last() -> DataFrame? {
        let grp = groups()
        let keys = orderedKeys(from: grp)
        guard !keys.isEmpty else { return nil }

        var extraCols: [(String, AnySeries)] = []
        for colName in df._columnOrder where !by.contains(colName) {
            guard let col = df._columns[colName] else { continue }
            var scalars: [PandasScalar] = []
            for key in keys {
                let indices = grp[key] ?? []
                if let lastIdx = indices.last {
                    scalars.append(col.scalar(at: lastIdx))
                } else {
                    scalars.append(.missing)
                }
            }
            extraCols.append((colName, AnySeries.fromScalars(scalars, name: colName, dtype: col.dtype)))
        }

        return buildResult(keys: keys, extraCols: extraCols)
    }

    // nth value in each group (0-indexed)
    public func nth(_ n: Int) -> DataFrame? {
        let grp = groups()
        let keys = orderedKeys(from: grp)
        guard !keys.isEmpty else { return nil }

        var extraCols: [(String, AnySeries)] = []
        for colName in df._columnOrder where !by.contains(colName) {
            guard let col = df._columns[colName] else { continue }
            var scalars: [PandasScalar] = []
            for key in keys {
                let indices = grp[key] ?? []
                if n >= 0, n < indices.count {
                    scalars.append(col.scalar(at: indices[n]))
                } else {
                    scalars.append(.missing)
                }
            }
            extraCols.append((colName, AnySeries.fromScalars(scalars, name: colName, dtype: col.dtype)))
        }

        return buildResult(keys: keys, extraCols: extraCols)
    }

    // Median of each group
    public func median(_ column: String? = nil) -> DataFrame? {
        return aggregateNumeric(column: column) { values in
            guard !values.isEmpty else { return .nan }
            let sorted = values.sorted()
            let n = sorted.count
            if n % 2 == 1 {
                return sorted[n / 2]
            } else {
                return (sorted[n / 2 - 1] + sorted[n / 2]) / 2.0
            }
        }
    }

    // Variance of each group (sample variance, ddof=1)
    public func `var`(_ column: String? = nil) -> DataFrame? {
        return aggregateNumeric(column: column) { values in
            guard values.count > 1 else { return .nan }
            let m = values.reduce(0, +) / Double(values.count)
            let variance = values.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(values.count - 1)
            return variance
        }
    }

    // Quantile of each group (0 <= q <= 1)
    public func quantile(_ q: Double, _ column: String? = nil) -> DataFrame? {
        guard q >= 0, q <= 1 else { return nil }
        return aggregateNumeric(column: column) { values in
            guard !values.isEmpty else { return .nan }
            let sorted = values.sorted()
            let n = Double(sorted.count - 1)
            let idx = q * n
            let lo = Int(floor(idx))
            let hi = Int(ceil(idx))
            if lo == hi { return sorted[lo] }
            let frac = idx - Double(lo)
            return sorted[lo] + (sorted[hi] - sorted[lo]) * frac
        }
    }

    // Helper: apply a numeric aggregation to specified or all numeric columns
    private func aggregateNumeric(column: String?, aggregator: ([Double]) -> Double) -> DataFrame? {
        let grp = groups()
        let keys = orderedKeys(from: grp)
        guard !keys.isEmpty else { return nil }

        let targetColumns: [String]
        if let col = column {
            targetColumns = [col]
        } else {
            targetColumns = df._columnOrder.filter { df._columns[$0]?.dtype.isNumeric ?? false }
        }

        var extraCols: [(String, AnySeries)] = []
        for colName in targetColumns {
            guard let col = df._columns[colName] else { continue }
            var values: [Double] = []
            for key in keys {
                let indices = grp[key] ?? []
                let vals = indices.compactMap { i in col.scalar(at: i).doubleValue }
                values.append(aggregator(vals))
            }
            extraCols.append((colName, AnySeries.float(values, name: colName)))
        }

        return buildResult(keys: keys, extraCols: extraCols)
    }
}
