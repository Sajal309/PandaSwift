import Foundation

// MARK: - Token

public enum Token: Equatable {
    case identifier(String)
    case integer(Int)
    case float(Double)
    case stringLiteral(String)
    case boolean(Bool)
    case op(String)
    case and
    case or
    case lparen
    case rparen
}

// MARK: - Tokenizer

public func tokenize(_ query: String) -> [Token] {
    var tokens: [Token] = []
    var i = query.startIndex

    func peek() -> Character? {
        i < query.endIndex ? query[i] : nil
    }

    func advance() {
        if i < query.endIndex { i = query.index(after: i) }
    }

    while i < query.endIndex {
        let ch = query[i]

        if ch.isWhitespace {
            advance()
            continue
        }

        if ch == "(" {
            tokens.append(.lparen)
            advance()
            continue
        }
        if ch == ")" {
            tokens.append(.rparen)
            advance()
            continue
        }
        if ch == "&" {
            tokens.append(.and)
            advance()
            continue
        }
        if ch == "|" {
            tokens.append(.or)
            advance()
            continue
        }

        if ch == ">" || ch == "<" || ch == "=" || ch == "!" {
            let start = i
            advance()
            if peek() == "=" {
                advance()
            }
            let opStr = String(query[start..<i])
            tokens.append(.op(opStr))
            continue
        }

        if ch == "\"" || ch == "'" {
            let quote = ch
            advance()
            let start = i
            while i < query.endIndex && query[i] != quote {
                if query[i] == "\\" {
                    advance()
                }
                if i < query.endIndex { advance() }
            }
            let str = String(query[start..<i])
            if i < query.endIndex { advance() }
            tokens.append(.stringLiteral(str))
            continue
        }

        if ch.isNumber || (ch == "." && i < query.index(before: query.endIndex) && query[query.index(after: i)].isNumber) {
            let start = i
            var hasDot = false
            while i < query.endIndex && (query[i].isNumber || (query[i] == "." && !hasDot)) {
                if query[i] == "." { hasDot = true }
                advance()
            }
            let numStr = String(query[start..<i])
            if hasDot, let val = Double(numStr) {
                tokens.append(.float(val))
            } else if let val = Int(numStr) {
                tokens.append(.integer(val))
            }
            continue
        }

        if ch.isLetter || ch == "_" {
            let start = i
            while i < query.endIndex && (query[i].isLetter || query[i].isNumber || query[i] == "_" || query[i] == ".") {
                advance()
            }
            let ident = String(query[start..<i])
            switch ident {
            case "true": tokens.append(.boolean(true))
            case "false": tokens.append(.boolean(false))
            default: tokens.append(.identifier(ident))
            }
            continue
        }

        advance()
    }

    return tokens
}

// MARK: - AST Nodes

public indirect enum QueryExpr {
    case column(String)
    case literal(PandasScalar)
    case comparison(left: QueryExpr, op: String, right: QueryExpr)
    case and(QueryExpr, QueryExpr)
    case or(QueryExpr, QueryExpr)
    case not(QueryExpr)
}

// MARK: - Parser

public class QueryParser {
    private let tokens: [Token]
    private var pos: Int = 0

    public init(tokens: [Token]) {
        self.tokens = tokens
    }

    public func parse() throws -> QueryExpr {
        let expr = try parseOr()
        guard pos >= tokens.count else {
            throw PandaSwiftError.invalidOperation("Unexpected token at position \(pos)")
        }
        return expr
    }

    private var current: Token? {
        pos < tokens.count ? tokens[pos] : nil
    }

    private func advance() {
        pos += 1
    }

    private func expect(_ type: Token) throws {
        guard let token = current, tokenMatches(token, type) else {
            throw PandaSwiftError.invalidOperation("Expected \(type) but got \(String(describing: current))")
        }
        advance()
    }

    private func tokenMatches(_ lhs: Token, _ rhs: Token) -> Bool {
        switch (lhs, rhs) {
        case (.lparen, .lparen), (.rparen, .rparen), (.and, .and), (.or, .or):
            return true
        case (.identifier, .identifier): return true
        case (.integer, .integer): return true
        case (.float, .float): return true
        case (.stringLiteral, .stringLiteral): return true
        case (.boolean, .boolean): return true
        case (.op, .op): return true
        default: return false
        }
    }

    private func parseOr() throws -> QueryExpr {
        var expr = try parseAnd()
        while case .or = current {
            advance()
            let right = try parseAnd()
            expr = .or(expr, right)
        }
        return expr
    }

    private func parseAnd() throws -> QueryExpr {
        var expr = try parseComparison()
        while case .and = current {
            advance()
            let right = try parseComparison()
            expr = .and(expr, right)
        }
        return expr
    }

    private func parseComparison() throws -> QueryExpr {
        let left = try parseOperand()
        if case .op(let opStr) = current {
            advance()
            let right = try parseOperand()
            return .comparison(left: left, op: opStr, right: right)
        }
        return left
    }

    private func parseOperand() throws -> QueryExpr {
        switch current {
        case .lparen:
            advance()
            let expr = try parseOr()
            try expect(.rparen)
            return expr
        case .identifier(let name):
            advance()
            return .column(name)
        case .integer(let val):
            advance()
            return .literal(.int64(Int64(val)))
        case .float(let val):
            advance()
            return .literal(.float64(val))
        case .stringLiteral(let val):
            advance()
            return .literal(.string(val))
        case .boolean(let val):
            advance()
            return .literal(.bool(val))
        default:
            throw PandaSwiftError.invalidOperation("Unexpected token: \(String(describing: current))")
        }
    }
}
