import Foundation

private func alignedBinaryOp<T: PandasType>(_ lhs: Series<T>, _ rhs: Series<T>, _ compute: (T, T) -> T, missing val: T) -> Series<T> {
    let (alignedLeft, alignedRight) = lhs.align(rhs, join: .outer)
    var result: [PandasScalar] = []
    var resultIndex: [String] = []
    for i in 0..<alignedLeft.count {
        let ls = alignedLeft.toAnySeries().scalar(at: i)
        let rs = alignedRight.toAnySeries().scalar(at: i)
        if ls.isMissing || rs.isMissing {
            result.append(.missing)
        } else if let lv = extractScalar(ls, as: T.self), let rv = extractScalar(rs, as: T.self) {
            result.append(scalarFrom(compute(lv, rv)))
        } else {
            result.append(.missing)
        }
        resultIndex.append(alignedLeft.index.label(at: i))
    }
    return Series(storage: AnySeries.fromScalars(result, name: lhs.name), index: Index(resultIndex))
}

private func extractScalar<T>(_ s: PandasScalar, as type: T.Type) -> T? {
    switch s {
    case .int64(let v): return v as? T ?? Int(v) as? T
    case .int32(let v): return v as? T ?? Int(v) as? T
    case .float64(let v): return v as? T ?? Double(v) as? T
    case .float32(let v): return v as? T ?? Double(v) as? T
    case .bool(let v): return v as? T
    case .string(let v): return v as? T
    default: return nil
    }
}

private func scalarFrom<T>(_ value: T) -> PandasScalar {
    if let d = value as? Double { return .float64(d) }
    if let f = value as? Float { return .float32(f) }
    if let i = value as? Int { return .int64(Int64(i)) }
    if let i64 = value as? Int64 { return .int64(i64) }
    if let i32 = value as? Int32 { return .int32(i32) }
    if let b = value as? Bool { return .bool(b) }
    if let s = value as? String { return .string(s) }
    return .string(String(describing: value))
}

extension Series where T: Numeric {

