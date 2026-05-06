import Foundation

extension DataFrame {

    public static func concat(
        _ dfs: [DataFrame],
        axis: ConcatAxis = .rows,
        join: String = "outer",
        ignoreIndex: Bool = false,
        keys: [String]? = nil,
        names: [String]? = nil,
        verifyIntegrity: Bool = false
    ) throws -> DataFrame {
        guard !dfs.isEmpty else { return DataFrame() }

        let processed: [DataFrame]
        switch axis {
        case .rows:
            processed = resolveJoinRows(dfs, join: join)
        case .columns:
            processed = resolveJoinColumns(dfs, join: join)
        }

        var result: DataFrame
        switch axis {
        case .rows:
            result = buildConcatRows(processed, ignoreIndex: ignoreIndex)
        case .columns:
            result = buildConcatColumns(processed)
        }

        if let keys = keys {
            result = applyKeys(result, keys: keys, axis: axis)
        }

        if verifyIntegrity {
            try checkDuplicateIndex(result)
        }

        return result
    }

    // MARK: - Join resolution

    private static func resolveJoinRows(_ dfs: [DataFrame], join: String) -> [DataFrame] {
        if join == "inner" {
            var columnIntersection = Set(dfs[0]._columnOrder)
            for df in dfs.dropFirst() {
                columnIntersection.formIntersection(df._columnOrder)
            }
            let keepCols = dfs[0]._columnOrder.filter { columnIntersection.contains($0) }
            return dfs.map { df in
                var cols: [(String, AnySeries)] = []
                for name in keepCols {
                    if let col = df._columns[name] {
                        cols.append((name, col))
                    }
                }
                return DataFrame(cols: cols, index: df.index)
            }
        }
        return dfs
    }

    private static func resolveJoinColumns(_ dfs: [DataFrame], join: String) -> [DataFrame] {
        if join == "inner" {
            var labelIntersection = Set(dfs[0].index.labels)
            for df in dfs.dropFirst() {
                labelIntersection.formIntersection(df.index.labels)
            }
            let keepLabels = labelIntersection.sorted()
            return dfs.map { df in
                var indices: [Int] = []
                for label in keepLabels {
                    if let pos = df.index.position(for: label) {
                        indices.append(pos)
                    }
                }
                var cols: [(String, AnySeries)] = []
                for name in df._columnOrder {
                    if let col = df._columns[name] {
                        cols.append((name, col.take(indices)))
                    }
                }
                return DataFrame(cols: cols, index: Index(keepLabels))
            }
        }
        return dfs
    }

    // MARK: - Build result

    private static func buildConcatRows(_ dfs: [DataFrame], ignoreIndex: Bool) -> DataFrame {
        if dfs.count == 1 {
            let single = dfs[0]
            if ignoreIndex {
                return buildWithRangeIndex(single)
            }
            return single
        }

        var allNames = Set<String>()
        for df in dfs { allNames.formUnion(df._columnOrder) }
        let ordered = dfs[0]._columnOrder.filter { allNames.contains($0) }
            + allNames.subtracting(dfs[0]._columnOrder).sorted()

        var rawScalars: [String: [PandasScalar]] = [:]
        var newIndexLabels: [String] = []

        for name in ordered { rawScalars[name] = [] }

        for df in dfs {
            if ignoreIndex {
                for _ in 0..<df.rowCount {
                    newIndexLabels.append(String(newIndexLabels.count))
                }
            } else {
                for i in 0..<df.rowCount {
                    newIndexLabels.append(df.index.label(at: i))
                }
            }
            for name in ordered {
                if let col = df._columns[name] {
                    for i in 0..<df.rowCount {
                        rawScalars[name]!.append(col.scalar(at: i))
                    }
                } else {
                    for _ in 0..<df.rowCount {
                        rawScalars[name]!.append(.missing)
                    }
                }
            }
        }

        var cols: [(String, AnySeries)] = []
        for name in ordered {
            cols.append((name, AnySeries.fromScalars(rawScalars[name]!)))
        }
        return DataFrame(cols: cols, index: Index(newIndexLabels))
    }

