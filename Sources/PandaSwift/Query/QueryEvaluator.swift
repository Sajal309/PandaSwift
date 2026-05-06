import Foundation

public class QueryEvaluator {
    private let df: DataFrame

    public init(df: DataFrame) {
        self.df = df
    }

    public func evaluate(_ expr: QueryExpr) throws -> [Bool] {
        var results: [Bool] = []
        for row in 0..<df.rowCount {
            results.append(try eval(expr, row: row))
        }
        return results
    }

    private func eval(_ expr: QueryExpr, row: Int) throws -> Bool {
        switch expr {
        case .column(let name):
            let val = resolveColumn(name, row: row)
            return val.boolValue ?? !val.isMissing

        case .literal(let val):
            return val.boolValue ?? !val.isMissing

        case .comparison(let left, let op, let right):
            let lhs = try resolveExpr(left, row: row)
            let rhs = try resolveExpr(right, row: row)

            if lhs.isMissing || rhs.isMissing { return false }

            switch op {
            case ">":  return compare(lhs, rhs) > 0
            case ">=": return compare(lhs, rhs) >= 0
            case "<":  return compare(lhs, rhs) < 0
            case "<=": return compare(lhs, rhs) <= 0
            case "==": return lhs == rhs
            case "!=": return lhs != rhs
            default:
                throw PandaSwiftError.invalidOperation("Unknown operator: \(op)")
            }

        case .and(let left, let right):
            return try eval(left, row: row) && eval(right, row: row)

        case .or(let left, let right):
            return try eval(left, row: row) || eval(right, row: row)

        case .not(let expr):
            return try !eval(expr, row: row)
        }
    }

    private func resolveExpr(_ expr: QueryExpr, row: Int) throws -> PandasScalar {
        switch expr {
        case .column(let name):
            return resolveColumn(name, row: row)
        case .literal(let val):
            return val
        case .comparison(let left, let op, let right):
            let result = try eval(.comparison(left: left, op: op, right: right), row: row)
            return .bool(result)
        case .and(let left, let right):
            let result = try eval(left, row: row) && eval(right, row: row)
            return .bool(result)
        case .or(let left, let right):
            let result = try eval(left, row: row) || eval(right, row: row)
            return .bool(result)
        case .not(let e):
            let result = try !eval(e, row: row)
            return .bool(result)
        }
    }

    private func resolveColumn(_ name: String, row: Int) -> PandasScalar {
        if name == "index" {
            return .string(df.index.label(at: row))
        }
        guard let col = df[name] else {
            return .missing
        }
        return col.scalar(at: row)
    }

    private func compare(_ lhs: PandasScalar, _ rhs: PandasScalar) -> Int {
        if lhs < rhs { return -1 }
        if lhs > rhs { return 1 }
        return 0
    }
}

extension PandasScalar {
    fileprivate static func < (lhs: PandasScalar, rhs: PandasScalar) -> Bool {
        switch (lhs, rhs) {
        case (.int64(let a), .int64(let b)): return a < b
        case (.int32(let a), .int32(let b)): return a < b
        case (.float64(let a), .float64(let b)): return a < b
        case (.float32(let a), .float32(let b)): return a < b
        case (.bool(let a), .bool(let b)): return !a && b
        case (.string(let a), .string(let b)): return a < b
        case (.datetime(let a), .datetime(let b)): return a < b
        case (.int64(let a), .float64(let b)): return Double(a) < b
        case (.float64(let a), .int64(let b)): return a < Double(b)
        case (.int64(let a), .int32(let b)): return a < Int64(b)
        case (.int32(let a), .int64(let b)): return Int64(a) < b
        case (.float64(let a), .float32(let b)): return a < Double(b)
        case (.float32(let a), .float64(let b)): return Double(a) < b
        default: return lhs.description < rhs.description
        }
    }

    fileprivate static func > (lhs: PandasScalar, rhs: PandasScalar) -> Bool {
        return rhs < lhs
    }

    fileprivate static func == (lhs: PandasScalar, rhs: PandasScalar) -> Bool {
        switch (lhs, rhs) {
        case (.int64(let a), .int64(let b)): return a == b
        case (.int32(let a), .int32(let b)): return a == b
        case (.float64(let a), .float64(let b)): return a == b
        case (.float32(let a), .float32(let b)): return a == b
        case (.bool(let a), .bool(let b)): return a == b
        case (.string(let a), .string(let b)): return a == b
        case (.datetime(let a), .datetime(let b)): return a == b
        case (.missing, .missing): return true
        case (.int64(let a), .int32(let b)): return a == Int64(b)
        case (.int32(let a), .int64(let b)): return Int64(a) == b
        case (.int64(let a), .float64(let b)): return Double(a) == b
        case (.float64(let a), .int64(let b)): return a == Double(b)
        case (.float64(let a), .float32(let b)): return a == Double(b)
        case (.float32(let a), .float64(let b)): return Double(a) == b
        default: return lhs.description == rhs.description
        }
    }
}

// MARK: - DataFrame.query extension

extension DataFrame {
    public func query(_ expr: String) throws -> DataFrame {
        let tokens = tokenize(expr)
        let parser = QueryParser(tokens: tokens)
        let ast = try parser.parse()
        let evaluator = QueryEvaluator(df: self)
        let mask = try evaluator.evaluate(ast)
        return self[mask]
    }
}
