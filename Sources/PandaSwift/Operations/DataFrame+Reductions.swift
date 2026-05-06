import Foundation

extension DataFrame {

    public func sum(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        return reductionAggregate(.sum, numericOnly: numericOnly, skipna: skipna)
    }

    public func mean(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        return reductionAggregate(.mean, numericOnly: numericOnly, skipna: skipna)
    }

    public func std(numericOnly: Bool = true, skipna: Bool = true, ddof: Int = 1) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna)
                let v: Double
                if hasMissing && !skipna {
                    v = .nan
                } else {
                    v = computeStd(vals, ddof: ddof)
                }
                cols.append((name, AnySeries.float([v], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["std"]))
    }

    public func prod(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna)
                let p: Double
                if hasMissing && !skipna {
                    p = .nan
                } else {
                    p = vals.isEmpty ? 1.0 : vals.reduce(1.0, *)
                }
                cols.append((name, AnySeries.float([p], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["prod"]))
    }

    public func median(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna).sorted()
                let med: Double
                if hasMissing && !skipna {
                    med = .nan
                } else {
                    med = computeMedian(vals)
                }
                cols.append((name, AnySeries.float([med], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["median"]))
    }

    public func min(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna)
                let m: Double
                if hasMissing && !skipna {
                    m = .nan
                } else {
                    m = vals.min() ?? .nan
                }
                cols.append((name, AnySeries.float([m], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["min"]))
    }

    public func max(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna)
                let m: Double
                if hasMissing && !skipna {
                    m = .nan
                } else {
                    m = vals.max() ?? .nan
                }
                cols.append((name, AnySeries.float([m], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["max"]))
    }

    public func var_(numericOnly: Bool = true, skipna: Bool = true, ddof: Int = 1) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna)
                let v: Double
                if hasMissing && !skipna {
                    v = .nan
                } else {
                    v = computeVar(vals, ddof: ddof)
                }
                cols.append((name, AnySeries.float([v], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["var"]))
    }

    public func sem(numericOnly: Bool = true, skipna: Bool = true, ddof: Int = 1) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna)
                let v: Double
                if hasMissing && !skipna {
                    v = .nan
                } else {
                    v = computeSem(vals, ddof: ddof)
                }
                cols.append((name, AnySeries.float([v], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["sem"]))
    }

    public func all(numericOnly: Bool = false, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            let result: Bool
            if skipna {
                result = (0..<col.count).allSatisfy { i in
                    let s = col.scalar(at: i)
                    if s.isMissing { return true }
                    return s.boolValue ?? false
                }
            } else {
                let allVals = (0..<col.count).map { i -> Bool? in
                    let s = col.scalar(at: i)
                    if s.isMissing { return nil }
                    return s.boolValue ?? false
                }
                if allVals.contains(where: { $0 == nil }) {
                    result = false
                } else {
                    result = allVals.compactMap { $0 }.allSatisfy { $0 }
                }
            }
            cols.append((name, AnySeries.bool([result], name: col.name)))
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["all"]))
    }

    public func any(numericOnly: Bool = false, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            let result: Bool
            if skipna {
                result = (0..<col.count).contains(where: { i in
                    let s = col.scalar(at: i)
                    if s.isMissing { return false }
                    return s.boolValue ?? false
                })
            } else {
                let allVals = (0..<col.count).map { i -> Bool? in
                    let s = col.scalar(at: i)
                    if s.isMissing { return nil }
                    return s.boolValue ?? false
                }
                if allVals.contains(where: { $0 == nil }) {
                    result = false
                } else {
                    result = allVals.compactMap { $0 }.contains(true)
                }
            }
            cols.append((name, AnySeries.bool([result], name: col.name)))
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["any"]))
    }

    public func idxmin(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            var bestIdx = -1
            var bestVal = Double.infinity
            for i in 0..<col.count {
                let s = col.scalar(at: i)
                if s.isMissing {
                    if !skipna { bestIdx = -1; break }
                    continue
                }
                guard let v = s.doubleValue else { continue }
                if v < bestVal {
                    bestVal = v
                    bestIdx = i
                }
            }
            if bestIdx >= 0 {
                cols.append((name, AnySeries.string([index.label(at: bestIdx)], name: col.name)))
            } else {
                cols.append((name, AnySeries.string(["NA"], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["idxmin"]))
    }

    public func idxmax(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            var bestIdx = -1
            var bestVal = -Double.infinity
            for i in 0..<col.count {
                let s = col.scalar(at: i)
                if s.isMissing {
                    if !skipna { bestIdx = -1; break }
                    continue
                }
                guard let v = s.doubleValue else { continue }
                if v > bestVal {
                    bestVal = v
                    bestIdx = i
                }
            }
            if bestIdx >= 0 {
                cols.append((name, AnySeries.string([index.label(at: bestIdx)], name: col.name)))
            } else {
                cols.append((name, AnySeries.string(["NA"], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["idxmax"]))
    }

    private func reductionAggregate(_ op: AggOperation, numericOnly: Bool, skipna: Bool) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let hasMissing = (0..<col.count).contains { col.scalar(at: $0).isMissing }
                let vals = columnDoubleValues(col, skipna: skipna)
                let result: Double
                if hasMissing && !skipna {
                    result = .nan
                } else {
                    switch op {
                    case .sum:
                        result = vals.isEmpty ? 0.0 : vals.reduce(0, +)
                    case .mean:
                        result = vals.isEmpty ? .nan : vals.reduce(0, +) / Double(vals.count)
                    case .min:
                        result = vals.min() ?? .nan
                    case .max:
                        result = vals.max() ?? .nan
                    case .std:
                        result = computeStd(vals, ddof: 1)
                    case .count:
                        result = Double(vals.count)
                    }
                }
                let label: String
                switch op {
                case .sum: label = "sum"
                case .mean: label = "mean"
                case .min: label = "min"
                case .max: label = "max"
                case .std: label = "std"
                case .count: label = "count"
                }
                cols.append((name, AnySeries.float([result], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index([String(describing: op)]))
    }

    private func columnDoubleValues(_ col: AnySeries, skipna: Bool) -> [Double] {
        if skipna {
            return (0..<col.count).compactMap { i in
                let s = col.scalar(at: i)
                return s.isMissing ? nil : s.doubleValue
            }
        }
        let all = (0..<col.count).map { i -> Double? in
            let s = col.scalar(at: i)
            return s.isMissing ? nil : s.doubleValue
        }
        if all.contains(where: { $0 == nil }) { return [] }
        return all.compactMap { $0 }
    }

    private func computeStd(_ vals: [Double], ddof: Int) -> Double {
        let v = computeVar(vals, ddof: ddof)
        return v.isNaN ? .nan : sqrt(v)
    }

    private func computeVar(_ vals: [Double], ddof: Int) -> Double {
        guard vals.count > ddof else { return .nan }
        let m = vals.reduce(0, +) / Double(vals.count)
        let ssq = vals.reduce(0.0) { acc, v in
            let d = v - m; return acc + d * d
        }
        return ssq / Double(vals.count - ddof)
    }

    private func computeSem(_ vals: [Double], ddof: Int) -> Double {
        let v = computeVar(vals, ddof: ddof)
        guard !v.isNaN, vals.count > 0 else { return .nan }
        return sqrt(v) / sqrt(Double(vals.count))
    }

    private func computeMedian(_ sorted: [Double]) -> Double {
        guard !sorted.isEmpty else { return .nan }
        let mid = sorted.count / 2
        if sorted.count % 2 == 0 {
            return (sorted[mid - 1] + sorted[mid]) / 2.0
        }
        return sorted[mid]
    }
}