    private static func buildWithRangeIndex(_ df: DataFrame) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in df._columnOrder {
            if let col = df._columns[name] { cols.append((name, col)) }
        }
        return DataFrame(cols: cols, index: Index(count: df.rowCount))
    }

    private static func buildConcatColumns(_ dfs: [DataFrame]) -> DataFrame {
        var allLabels: [String] = []
        var seen = Set<String>()
        for df in dfs {
            for i in 0..<df.rowCount {
                let label = df.index.label(at: i)
                if !seen.contains(label) { allLabels.append(label); seen.insert(label) }
            }
        }

        var cols: [(String, AnySeries)] = []
        var seenNames = Set<String>()

        for df in dfs {
            for name in df._columnOrder {
                var uniqueName = name
                var counter = 1
                while seenNames.contains(uniqueName) {
                    uniqueName = "\(name)_\(counter)"
                    counter += 1
                }
                seenNames.insert(uniqueName)

                var scalars: [PandasScalar] = []
                if let col = df._columns[name] {
                    for label in allLabels {
                        if let pos = df.index.position(for: label) {
                            scalars.append(col.scalar(at: pos))
                        } else {
                            scalars.append(.missing)
                        }
                    }
                } else {
                    for _ in allLabels {
                        scalars.append(.missing)
                    }
                }
                cols.append((uniqueName, AnySeries.fromScalars(scalars)))
            }
        }
        return DataFrame(cols: cols, index: Index(allLabels))
    }

    // MARK: - Keys

    private static func applyKeys(_ df: DataFrame, keys: [String], axis: ConcatAxis) -> DataFrame {
        switch axis {
        case .rows:
            return applyRowKeys(df, keys: keys)
        case .columns:
            return applyColumnKeys(df, keys: keys)
        }
    }

    private static func applyRowKeys(_ df: DataFrame, keys: [String]) -> DataFrame {
        guard !keys.isEmpty else { return df }

        let keySeparator = "_"
        let segmentSize = df.rowCount / Swift.max(keys.count, 1)
        var lower = 0
        var newLabels: [String] = []

        for key in keys {
            let upper = Swift.min(lower + segmentSize, df.rowCount)
            for i in lower..<upper {
                let origLabel = df.index.label(at: i)
                newLabels.append("\(key)\(keySeparator)\(origLabel)")
            }
            lower = upper
        }
        for i in lower..<df.rowCount {
            newLabels.append(df.index.label(at: i))
        }

        var cols: [(String, AnySeries)] = []
        for name in df._columnOrder {
            if let col = df._columns[name] {
                cols.append((name, col))
            }
        }
        return DataFrame(cols: cols, index: Index(newLabels))
    }

    private static func applyColumnKeys(_ df: DataFrame, keys: [String]) -> DataFrame {
        guard !keys.isEmpty else { return df }

        var cols: [(String, AnySeries)] = []
        let segmentSize = df.colCount / Swift.max(keys.count, 1)
        let names = df._columnOrder

        for (i, name) in names.enumerated() {
            let keyIndex = Swift.min(i / segmentSize, keys.count - 1)
            let prefixedName = "\(keys[keyIndex])_\(name)"
            if let col = df._columns[name] {
                cols.append((prefixedName, col))
            }
        }

        return DataFrame(cols: cols, index: df.index)
    }

    // MARK: - Verify integrity

    private static func checkDuplicateIndex(_ df: DataFrame) throws {
        var seen = Set<String>()
        for label in df.index.labels {
            if seen.contains(label) {
                throw PandaSwiftError.invalidOperation(
                    "Index has duplicate keys: '\(label)' appears more than once. Use verifyIntegrity: false to allow duplicates."
                )
            }
            seen.insert(label)
        }
    }
}
