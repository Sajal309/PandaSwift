import Foundation

extension Series where T: PandasNumeric {

    public func skew(skipna: Bool = true) -> Double {
        let vals = numericValues(skipna: skipna)
        guard vals.count >= 3 else { return .nan }
        let m = vals.reduce(0, +) / Double(vals.count)
        let n = Double(vals.count)
        var m2: Double = 0, m3: Double = 0
        for v in vals {
            let d = v - m
            m2 += d * d
            m3 += d * d * d
        }
        let variance = m2 / (n - 1)
        if variance == 0 { return 0 }
        let s3 = sqrt(variance) * variance
        return (n / ((n - 1) * (n - 2))) * (m3 / s3)
    }

    public func kurtosis(skipna: Bool = true) -> Double {
        let vals = numericValues(skipna: skipna)
        guard vals.count >= 4 else { return .nan }
        let m = vals.reduce(0, +) / Double(vals.count)
        let n = Double(vals.count)
        var m2: Double = 0, m4: Double = 0
        for v in vals {
            let d = v - m
            let d2 = d * d
            m2 += d2
            m4 += d2 * d2
        }
        let sampleVar = m2 / (n - 1)
        if sampleVar == 0 { return -3 }
        let k = (n * (n + 1) * m4) / ((n - 1) * (n - 2) * (n - 3) * sampleVar * sampleVar)
        let adj = (3 * (n - 1) * (n - 1)) / ((n - 2) * (n - 3))
        return k - adj
    }

    public func quantile(q: Double) -> Double {
        let vals = numericValues(skipna: true).sorted()
        guard !vals.isEmpty, q >= 0, q <= 1 else { return .nan }
        let n = Double(vals.count - 1)
        let idx = q * n
        let lo = Int(floor(idx))
        let hi = Int(ceil(idx))
        if lo == hi { return vals[Swift.min(lo, vals.count - 1)] }
        let frac = idx - Double(lo)
        return vals[Swift.min(lo, vals.count - 1)] + (vals[Swift.min(hi, vals.count - 1)] - vals[Swift.min(lo, vals.count - 1)]) * frac
    }

    public func autocorr(lag: Int = 1, skipna: Bool = true) -> Double {
        let vals = numericValues(skipna: skipna)
        guard vals.count > lag, lag >= 0 else { return .nan }
        let n = Double(vals.count)
        let m = vals.reduce(0, +) / n
        var c0: Double = 0
        for v in vals { let d = v - m; c0 += d * d }
        if c0 == 0 { return .nan }
        var ck: Double = 0
        for i in 0..<(vals.count - lag) {
            ck += (vals[i] - m) * (vals[i + lag] - m)
        }
        return ck / c0
    }

    public func round(decimals: Int = 0) -> Series<Double> {
        let factor = pow(10.0, Double(decimals))
        let storage = toAnySeries()
        let result: [PandasScalar] = (0..<count).map { i in
            let s = storage.scalar(at: i)
            if s.isMissing { return .missing }
            guard let v = s.doubleValue else { return .missing }
            return .float64((v * factor).rounded() / factor)
        }
        return Series<Double>(storage: AnySeries.fromScalars(result, name: name), index: index)
    }

    public func clip(lower: Double? = nil, upper: Double? = nil) -> Series<T> {
        let storage = toAnySeries()
        let result: [PandasScalar] = (0..<count).map { i in
            let s = storage.scalar(at: i)
            if s.isMissing { return .missing }
            guard var v = s.doubleValue else { return .missing }
            if let lo = lower { v = Swift.max(v, lo) }
            if let hi = upper { v = Swift.min(v, hi) }
            if let _ = s.intValue {
                return .float64(v)
            }
            return .float64(v)
        }
        return Series<T>(storage: AnySeries.fromScalars(result, name: name), index: index)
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

extension Series where T: PandasType {

    public func mode() -> [T] {
        let scalars = toAnySeries().toValues()
        let valid = scalars.filter { !$0.isMissing }
        var freq: [String: (Int, PandasScalar)] = [:]
        for s in valid {
            let key = s.description
            if let existing = freq[key] {
                freq[key] = (existing.0 + 1, existing.1)
            } else {
                freq[key] = (1, s)
            }
        }
        guard let maxCount = freq.values.map({ $0.0 }).max(), maxCount > 0 else {
            return []
        }
        let modeScalars = freq.values.filter { $0.0 == maxCount }.map { $0.1 }
        return modeScalars.compactMap { s in
            convertScalar(s, to: T.self)
        }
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
}

extension DataFrame {

    public func skew(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let vals = columnDoubleValues(col, skipna: skipna)
                let sk = computeSkew(vals)
                cols.append((name, AnySeries.float([sk], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["skew"]))
    }

    public func kurtosis(numericOnly: Bool = true, skipna: Bool = true) -> DataFrame? {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            if numericOnly && !col.dtype.isNumeric { continue }
            if col.dtype.isNumeric {
                let vals = columnDoubleValues(col, skipna: skipna)
                let ku = computeKurtosis(vals)
                cols.append((name, AnySeries.float([ku], name: col.name)))
            }
        }
        guard !cols.isEmpty else { return nil }
        return DataFrame(cols: cols, index: Index(["kurtosis"]))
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

    private func computeSkew(_ vals: [Double]) -> Double {
        guard vals.count >= 3 else { return .nan }
        let m = vals.reduce(0, +) / Double(vals.count)
        let n = Double(vals.count)
        var m2: Double = 0, m3: Double = 0
        for v in vals {
            let d = v - m
            m2 += d * d
            m3 += d * d * d
        }
        let variance = m2 / (n - 1)
        if variance == 0 { return 0 }
        let s3 = sqrt(variance) * variance
        return (n / ((n - 1) * (n - 2))) * (m3 / s3)
    }

    private func computeKurtosis(_ vals: [Double]) -> Double {
        guard vals.count >= 4 else { return .nan }
        let m = vals.reduce(0, +) / Double(vals.count)
        let n = Double(vals.count)
        var m2: Double = 0, m4: Double = 0
        for v in vals {
            let d = v - m
            let d2 = d * d
            m2 += d2
            m4 += d2 * d2
        }
        let sampleVar = m2 / (n - 1)
        if sampleVar == 0 { return -3 }
        let k = (n * (n + 1) * m4) / ((n - 1) * (n - 2) * (n - 3) * sampleVar * sampleVar)
        let adj = (3 * (n - 1) * (n - 1)) / ((n - 2) * (n - 3))
        return k - adj
    }
}
