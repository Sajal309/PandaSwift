import Foundation

// MARK: - DataFrame.reindex

extension DataFrame {
    public func reindex(labels: [String]? = nil, columns: [String]? = nil, fillValue: PandasScalar? = nil) -> DataFrame {
        var result = self

        if let newLabels = labels {
            var cols: [(String, AnySeries)] = []
            for name in _columnOrder {
                guard let col = _columns[name] else { continue }
                var newScalars: [PandasScalar] = []
                for label in newLabels {
                    if let pos = index.position(for: label) {
                        newScalars.append(col.scalar(at: pos))
                    } else {
                        newScalars.append(fillValue ?? .missing)
                    }
                }
                cols.append((name, AnySeries.fromScalars(newScalars, name: name, dtype: col.dtype)))
            }
            result = DataFrame(cols: cols, index: Index(newLabels))
        }

        if let newColumns = columns {
            var newCols: [(String, AnySeries)] = []
            for colName in newColumns {
                if let col = result._columns[colName] {
                    newCols.append((colName, col))
                } else {
                    let naCol = AnySeries.fromScalars(
                        (0..<result.rowCount).map { _ in fillValue ?? .missing },
                        name: colName
                    )
                    newCols.append((colName, naCol))
                }
            }
            result = DataFrame(cols: newCols, index: result.index)
        }

        return result
    }

    public func reindex_like(_ other: DataFrame) -> DataFrame {
        return reindex(labels: other.index.labels, columns: other.columnNames)
    }

    public func set_axis(labels: [String], axis: Axis = .index) -> DataFrame {
        switch axis {
        case .index:
            precondition(labels.count == rowCount, "Length of new labels (\(labels.count)) must match number of rows (\(rowCount))")
            return DataFrame(cols: Array(zip(_columnOrder, _columnOrder.compactMap { _columns[$0] })), index: Index(labels))

        case .columns:
            precondition(labels.count == colCount, "Length of new labels (\(labels.count)) must match number of columns (\(colCount))")
            var newCols: [(String, AnySeries)] = []
            for (i, name) in _columnOrder.enumerated() {
                newCols.append((labels[i], _columns[name]!))
            }
            return DataFrame(cols: newCols, index: index)
        }
    }
}

// MARK: - Series.reindex

extension Series {
    public func reindex(labels: [String], fillValue: T? = nil) -> Series<T> {
        let allScalars = scalars
        var newScalars: [PandasScalar] = []
        for label in labels {
            if let pos = index.position(for: label) {
                newScalars.append(allScalars[pos])
            } else if let fill = fillValue {
                newScalars.append(scalarFromValue(fill))
            } else {
                newScalars.append(.missing)
            }
        }
        return Series(storage: AnySeries.fromScalars(newScalars, name: name), index: Index(labels))
    }

    public func reindex_like(_ other: Series<T>) -> Series<T> {
        return reindex(labels: other.index.labels)
    }

    public func set_axis(labels: [String]) -> Series<T> {
        precondition(labels.count == count, "Length of new labels (\(labels.count)) must match number of elements (\(count))")
        return Series(storage: toAnySeries(), index: Index(labels))
    }

    private func scalarFromValue(_ value: T) -> PandasScalar {
        if let d = value as? Double { return d.isNaN ? .missing : .float64(d) }
        if let f = value as? Float { return f.isNaN ? .missing : .float32(f) }
        if let i = value as? Int { return .int64(Int64(i)) }
        if let i64 = value as? Int64 { return .int64(i64) }
        if let i32 = value as? Int32 { return .int32(i32) }
        if let b = value as? Bool { return .bool(b) }
        if let s = value as? String { return .string(s) }
        return .string(String(describing: value))
    }
}
