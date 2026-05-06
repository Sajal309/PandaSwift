import Foundation

extension DataFrame {

    // MARK: - melt

    public func melt(
        idVars: [String]? = nil,
        valueVars: [String]? = nil,
        varName: String = "variable",
        valueName: String = "value"
    ) -> DataFrame {
        let ids = idVars ?? []
        let vals = valueVars ?? _columnOrder.filter { !ids.contains($0) }

        guard !vals.isEmpty else {
            var cols: [(String, AnySeries)] = []
            for name in ids {
                if let col = _columns[name] {
                    cols.append((name, col))
                }
            }
            return DataFrame(cols: cols, index: index)
        }

        guard rowCount > 0 else {
            var colDefs: [(String, AnySeries)] = []
            for name in ids {
                colDefs.append((name, AnySeries.fromScalars([], name: name)))
            }
            colDefs.append((varName, AnySeries.string([], name: varName)))
            colDefs.append((valueName, AnySeries.fromScalars([], name: valueName)))
            return DataFrame(cols: colDefs)
        }

        let nValues = vals.count
        let resultRows = rowCount * nValues

        var colDefs: [(String, AnySeries)] = []

        for idName in ids {
            guard let idCol = _columns[idName] else { continue }
            var repeated: [PandasScalar] = []
            repeated.reserveCapacity(resultRows)
            for i in 0..<rowCount {
                let s = idCol.scalar(at: i)
                for _ in 0..<nValues {
                    repeated.append(s)
                }
            }
            colDefs.append((idName, AnySeries.fromScalars(repeated, name: idName, dtype: idCol.dtype)))
        }

        var variableScalars: [PandasScalar] = []
        variableScalars.reserveCapacity(resultRows)
        for _ in 0..<rowCount {
            for vn in vals {
                variableScalars.append(.string(vn))
            }
        }
        colDefs.append((varName, AnySeries.fromScalars(variableScalars, name: varName)))

        var valueScalars: [PandasScalar] = []
        valueScalars.reserveCapacity(resultRows)
        for vn in vals {
            guard let valCol = _columns[vn] else {
                for _ in 0..<rowCount {
                    valueScalars.append(.missing)
                }
                continue
            }
            for i in 0..<rowCount {
                valueScalars.append(valCol.scalar(at: i))
            }
        }
        colDefs.append((valueName, AnySeries.fromScalars(valueScalars, name: valueName)))

        let newLabels: [String] = (0..<resultRows).map { String($0) }
        return DataFrame(cols: colDefs, index: Index(newLabels))
    }

    // MARK: - stack

    public func stack() -> DataFrame {
        guard rowCount > 0, colCount > 0 else { return DataFrame() }

        let resultRows = rowCount * colCount
        var variableScalars: [PandasScalar] = []
        var valueScalars: [PandasScalar] = []
        var newLabels: [String] = []

        variableScalars.reserveCapacity(resultRows)
        valueScalars.reserveCapacity(resultRows)
        newLabels.reserveCapacity(resultRows)

        for i in 0..<rowCount {
            let origLabel = index.label(at: i)
            for name in _columnOrder {
                guard let col = _columns[name] else { continue }
                newLabels.append(origLabel)
                variableScalars.append(.string(name))
                valueScalars.append(col.scalar(at: i))
            }
        }

        let varCol = AnySeries.fromScalars(variableScalars, name: "variable")
        let valCol = AnySeries.fromScalars(valueScalars, name: "value")
        return DataFrame(cols: [("variable", varCol), ("value", valCol)], index: Index(newLabels))
    }

    // MARK: - unstack

    public func unstack() -> DataFrame? {
        guard rowCount > 0, colCount > 0 else { return nil }

        if _columnOrder.contains("variable") && _columnOrder.contains("value") {
            return unstackWithVariableColumn()
        }

        return unstackWideDirect()
    }

    private func unstackWithVariableColumn() -> DataFrame? {
        guard let varCol = _columns["variable"],
              let valCol = _columns["value"] else { return nil }

        let idCols = _columnOrder.filter { $0 != "variable" && $0 != "value" }

        var grouped: [String: [String: PandasScalar]] = [:]
        var idSet = Set<String>()
        var varSet = Set<String>()

        for i in 0..<rowCount {
            let idKey = idCols.map { name -> String in
                guard let col = _columns[name] else { return "NA" }
                return col.scalar(at: i).description
            }.joined(separator: "\0")
            let varValue = varCol.scalar(at: i).description
            let val = valCol.scalar(at: i)

            idSet.insert(idKey)
            varSet.insert(varValue)
            grouped[idKey, default: [:]][varValue] = val
        }

        let sortedIds = idSet.sorted()
        let sortedVars = varSet.sorted()

        var cols: [(String, AnySeries)] = []

        for (idx, idName) in idCols.enumerated() {
            var idScalars: [PandasScalar] = []
            for key in sortedIds {
                let keyParts = key.components(separatedBy: "\0")
                let label = idx < keyParts.count ? keyParts[idx] : "NA"
                idScalars.append(.string(label))
            }
            cols.append((idName, AnySeries.fromScalars(idScalars, name: idName)))
        }

        for varName in sortedVars {
            var scalars: [PandasScalar] = []
            for key in sortedIds {
                scalars.append(grouped[key]?[varName] ?? .missing)
            }
            cols.append((varName, AnySeries.fromScalars(scalars, name: varName)))
        }

        return DataFrame(cols: cols)
    }

