import Foundation

extension DataFrame {
    public func sortValues(by column: String, ascending: Bool = true, naPosition: String = "last") -> DataFrame {
        guard let col = _columns[column] else { return self }

        let pairs: [(PandasScalar, Int)] = (0..<col.count).map { i in
            (col.scalar(at: i), i)
        }
        let orderedPairs: [(PandasScalar, Int)]
        if ascending {
            orderedPairs = pairs.sorted { a, b in
                if a.0.isMissing { return naPosition == "first" }
                if b.0.isMissing { return naPosition != "first" }
                return a.0.compare(b.0) == .orderedAscending
            }
        } else {
            orderedPairs = pairs.sorted { a, b in
                if a.0.isMissing { return naPosition == "first" }
                if b.0.isMissing { return naPosition != "first" }
                return a.0.compare(b.0) == .orderedDescending
            }
        }
        let order = orderedPairs.map { $0.1 }

        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let c = _columns[name] else { continue }
            cols.append((name, c.reorder(order)))
        }
        return DataFrame(cols: cols, index: Index(order.map { index.label(at: $0) }))
    }

    public func describe() -> DataFrame? {
        var resultCols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if col.dtype.isNumeric {
                let stats = describeColumn(col, name: name)
                resultCols.append((name, stats))
            }
        }
        if resultCols.isEmpty { return nil }
        let statLabels = ["count", "mean", "std", "min", "25%", "50%", "75%", "max"]
        return DataFrame(cols: resultCols, index: Index(statLabels))
    }

    private func describeColumn(_ col: AnySeries, name: String) -> AnySeries {
        let validVals = (0..<col.count).compactMap { i -> Double? in
            let s = col.scalar(at: i)
            return s.isMissing ? nil : s.doubleValue
        }
        let c = Double(validVals.count)
        let m = validVals.isEmpty ? Double.nan : validVals.reduce(0, +) / Double(validVals.count)

        let sorted = validVals.sorted()
        let variance: Double
        if validVals.count > 1 {
            variance = validVals.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Double(validVals.count - 1)
        } else {
            variance = .nan
        }
        let s = sqrt(variance)

        func percentile(_ p: Double) -> Double {
            guard !sorted.isEmpty else { return .nan }
            let n = Double(sorted.count - 1)
            let idx = p * n
            let lo = Int(floor(idx))
            let hi = Int(ceil(idx))
            if lo == hi { return sorted[Swift.min(lo, sorted.count - 1)] }
            let frac = idx - Double(lo)
            return sorted[Swift.min(lo, sorted.count - 1)] + (sorted[Swift.min(hi, sorted.count - 1)] - sorted[Swift.min(lo, sorted.count - 1)]) * frac
        }

        let stats: [Double] = [c, m, s,
                               sorted.first ?? .nan,
                               percentile(0.25),
                               sorted.isEmpty ? .nan : (sorted.count % 2 == 0 ? (sorted[sorted.count/2-1] + sorted[sorted.count/2]) / 2.0 : sorted[sorted.count/2]),
                               percentile(0.75),
                               sorted.last ?? .nan]
        return AnySeries.float(stats, name: name)
    }

    public func shift(periods: Int = 1) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            let scalars = (0..<col.count).map { col.scalar(at: $0) }
            let fill: PandasScalar = .missing
            var shifted = [PandasScalar](repeating: fill, count: scalars.count)
            if periods > 0 {
                for i in periods..<scalars.count {
                    shifted[i] = scalars[i - periods]
                }
            } else if periods < 0 {
                let offset = -periods
                for i in 0..<(scalars.count - offset) {
                    shifted[i] = scalars[i + offset]
                }
            } else {
                shifted = scalars
            }
            cols.append((name, AnySeries.fromScalars(shifted, name: col.name, dtype: col.dtype)))
        }
        return DataFrame(cols: cols, index: index)
    }

    public func diff(periods: Int = 1) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if !col.dtype.isNumeric {
                cols.append((name, col))
                continue
            }
            let shifted = shiftColumn(col, periods: periods)
            var result: [PandasScalar] = []
            for i in 0..<col.count {
                let a = col.scalar(at: i)
                let b = shifted[i]
                if a.isMissing || b.isMissing {
                    result.append(.missing)
                } else if let da = a.doubleValue, let db = b.doubleValue {
                    result.append(.float64(da - db))
                } else {
                    result.append(.missing)
                }
            }
            cols.append((name, AnySeries.fromScalars(result, name: col.name)))
        }
        return DataFrame(cols: cols, index: index)
    }

    private func shiftColumn(_ col: AnySeries, periods: Int) -> [PandasScalar] {
        let scalars = (0..<col.count).map { col.scalar(at: $0) }
        let fill: PandasScalar = .missing
        var shifted = [PandasScalar](repeating: fill, count: scalars.count)
        if periods > 0 {
            for i in periods..<scalars.count {
                shifted[i] = scalars[i - periods]
            }
        } else if periods < 0 {
            let offset = -periods
            for i in 0..<(scalars.count - offset) {
                shifted[i] = scalars[i + offset]
            }
        } else {
            return scalars
        }
        return shifted
    }
}