    public static func + (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = extractScalar(s, as: T.self) else { return .missing }
                return scalarFrom(v + rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public static func - (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = extractScalar(s, as: T.self) else { return .missing }
                return scalarFrom(v - rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public static func * (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = extractScalar(s, as: T.self) else { return .missing }
                return scalarFrom(v * rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public static func + (lhs: Series<T>, rhs: Series<T>) -> Series<T> {
        return alignedBinaryOp(lhs, rhs, +, missing: T.zero)
    }

    public static func - (lhs: Series<T>, rhs: Series<T>) -> Series<T> {
        return alignedBinaryOp(lhs, rhs, -, missing: T.zero)
    }

    public static func * (lhs: Series<T>, rhs: Series<T>) -> Series<T> {
        return alignedBinaryOp(lhs, rhs, *, missing: T.zero)
    }

    public func sum(skipna: Bool = true) -> T {
        var total = T.zero
        let storage = toAnySeries()
        var hasMissing = false
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                hasMissing = true
                if !skipna { return T.zero }
                continue
            }
            guard let v = extractScalar(s, as: T.self) else {
                if !skipna { return T.zero }
                continue
            }
            total = total + v
        }
        return total
    }
}

extension Series where T == Double {
    public static func + (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = s.doubleValue else { return .missing }
                return .float64(v + rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public static func * (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = s.doubleValue else { return .missing }
                return .float64(v * rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public func sum(skipna: Bool = true) -> Double {
        var total: Double = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            total += v
        }
        return total
    }

    public func mean(skipna: Bool = true) -> Double {
        var total: Double = 0
        var n = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            total += v; n += 1
        }
        return n > 0 ? total / Double(n) : .nan
    }

    public func std(ddof: Int = 1, skipna: Bool = true) -> Double {
        let m = mean(skipna: skipna)
        if m.isNaN { return .nan }
        var ssq: Double = 0
        var n = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            ssq += pow(v - m, 2); n += 1
        }
        return n > ddof ? sqrt(ssq / Double(n - ddof)) : .nan
    }
}

extension Series where T == Float {
    public static func + (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = s.doubleValue else { return .missing }
                return .float32(Float(v) + rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public static func * (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = s.doubleValue else { return .missing }
                return .float32(Float(v) * rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public func sum(skipna: Bool = true) -> Float {
        var total: Float = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            total += Float(v)
        }
        return total
    }

    public func mean(skipna: Bool = true) -> Float {
        var total: Float = 0
        var n = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            total += Float(v); n += 1
        }
        return n > 0 ? total / Float(n) : .nan
    }

    public func std(ddof: Int = 1, skipna: Bool = true) -> Float {
        let m = mean(skipna: skipna)
        if m.isNaN { return .nan }
        var ssq: Float = 0
        var n = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            ssq += pow(Float(v) - m, 2); n += 1
        }
        return n > ddof ? sqrt(ssq / Float(n - ddof)) : .nan
    }
}

extension Series where T: BinaryInteger {
    public static func / (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = extractScalar(s, as: T.self) else { return .missing }
                return scalarFrom(v / rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public static func / (lhs: Series<T>, rhs: Series<T>) -> Series<T> {
        alignedBinaryOp(lhs, rhs, /, missing: T.zero)
    }
}

extension Series where T: FloatingPoint {
    public static func / (lhs: Series<T>, rhs: T) -> Series<T> {
        Series(storage: AnySeries.fromScalars(
            (0..<lhs.count).map { i in
                let s = lhs.toAnySeries().scalar(at: i)
                if s.isMissing { return .missing }
                guard let v = extractScalar(s, as: T.self) else { return .missing }
                return scalarFrom(v / rhs)
            },
            name: lhs.name
        ), index: lhs.index)
    }

    public static func / (lhs: Series<T>, rhs: Series<T>) -> Series<T> {
        alignedBinaryOp(lhs, rhs, /, missing: T.zero)
    }
}

extension Series where T: PandasNumeric {

    public func mean(skipna: Bool = true) -> Double {
        var total: Double = 0
        var n = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            total += v; n += 1
        }
        return n > 0 ? total / Double(n) : .nan
    }

    public func std(ddof: Int = 1, skipna: Bool = true) -> Double {
        let m = mean(skipna: skipna)
        if m.isNaN { return .nan }
        var ssq: Double = 0
        var n = 0
        let storage = toAnySeries()
        for i in 0..<count {
            let s = storage.scalar(at: i)
            if s.isMissing {
                if !skipna { return .nan }
                continue
            }
            guard let v = s.doubleValue else {
                if !skipna { return .nan }
                continue
            }
            ssq += pow(v - m, 2); n += 1
        }
        return n > ddof ? sqrt(ssq / Double(n - ddof)) : .nan
    }

    public func median(skipna: Bool = true) -> Double {
        let storage = toAnySeries()
        if !skipna {
            for i in 0..<count {
                if storage.scalar(at: i).isMissing { return .nan }
            }
        }
        let sorted = (0..<count).compactMap { i -> Double? in
            let s = storage.scalar(at: i)
            return s.isMissing ? nil : s.doubleValue
        }.sorted()
        guard !sorted.isEmpty else { return .nan }
        let mid = sorted.count / 2
        if sorted.count % 2 == 0 {
            return (sorted[mid - 1] + sorted[mid]) / 2.0
        }
        return sorted[mid]
    }

    public func describe(skipna: Bool = true) -> DataFrame {
        let m = mean(skipna: skipna)
        let s = std(skipna: skipna)
        let storage = toAnySeries()
        let sortedVals: [Double]
        if skipna {
            sortedVals = (0..<count).compactMap { i -> Double? in
                let sc = storage.scalar(at: i)
                return sc.isMissing ? nil : sc.doubleValue
            }.sorted()
        } else {
            if (0..<count).contains(where: { storage.scalar(at: $0).isMissing }) {
                sortedVals = []
            } else {
                sortedVals = (0..<count).map { i in storage.scalar(at: i).doubleValue ?? .nan }.sorted()
            }
        }
        let c = Double(sortedVals.count)

        func percentile(_ sorted: [Double], p: Double) -> Double {
            guard !sorted.isEmpty else { return .nan }
            let n = Double(sorted.count - 1)
            let idx = p * n
            let lo = Int(floor(idx))
            let hi = Int(ceil(idx))
            if lo == hi { return sorted[Swift.min(lo, sorted.count - 1)] }
            let frac = idx - Double(lo)
            return sorted[Swift.min(lo, sorted.count - 1)] + (sorted[Swift.min(hi, sorted.count - 1)] - sorted[Swift.min(lo, sorted.count - 1)]) * frac
        }

        let stats: [String: AnySeries] = [
            "count": AnySeries.float([c]),
            "mean": AnySeries.float([m]),
            "std": AnySeries.float([s]),
            "min": AnySeries.float([sortedVals.first ?? .nan]),
            "25%": AnySeries.float([percentile(sortedVals, p: 0.25)]),
            "50%": AnySeries.float([median(skipna: skipna)]),
            "75%": AnySeries.float([percentile(sortedVals, p: 0.75)]),
            "max": AnySeries.float([sortedVals.last ?? .nan]),
        ]
        return DataFrame(stats, index: Index([name ?? "value"]))
    }
}
