import Foundation

extension DataFrame {

    // MARK: - Enhanced Merge

    public func merge(
        _ right: DataFrame,
        how: JoinType = .inner,
        on: [String]? = nil,
        leftOn: [String]? = nil,
        rightOn: [String]? = nil,
        leftIndex: Bool = false,
        rightIndex: Bool = false,
        suffixes: (String, String) = ("_x", "_y"),
        indicator: Bool = false,
        validate: String? = nil
    ) throws -> DataFrame? {

        let leftKeys: [String]
        let rightKeys: [String]

        if let on = on {
            leftKeys = on
            rightKeys = on
        } else if let lo = leftOn, let ro = rightOn {
            leftKeys = lo
            rightKeys = ro
        } else if let lo = leftOn {
            leftKeys = lo
            rightKeys = lo
        } else if let ro = rightOn {
            leftKeys = ro
            rightKeys = ro
        } else {
            leftKeys = []
            rightKeys = []
        }

        guard leftKeys.count == rightKeys.count else { return nil }

        for key in leftKeys {
            guard _columns[key] != nil else { return nil }
        }
        for key in rightKeys {
            guard right._columns[key] != nil else { return nil }
        }

        let resultKeyNames = leftKeys

        if let v = validate {
            try validateMerge(
                leftKeys: leftKeys,
                rightKeys: rightKeys,
                leftIndex: leftIndex,
                rightIndex: rightIndex,
                right: right,
                validation: v
            )
        }

        var leftGroups: [String: [Int]] = [:]
        var rightGroups: [String: [Int]] = [:]

        for i in 0..<rowCount {
            let k = compositeKey(at: i, keys: leftKeys, useIndex: leftIndex, df: self)
            leftGroups[k, default: []].append(i)
        }
        for i in 0..<right.rowCount {
            let k = compositeKey(at: i, keys: rightKeys, useIndex: rightIndex, df: right)
            rightGroups[k, default: []].append(i)
        }

        let keySet: Set<String>
        switch how {
        case .inner: keySet = Set(leftGroups.keys).intersection(rightGroups.keys)
        case .left: keySet = Set(leftGroups.keys)
        case .right: keySet = Set(rightGroups.keys)
        case .outer: keySet = Set(leftGroups.keys).union(rightGroups.keys)
        }

        let leftCols = _columnOrder.filter { !leftKeys.contains($0) }
        let rightCols = right._columnOrder.filter { !rightKeys.contains($0) }

        var colData: [String: [PandasScalar]] = [:]

        for col in leftCols {
            let name = rightCols.contains(col) ? col + suffixes.0 : col
            colData[name] = []
        }
        for col in rightCols {
            let name = leftCols.contains(col) ? col + suffixes.1 : col
            colData[name] = []
        }
        for key in resultKeyNames {
            if colData[key] == nil { colData[key] = [] }
        }

        var indicatorValues: [String] = []
        if indicator { indicatorValues = [] }

        var orderedKeys: [String]
        switch how {
        case .inner, .left:
            var seen = Set<String>()
            orderedKeys = []
            for i in 0..<rowCount {
                let k = compositeKey(at: i, keys: leftKeys, useIndex: leftIndex, df: self)
                if keySet.contains(k), !seen.contains(k) {
                    seen.insert(k)
                    orderedKeys.append(k)
                }
            }
        case .right:
            var seen = Set<String>()
            orderedKeys = []
            for i in 0..<right.rowCount {
                let k = compositeKey(at: i, keys: rightKeys, useIndex: rightIndex, df: right)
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
                        for (i, key) in resultKeyNames.enumerated() {
                            let rk = i < rightKeys.count ? rightKeys[i] : key
                            colData[key]!.append(right._columns[rk]!.scalar(at: ri))
                        }
                        if indicator { indicatorValues.append("right_only") }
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
                        for key in resultKeyNames {
                            colData[key]!.append(_columns[key]!.scalar(at: li))
                        }
                        if indicator { indicatorValues.append("left_only") }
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
                        for key in resultKeyNames {
                            colData[key]!.append(_columns[key]!.scalar(at: li))
                        }
                        if indicator { indicatorValues.append("both") }
                    }
                }
            }
        }

        var allColumns = Array(colData.keys)
        allColumns.sort { a, b in
            let aIsKey = resultKeyNames.contains(a)
            let bIsKey = resultKeyNames.contains(b)
            if aIsKey != bIsKey { return aIsKey }
            if aIsKey {
                let ai = resultKeyNames.firstIndex(of: a)!
                let bi = resultKeyNames.firstIndex(of: b)!
                return ai < bi
            }
            return a < b
        }

        var cols: [(String, AnySeries)] = []
        for col in allColumns {
            let values = colData[col]!
            if !values.isEmpty {
                cols.append((col, AnySeries.fromScalars(values, name: col)))
            }
        }
        if indicator {
            cols.append(("_merge", AnySeries.string(indicatorValues, name: "_merge")))
        }
        return DataFrame(cols: cols)
    }

    // MARK: - Merge AsOf

    public func merge_asof(
        _ right: DataFrame,
        on: String,
        by: [String]? = nil,
        direction: String = "backward",
        suffixes: (String, String) = ("_x", "_y")
    ) -> DataFrame? {
        guard let onCol = _columns[on], let rightOnCol = right._columns[on] else { return nil }

        let byKeys = by ?? []
        for bk in byKeys {
            guard _columns[bk] != nil, right._columns[bk] != nil else { return nil }
        }

        let leftCols = _columnOrder.filter { $0 != on && !byKeys.contains($0) }
        let rightCols = right._columnOrder.filter { $0 != on && !byKeys.contains($0) }

        var colData: [String: [PandasScalar]] = [:]

        for col in leftCols {
            let name = rightCols.contains(col) ? col + suffixes.0 : col
            colData[name] = []
        }
        for col in rightCols {
            let name = leftCols.contains(col) ? col + suffixes.1 : col
            colData[name] = []
        }
        colData[on] = []
        for bk in byKeys { colData[bk] = [] }

        for li in 0..<rowCount {
            let leftOnVal = onCol.scalar(at: li)
            let candidateRightRows: [Int]

            if byKeys.isEmpty {
                candidateRightRows = Array(0..<right.rowCount)
            } else {
                let byComposite = byCompositeKey(at: li, keys: byKeys, df: self)
                candidateRightRows = (0..<right.rowCount).filter { ri in
                    byCompositeKey(at: ri, keys: byKeys, df: right) == byComposite
                }
            }

            var bestRi: Int? = nil
            var bestDiff: Double = .infinity

            let leftDouble = leftOnVal.doubleValue ?? Double(leftOnVal.description) ?? 0

            for ri in candidateRightRows {
                let rightOnVal = rightOnCol.scalar(at: ri)
                let rightDouble = rightOnVal.doubleValue ?? Double(rightOnVal.description) ?? 0

                switch direction {
                case "backward":
                    if rightDouble <= leftDouble {
                        let diff = leftDouble - rightDouble
                        if diff < bestDiff {
                            bestDiff = diff
                            bestRi = ri
                        }
                    }
                case "forward":
                    if rightDouble >= leftDouble {
                        let diff = rightDouble - leftDouble
                        if diff < bestDiff {
                            bestDiff = diff
                            bestRi = ri
                        }
                    }
                case "nearest":
                    let diff = abs(leftDouble - rightDouble)
                    if diff < bestDiff || (diff == bestDiff && rightDouble <= leftDouble) {
                        bestDiff = diff
                        bestRi = ri
                    }
                default:
                    if rightDouble <= leftDouble {
                        let diff = leftDouble - rightDouble
                        if diff < bestDiff {
                            bestDiff = diff
                            bestRi = ri
                        }
                    }
                }
            }

            if let ri = bestRi {
                for col in leftCols {
                    let name = rightCols.contains(col) ? col + suffixes.0 : col
                    colData[name]!.append(_columns[col]!.scalar(at: li))
                }
                for col in rightCols {
                    let name = leftCols.contains(col) ? col + suffixes.1 : col
                    colData[name]!.append(right._columns[col]!.scalar(at: ri))
                }
                colData[on]!.append(leftOnVal)
                for bk in byKeys { colData[bk]!.append(_columns[bk]!.scalar(at: li)) }
            } else {
                for col in leftCols {
                    let name = rightCols.contains(col) ? col + suffixes.0 : col
                    colData[name]!.append(_columns[col]!.scalar(at: li))
                }
                for col in rightCols {
                    let name = leftCols.contains(col) ? col + suffixes.1 : col
                    colData[name]!.append(.missing)
                }
                colData[on]!.append(leftOnVal)
                for bk in byKeys { colData[bk]!.append(_columns[bk]!.scalar(at: li)) }
            }
        }

        let keyCols: Set<String> = [[on], byKeys].flatMap { $0 }.asSet()
        var allCols = Array(colData.keys)
        allCols.sort { a, b in
            let aK = keyCols.contains(a)
            let bK = keyCols.contains(b)
            if aK != bK { return aK }
            if a == on { return true }
            if b == on { return false }
            return a < b
        }

        var cols: [(String, AnySeries)] = []
        for col in allCols {
            let values = colData[col]!
            if !values.isEmpty {
                cols.append((col, AnySeries.fromScalars(values, name: col)))
            }
        }
        return DataFrame(cols: cols)
    }

    // MARK: - Merge Ordered

    public func merge_ordered(
        _ right: DataFrame,
        on: String,
        how: JoinType = .outer,
        suffixes: (String, String) = ("_x", "_y"),
        fillMethod: String? = nil
    ) -> DataFrame? {
        guard let merged = (try? merge(right, how: how, on: [on], suffixes: suffixes)).flatMap({ $0 }) else { return nil }
        var result = merged

        guard let keyCol = result._columns[on] else { return result }

        let n = result.rowCount

        var indexed: [(key: Double, idx: Int)] = []
        for i in 0..<n {
            let s = keyCol.scalar(at: i)
            let v = s.doubleValue ?? 0
            indexed.append((v, i))
        }

        indexed.sort { $0.key < $1.key }
        let sortedPositions = indexed.map { $0.idx }

        var sortedCols: [(String, AnySeries)] = []
        for name in result._columnOrder {
            if let col = result._columns[name] {
                sortedCols.append((name, col.take(sortedPositions)))
            }
        }
        result = DataFrame(cols: sortedCols)

        if fillMethod == "ffill" {
            var filledCols: [(String, AnySeries)] = []
            for name in result._columnOrder {
                guard let col = result._columns[name] else { continue }
                var scalars = (0..<result.rowCount).map { col.scalar(at: $0) }
                var lastValid: PandasScalar? = nil
                for i in 0..<scalars.count {
                    if !scalars[i].isMissing {
                        lastValid = scalars[i]
                    } else if let lv = lastValid {
                        scalars[i] = lv
                    }
                }
                filledCols.append((name, AnySeries.fromScalars(scalars, name: name, dtype: col.dtype)))
            }
            result = DataFrame(cols: filledCols)
        }

        return result
    }
}