    private func unstackWideDirect() -> DataFrame? {
        guard colCount >= 2 else { return nil }

        let valueColName = _columnOrder.last!
        guard let valueCol = _columns[valueColName] else { return nil }

        let idCols = _columnOrder.dropLast()

        var grouped: [String: [String: PandasScalar]] = [:]
        var idSet = Set<String>()
        var varSet = Set<String>()

        for i in 0..<rowCount {
            var idKey = ""
            if idCols.isEmpty {
                idKey = index.label(at: i)
            } else {
                idKey = idCols.map { name -> String in
                    guard let col = _columns[name] else { return String(0) }
                    return col.scalar(at: i).description
                }.joined(separator: "\0")
            }

            var scalar = valueCol.scalar(at: i)
            if scalar.isMissing {
                scalar = .string("")
            }

            varSet.insert(valueColName)
            idSet.insert(idKey)
            grouped[idKey, default: [:]][valueColName] = scalar
        }

        let sortedIds = idSet.sorted()
        let sortedVars = varSet.sorted()

        var cols: [(String, AnySeries)] = []

        if !sortedIds.isEmpty, !idCols.isEmpty {
            for (idx, idName) in idCols.enumerated() {
                var idScalars: [PandasScalar] = []
                for key in sortedIds {
                    let keyParts = key.components(separatedBy: "\0")
                    let label = idx < keyParts.count ? keyParts[idx] : "NA"
                    idScalars.append(.string(label))
                }
                cols.append((idName, AnySeries.fromScalars(idScalars, name: idName)))
            }
        } else if !sortedIds.isEmpty && idCols.isEmpty {
            var indexLabels: [String] = []
            for key in sortedIds {
                indexLabels.append(key)
            }
            for varName in sortedVars {
                var scalars: [PandasScalar] = []
                for key in sortedIds {
                    scalars.append(grouped[key]?[varName] ?? .missing)
                }
                cols.append((varName, AnySeries.fromScalars(scalars, name: varName)))
            }
            return DataFrame(cols: cols, index: Index(indexLabels))
        }

        for varName in sortedVars {
            var scalars: [PandasScalar] = []
            for key in sortedIds {
                scalars.append(grouped[key]?[varName] ?? .missing)
            }
            cols.append((varName, AnySeries.fromScalars(scalars, name: varName)))
        }

        return DataFrame(cols: cols)
    }

    // MARK: - explode

    public func explode(_ column: String, separator: String = ",") -> DataFrame {
        guard let col = _columns[column] else {
            return self
        }

        guard rowCount > 0 else { return self }

        let otherCols = _columnOrder.filter { $0 != column }

        var newIndexLabels: [String] = []
        var explodedValues: [PandasScalar] = []
        var otherColData: [String: [PandasScalar]] = [:]
        for name in otherCols {
            otherColData[name] = []
        }

        for i in 0..<rowCount {
            let scalar = col.scalar(at: i)
            let origLabel = index.label(at: i)

            let parts: [String]
            if let str = scalar.stringValue {
                let candidates = str.components(separatedBy: separator)
                parts = candidates.map { $0.trimmingCharacters(in: .whitespaces) }
            } else if !scalar.isMissing {
                parts = [scalar.description]
            } else {
                parts = []
            }

            if parts.isEmpty {
                newIndexLabels.append(origLabel)
                explodedValues.append(.missing)
                for name in otherCols {
                    if let otherCol = _columns[name] {
                        otherColData[name]!.append(otherCol.scalar(at: i))
                    } else {
                        otherColData[name]!.append(.missing)
                    }
                }
            } else {
                for (j, part) in parts.enumerated() {
                    if parts.count > 1 {
                        newIndexLabels.append("\(origLabel)\(separator)\(j)")
                    } else {
                        newIndexLabels.append(origLabel)
                    }
                    explodedValues.append(.string(part))
                    for name in otherCols {
                        if let otherCol = _columns[name] {
                            otherColData[name]!.append(otherCol.scalar(at: i))
                        } else {
                            otherColData[name]!.append(.missing)
                        }
                    }
                }
            }
        }

        var cols: [(String, AnySeries)] = []
        cols.append((column, AnySeries.fromScalars(explodedValues, name: column, dtype: col.dtype)))
        for name in otherCols {
            cols.append((name, AnySeries.fromScalars(otherColData[name]!, name: name)))
        }

        return DataFrame(cols: cols, index: Index(newIndexLabels))
    }
}
