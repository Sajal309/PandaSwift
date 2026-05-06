import Foundation

// MARK: - crosstab

extension DataFrame {

    // Static crosstab using Series
    public static func crosstab(
        index: Series<String>,
        columns: Series<String>,
        values: Series<Double>? = nil,
        aggFunc: AggOperation = .count,
        normalize: Bool = false,
        margins: Bool = false,
        marginsName: String = "All"
    ) -> DataFrame? {
        guard index.count == columns.count else { return nil }
        guard !index.optionalValues.compactMap({ $0 }).isEmpty else { return nil }

        let rowCats = Array(Set(index.optionalValues.compactMap { $0 })).sorted()
        let colCats = Array(Set(columns.optionalValues.compactMap { $0 })).sorted()

        var grid: [String: [String: [Double]]] = [:]
        for i in 0..<index.count {
            guard let r = index.optionalValues[i] else { continue }
            guard let c = columns.optionalValues[i] else { continue }
            let v = values?[i] ?? 1.0
            grid[r, default: [:]][c, default: []].append(v)
        }

        var resultCols: [(String, AnySeries)] = []
        resultCols.append(("index", AnySeries.string(rowCats, name: "index")))

        for colCat in colCats {
            let vals = rowCats.map { rowCat -> Double in
                let groupVals = grid[rowCat]?[colCat] ?? []
                return aggregateValues(groupVals, op: aggFunc)
            }
            resultCols.append((colCat, AnySeries.float(vals, name: colCat)))
        }

        if margins {
            let rowTotals = rowCats.map { rowCat -> Double in
                var allVals: [Double] = []
                for colCat in colCats {
                    allVals.append(contentsOf: grid[rowCat]?[colCat] ?? [])
                }
                return aggregateValues(allVals, op: aggFunc)
            }
            resultCols.append((marginsName, AnySeries.float(rowTotals, name: marginsName)))

            var colTotals: [Double] = []
            for colCat in colCats {
                var allVals: [Double] = []
                for rowCat in rowCats {
                    allVals.append(contentsOf: grid[rowCat]?[colCat] ?? [])
                }
                colTotals.append(aggregateValues(allVals, op: aggFunc))
            }
            let grandTotal = colTotals.reduce(0, +)
            colTotals.append(grandTotal)

            resultCols = resultCols.map { (name, series) in
                if name == "index" {
                    var scalars = (0..<series.count).map { series.scalar(at: $0) }
                    scalars.append(.string(marginsName))
                    return (name, AnySeries.fromScalars(scalars, name: name))
                }
                var scalars = (0..<series.count).map { series.scalar(at: $0) }
                let colIdx = resultCols.firstIndex(where: { $0.0 == name }) ?? 1
                let totalIdx = colIdx - 1
                if totalIdx < colTotals.count {
                    scalars.append(.float64(colTotals[totalIdx]))
                } else {
                    scalars.append(.missing)
                }
                return (name, AnySeries.fromScalars(scalars, name: name))
            }
        }

        if normalize {
            var allValues: [Double] = []
            for (i, (name, _)) in resultCols.enumerated() where name != "index" {
                for j in 0..<rowCats.count {
                    let s = resultCols[i].1.scalar(at: j)
                    if let d = s.doubleValue { allValues.append(d) }
                }
            }
            let total = allValues.reduce(0, +)
            guard total > 0 else { return DataFrame(cols: resultCols) }

            resultCols = resultCols.map { (name, series) in
                guard name != "index" else { return (name, series) }
                var scalars: [PandasScalar] = []
                for i in 0..<series.count {
                    let s = series.scalar(at: i)
                    if let d = s.doubleValue {
                        scalars.append(.float64(d / total))
                    } else {
                        scalars.append(s)
                    }
                }
                return (name, AnySeries.fromScalars(scalars, name: name))
            }
        }

        return DataFrame(cols: resultCols)
    }

    // Instance method version
    public func crosstab(
        index column: String,
        columns colColumn: String,
        values valueColumn: String? = nil,
        aggfunc: AggOperation = .count,
        normalize: Bool = false
    ) -> DataFrame? {
        guard let idxSeries = self[column]?.cast() as Series<String>? else { return nil }
        guard let colSeries = self[colColumn]?.cast() as Series<String>? else { return nil }

        let valSeries: Series<Double>?
        if let vc = valueColumn {
            valSeries = self[vc]?.cast() as Series<Double>?
        } else {
            valSeries = nil
        }

        return DataFrame.crosstab(
            index: idxSeries,
            columns: colSeries,
            values: valSeries,
            aggFunc: aggfunc,
            normalize: normalize
        )
    }

    // MARK: - factorize

    public func factorize(_ column: String) -> (codes: [Int], categories: [String])? {
        guard let col = _columns[column] else { return nil }
        var categories: [String] = []
        var codeMap: [String: Int] = [:]
        var codes: [Int] = []

        for i in 0..<rowCount {
            let s = col.scalar(at: i)
            if s.isMissing {
                codes.append(-1)
            } else {
                let label = s.description
                if let existing = codeMap[label] {
                    codes.append(existing)
                } else {
                    codeMap[label] = categories.count
                    categories.append(label)
                    codes.append(categories.count - 1)
                }
            }
        }
        return (codes, categories)
    }

    public static func factorize(_ series: Series<String>) -> (codes: [Int], categories: [String]) {
        var categories: [String] = []
        var codeMap: [String: Int] = [:]
        var codes: [Int] = []

        for val in series.optionalValues {
            guard let v = val else {
                codes.append(-1)
                continue
            }
            if let existing = codeMap[v] {
                codes.append(existing)
            } else {
                codeMap[v] = categories.count
                categories.append(v)
                codes.append(categories.count - 1)
            }
        }
        return (codes, categories)
    }

    public static func factorize<T: PandasType>(_ series: Series<T>) -> (codes: [Int], categories: [String]) {
        let strings = series.scalars.map { s in
            s.isMissing ? "" : s.description
        }
        return factorize(Series(strings, name: series.name))
    }

    private static func aggregateValues(_ values: [Double], op: AggOperation) -> Double {
        guard !values.isEmpty else { return .nan }
        switch op {
        case .sum: return values.reduce(0, +)
        case .mean: return values.reduce(0, +) / Double(values.count)
        case .min: return values.min() ?? .nan
        case .max: return values.max() ?? .nan
        case .count: return Double(values.count)
        case .std:
            let m = values.reduce(0, +) / Double(values.count)
            guard values.count > 1 else { return .nan }
            let variance = values.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(values.count - 1)
            return sqrt(variance)
        }
    }
}

// MARK: - Top-level crosstab function

public func crosstab(
    _ index: Series<String>,
    _ columns: Series<String>,
    values: Series<Double>? = nil,
    aggfunc: AggOperation = .count,
    normalize: Bool = false,
    margins: Bool = false,
    marginsName: String = "All"
) -> DataFrame? {
    return DataFrame.crosstab(
        index: index,
        columns: columns,
        values: values,
        aggFunc: aggfunc,
        normalize: normalize,
        margins: margins,
        marginsName: marginsName
    )
}