// MARK: - Private Helpers

private func compositeKey(at row: Int, keys: [String], useIndex: Bool, df: DataFrame) -> String {
    var parts: [String] = []
    if useIndex {
        let label = df.index.label(at: row)
        parts.append("I:\(label)")
    }
    for key in keys {
        guard let col = df._columns[key] else {
            parts.append("NA")
            continue
        }
        let s = col.scalar(at: row)
        parts.append(scalarToKeyPart(s))
    }
    return parts.joined(separator: "\0")
}

private func byCompositeKey(at row: Int, keys: [String], df: DataFrame) -> String {
    guard !keys.isEmpty else { return "" }
    return compositeKey(at: row, keys: keys, useIndex: false, df: df)
}

private func scalarToKeyPart(_ s: PandasScalar) -> String {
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

private extension DataFrame {
    func validateMerge(
        leftKeys: [String],
        rightKeys: [String],
        leftIndex: Bool,
        rightIndex: Bool,
        right: DataFrame,
        validation: String
    ) throws {
        var leftSeen = Set<String>()
        var rightSeen = Set<String>()

        for i in 0..<rowCount {
            let k = compositeKey(at: i, keys: leftKeys, useIndex: leftIndex, df: self)
            if leftSeen.contains(k) {
                if validation == "one_to_one" || validation == "one_to_many" {
                    throw PandaSwiftError.invalidOperation(
                        "Merge keys are not unique in left dataset; not a \(validation) merge"
                    )
                }
            }
            leftSeen.insert(k)
        }

        for i in 0..<right.rowCount {
            let k = compositeKey(at: i, keys: rightKeys, useIndex: rightIndex, df: right)
            if rightSeen.contains(k) {
                if validation == "one_to_one" || validation == "many_to_one" {
                    throw PandaSwiftError.invalidOperation(
                        "Merge keys are not unique in right dataset; not a \(validation) merge"
                    )
                }
            }
            rightSeen.insert(k)
        }
    }
}

private extension Array where Element: Hashable {
    func asSet() -> Set<Element> { Set(self) }
}
