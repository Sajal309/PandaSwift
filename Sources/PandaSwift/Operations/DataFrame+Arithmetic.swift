import Foundation

extension DataFrame {

    public static func + (lhs: DataFrame, rhs: Double) -> DataFrame {
        arithmeticScalar(lhs, rhs, +)
    }

    public static func - (lhs: DataFrame, rhs: Double) -> DataFrame {
        arithmeticScalar(lhs, rhs, -)
    }

    public static func * (lhs: DataFrame, rhs: Double) -> DataFrame {
        arithmeticScalar(lhs, rhs, *)
    }

    public static func / (lhs: DataFrame, rhs: Double) -> DataFrame {
        arithmeticScalar(lhs, rhs, /)
    }

    public static func + (lhs: DataFrame, rhs: DataFrame) -> DataFrame {
        arithmeticDataFrame(lhs, rhs, +)
    }

    public static func - (lhs: DataFrame, rhs: DataFrame) -> DataFrame {
        arithmeticDataFrame(lhs, rhs, -)
    }

    public static func * (lhs: DataFrame, rhs: DataFrame) -> DataFrame {
        arithmeticDataFrame(lhs, rhs, *)
    }

    public static func / (lhs: DataFrame, rhs: DataFrame) -> DataFrame {
        arithmeticDataFrame(lhs, rhs, /)
    }

    public static func + (lhs: DataFrame, rhs: Series<Double>) -> DataFrame {
        arithmeticSeries(lhs, rhs, +)
    }

    public static func - (lhs: DataFrame, rhs: Series<Double>) -> DataFrame {
        arithmeticSeries(lhs, rhs, -)
    }

    public static func * (lhs: DataFrame, rhs: Series<Double>) -> DataFrame {
        arithmeticSeries(lhs, rhs, *)
    }

    public static func / (lhs: DataFrame, rhs: Series<Double>) -> DataFrame {
        arithmeticSeries(lhs, rhs, /)
    }

    private static func arithmeticScalar(_ df: DataFrame, _ value: Double, _ op: (Double, Double) -> Double) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in df._columnOrder {
            guard let col = df._columns[name] else { continue }
            if col.dtype.isNumeric {
                let result: [PandasScalar] = (0..<col.count).map { i in
                    let s = col.scalar(at: i)
                    if s.isMissing { return .missing }
                    guard let v = s.doubleValue else { return .missing }
                    return .float64(op(v, value))
                }
                cols.append((name, AnySeries.fromScalars(result, name: col.name)))
            } else {
                cols.append((name, col))
            }
        }
        return DataFrame(cols: cols, index: df.index)
    }

    private static func arithmeticDataFrame(_ lhs: DataFrame, _ rhs: DataFrame, _ op: (Double, Double) -> Double) -> DataFrame {
        let (alignedLeft, alignedRight) = lhs.align(rhs, join: .outer)

        let allCols = joinColumnSets(
            leftCols: alignedLeft._columnOrder,
            rightCols: alignedRight._columnOrder,
            join: .outer
        )

        var cols: [(String, AnySeries)] = []
        for name in allCols {
            let lcol = alignedLeft._columns[name]
            let rcol = alignedRight._columns[name]
            let leftNumeric = lcol?.dtype.isNumeric ?? false
            let rightNumeric = rcol?.dtype.isNumeric ?? false

            if leftNumeric && rightNumeric, let lc = lcol, let rc = rcol {
                let result: [PandasScalar] = (0..<alignedLeft.rowCount).map { i in
                    let ls = lc.scalar(at: i)
                    let rs = rc.scalar(at: i)
                    if ls.isMissing || rs.isMissing { return .missing }
                    guard let lv = ls.doubleValue, let rv = rs.doubleValue else { return .missing }
                    return .float64(op(lv, rv))
                }
                cols.append((name, AnySeries.fromScalars(result, name: lc.name)))
            } else {
                let missingCol = AnySeries.fromScalars(
                    [PandasScalar](repeating: .missing, count: alignedLeft.rowCount),
                    name: name
                )
                cols.append((name, missingCol))
            }
        }
        return DataFrame(cols: cols, index: alignedLeft.index)
    }

    private static func arithmeticSeries(_ df: DataFrame, _ series: Series<Double>, _ op: (Double, Double) -> Double) -> DataFrame {
        let alignedSeries = series.reindex(to: df.index.labels)
        var cols: [(String, AnySeries)] = []
        for name in df._columnOrder {
            guard let col = df._columns[name] else { continue }
            if col.dtype.isNumeric {
                let result: [PandasScalar] = (0..<df.rowCount).map { i in
                    let cs = col.scalar(at: i)
                    let ss = alignedSeries.toAnySeries().scalar(at: i)
                    if cs.isMissing || ss.isMissing { return .missing }
                    guard let cv = cs.doubleValue, let sv = ss.doubleValue else { return .missing }
                    return .float64(op(cv, sv))
                }
                cols.append((name, AnySeries.fromScalars(result, name: col.name)))
            } else {
                cols.append((name, col))
            }
        }
        return DataFrame(cols: cols, index: df.index)
    }

    private static func joinColumnSets(leftCols: [String], rightCols: [String], join: JoinType) -> [String] {
        var result: [String] = []
        var seen = Set<String>()
        switch join {
        case .outer:
            for c in leftCols {
                if !seen.contains(c) { result.append(c); seen.insert(c) }
            }
            for c in rightCols {
                if !seen.contains(c) { result.append(c); seen.insert(c) }
            }
        case .inner:
            let rightSet = Set(rightCols)
            for c in leftCols where rightSet.contains(c) && !seen.contains(c) {
                result.append(c); seen.insert(c)
            }
        case .left:
            for c in leftCols where !seen.contains(c) {
                result.append(c); seen.insert(c)
            }
        case .right:
            for c in rightCols where !seen.contains(c) {
                result.append(c); seen.insert(c)
            }
        }
        return result
    }
}
