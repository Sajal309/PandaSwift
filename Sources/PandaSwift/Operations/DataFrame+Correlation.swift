import Foundation

extension DataFrame {

    public func corr() -> DataFrame? {
        let numericCols = columnNames.filter {
            guard let col = _columns[$0] else { return false }
            switch col.dtype {
            case .int64, .int32, .float64, .float32: return true
            default: return false
            }
        }
        guard numericCols.count >= 2 else { return nil }

        let names = numericCols.sorted()
        let n = rowCount

        var series: [Series<Double>] = []
        for name in names {
            guard let col = _columns[name] else { return nil }
            let vals: [Double]
            switch col.dtype {
            case .int64:
                if let typed: Series<Int64> = col.cast() {
                    vals = typed.values.map(Double.init)
                } else { continue }
            case .int32:
                if let typed: Series<Int32> = col.cast() {
                    vals = typed.values.map(Double.init)
                } else { continue }
            case .float64:
                if let typed: Series<Double> = col.cast() {
                    vals = typed.values
                } else { continue }
            case .float32:
                if let typed: Series<Float> = col.cast() {
                    vals = typed.values.map(Double.init)
                } else { continue }
            default: continue
            }
            guard !vals.isEmpty else { continue }

            let m = vals.reduce(0, +) / Double(vals.count)
            let std = sqrt(vals.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Double(vals.count))
            let standardized = vals.map { ($0 - m) / (std == 0 ? 1 : std) }
            series.append(Series<Double>(standardized, name: name))
        }

        var dict: [String: AnySeries] = [:]
        for (i, si) in series.enumerated() {
            var row: [Double] = []
            for (_, sj) in series.enumerated() {
                let r = pearsonR(si.values, sj.values, n: n)
                row.append(r)
            }
            dict[names[i]] = AnySeries(Series(row, name: names[i]))
        }
        return DataFrame(dict, index: Index(names))
    }

    private func pearsonR(_ a: [Double], _ b: [Double], n: Int) -> Double {
        guard n > 1 else { return .nan }
        var sumA: Double = 0, sumB: Double = 0
        for i in 0..<n { sumA += a[i]; sumB += b[i] }
        let meanA = sumA / Double(n)
        let meanB = sumB / Double(n)
        var cov: Double = 0
        var varA: Double = 0
        var varB: Double = 0
        for i in 0..<n {
            let da = a[i] - meanA
            let db = b[i] - meanB
            cov += da * db
            varA += da * da
            varB += db * db
        }
        let denom = sqrt(varA * varB)
        return denom == 0 ? .nan : cov / denom
    }

    public func cov() -> DataFrame? {
        let corrDF = corr()
        guard let corr = corrDF else { return nil }
        var dict: [String: AnySeries] = [:]
        for name in corr.columnNames {
            guard let col = corr[name] else { continue }
            var row: [Double] = []
            for i in 0..<corr.rowCount {
                let corrVal = extractDouble(col, at: i)
                let stdA = columnStd(extractColumn(name, from: corr))
                let otherName = corr.index.label(at: i)
                let stdB = columnStd(extractColumn(otherName, from: corr))
                row.append(corrVal * stdA * stdB)
            }
            dict[name] = AnySeries(Series(row, name: name))
        }
        return DataFrame(dict, index: corr.index)
    }

    private func extractDouble(_ col: AnySeries, at index: Int) -> Double {
        switch col.dtype {
        case .float64:
            if let typed: Series<Double> = col.cast() { return typed.values[index] }
        default: break
        }
        return .nan
    }

    private func columnStd(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        let m = values.reduce(0, +) / Double(values.count)
        let variance = values.reduce(0.0) { acc, v in
            let diff = v - m; return acc + diff * diff
        } / Double(values.count)
        return sqrt(variance)
    }

    private func extractColumn(_ name: String, from df: DataFrame) -> [Double] {
        guard let col = df[name] else { return [] }
        switch col.dtype {
        case .float64:
            if let typed: Series<Double> = col.cast() { return typed.values }
        default: break
        }
        return []
    }

    public func corrwith(_ other: Series<Double>, skipna: Bool = true) -> Series<Double>? {
        let alignedSeries = other.reindex(to: index.labels)
        let seriesVals: [Double] = (0..<alignedSeries.count).map { i in
            let s = alignedSeries.toAnySeries().scalar(at: i)
            return s.isMissing ? .nan : (s.doubleValue ?? .nan)
        }

        var corrValues: [Double] = []
        var corrNames: [String] = []

        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            guard col.dtype.isNumeric else { continue }
            let colVals: [Double] = (0..<col.count).map { i in
                let s = col.scalar(at: i)
                return s.isMissing ? .nan : (s.doubleValue ?? .nan)
            }
            let r = pearsonRWithNA(colVals, seriesVals, skipna: skipna)
            corrValues.append(r)
            corrNames.append(name)
        }

        guard !corrValues.isEmpty else { return nil }
        return Series<Double>(corrValues, index: corrNames)
    }

    private func pearsonRWithNA(_ a: [Double], _ b: [Double], skipna: Bool) -> Double {
        if skipna {
            let pairs = zip(a, b).filter { !$0.0.isNaN && !$0.1.isNaN }
            guard pairs.count > 1 else { return .nan }
            let validA = pairs.map { $0.0 }
            let validB = pairs.map { $0.1 }
            return pearsonR(validA, validB, n: validA.count)
        }
        if a.contains(where: { $0.isNaN }) || b.contains(where: { $0.isNaN }) {
            return .nan
        }
        return pearsonR(a, b, n: a.count)
    }
}

extension Series where T: PandasNumeric {

    public func cov(_ other: Series<T>, skipna: Bool = true) -> Double {
        let (alignedSelf, alignedOther) = align(other)
        let a = alignedSelf.numericValues(skipna: skipna)
        let b = alignedOther.numericValues(skipna: skipna)
        guard a.count == b.count, a.count > 1 else { return .nan }

        let mA = a.reduce(0, +) / Double(a.count)
        let mB = b.reduce(0, +) / Double(b.count)
        var cov: Double = 0
        for i in 0..<a.count {
            cov += (a[i] - mA) * (b[i] - mB)
        }
        return cov / Double(a.count - 1)
    }

    private func numericValues(skipna: Bool) -> [Double] {
        let storage = toAnySeries()
        if skipna {
            return (0..<count).compactMap { i in
                let s = storage.scalar(at: i)
                return s.isMissing ? nil : s.doubleValue
            }
        }
        let all = (0..<count).map { i -> Double? in
            let s = storage.scalar(at: i)
            return s.isMissing ? nil : s.doubleValue
        }
        if all.contains(where: { $0 == nil }) { return [] }
        return all.compactMap { $0 }
    }
}
