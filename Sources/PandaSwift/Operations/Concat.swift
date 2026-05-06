import Foundation

public enum ConcatAxis {
    case rows
    case columns
}

extension DataFrame {

    public static func concat(_ dfs: [DataFrame], axis: ConcatAxis = .rows, ignoreIndex: Bool = false) -> DataFrame {
        switch axis {
        case .rows:
            return concatRows(dfs, ignoreIndex: ignoreIndex)
        case .columns:
            return concatColumns(dfs)
        }
    }

    private static func concatRows(_ dfs: [DataFrame], ignoreIndex: Bool) -> DataFrame {
        guard !dfs.isEmpty else { return DataFrame() }
        if dfs.count == 1 { return ignoreIndex ? withRangeIndex(dfs[0]) : dfs[0] }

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
                if let col = df[name] {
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

    private static func withRangeIndex(_ df: DataFrame) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in df._columnOrder {
            if let col = df[name] { cols.append((name, col)) }
        }
        return DataFrame(cols: cols, index: Index(count: df.rowCount))
    }

    private static func concatColumns(_ dfs: [DataFrame]) -> DataFrame {
        guard !dfs.isEmpty else { return DataFrame() }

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
                if let col = df[name] {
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
}
