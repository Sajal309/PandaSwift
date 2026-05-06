import Foundation

extension DataFrame {

    public func pivotTable(
        values valueCol: String,
        index indexCol: String,
        columns pivotCol: String,
        aggFunc: AggOperation = .mean
    ) -> DataFrame? {
        guard let valCol = _columns[valueCol],
              let idxCol = _columns[indexCol],
              let pCol = _columns[pivotCol] else {
            return nil
        }

        var pivotData: [String: [String: [Double]]] = [:]
        var rowKeys = Set<String>()
        var colKeys = Set<String>()

        for i in 0..<rowCount {
            let rk = idxCol.scalar(at: i).description
            let ck = pCol.scalar(at: i).description
            guard let val = valCol.scalar(at: i).doubleValue else { continue }

            rowKeys.insert(rk)
            colKeys.insert(ck)
            pivotData[rk, default: [:]][ck, default: []].append(val)
        }

        let sortedRows = rowKeys.sorted()
        let sortedCols = colKeys.sorted()

        var cols: [(String, AnySeries)] = []
        cols.append((indexCol, AnySeries.string(sortedRows, name: indexCol)))

        for col in sortedCols {
            var vals: [Double] = []
            for row in sortedRows {
                let group = pivotData[row]?[col] ?? []
                vals.append(aggregatePivot(group, op: aggFunc))
            }
            cols.append((col, AnySeries.float(vals, name: col)))
        }

        return DataFrame(cols: cols)
    }

    private func aggregatePivot(_ values: [Double], op: AggOperation) -> Double {
        guard !values.isEmpty else { return .nan }
        switch op {
        case .sum: return values.reduce(0, +)
        case .mean: return values.reduce(0, +) / Double(values.count)
        case .min: return values.min() ?? .nan
        case .max: return values.max() ?? .nan
        case .std:
            guard values.count > 1 else { return .nan }
            let m = values.reduce(0, +) / Double(values.count)
            let variance = values.reduce(0.0) { acc, v in
                let diff = v - m; return acc + diff * diff
            } / Double(values.count - 1)
            return sqrt(variance)
        case .count: return Double(values.count)
        }
    }
}
