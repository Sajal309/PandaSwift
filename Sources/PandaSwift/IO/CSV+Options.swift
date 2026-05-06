import Foundation

public struct CSVReadOptions {
    public var delimiter: Character = ","
    public var hasHeader: Bool = true
    public var quotechar: Character = "\""
    public var escapechar: Character?
    public var comment: Character?
    public var skiprows: Int = 0
    public var nrows: Int?
    public var usecols: [String]?
    public var dtype: [String: DType]?
    public var naValues: Set<String> = ["", "NA", "null", "NULL", "None", "NaN", "nan"]
    public var keepDefaultNA: Bool = true
    public var encoding: String.Encoding = .utf8
    public var skipBlankLines: Bool = true
    public var skipInitialSpace: Bool = false
    public var trimWhitespace: Bool = true

    public init() {}

    public init(
        delimiter: Character = ",",
        hasHeader: Bool = true,
        quotechar: Character = "\"",
        escapechar: Character? = nil,
        comment: Character? = nil,
        skiprows: Int = 0,
        nrows: Int? = nil,
        usecols: [String]? = nil,
        dtype: [String: DType]? = nil,
        naValues: Set<String>? = nil,
        keepDefaultNA: Bool = true,
        encoding: String.Encoding = .utf8,
        skipBlankLines: Bool = true,
        skipInitialSpace: Bool = false,
        trimWhitespace: Bool = true
    ) {
        self.delimiter = delimiter
        self.hasHeader = hasHeader
        self.quotechar = quotechar
        self.escapechar = escapechar
        self.comment = comment
        self.skiprows = skiprows
        self.nrows = nrows
        self.usecols = usecols
        self.dtype = dtype
        if let naValues { self.naValues = naValues }
        self.keepDefaultNA = keepDefaultNA
        self.encoding = encoding
        self.skipBlankLines = skipBlankLines
        self.skipInitialSpace = skipInitialSpace
        self.trimWhitespace = trimWhitespace
    }
}

public struct CSVWriteOptions {
    public var delimiter: Character = ","
    public var quotechar: Character = "\""
    public var escapechar: Character?
    public var includeHeader: Bool = true
    public var includeIndex: Bool = false
    public var naRep: String = ""
    public var encoding: String.Encoding = .utf8
    public var lineTerminator: String = "\n"
    public var dateFormat: String?

    public init() {}

    public init(
        delimiter: Character = ",",
        quotechar: Character = "\"",
        escapechar: Character? = nil,
        includeHeader: Bool = true,
        includeIndex: Bool = false,
        naRep: String = "",
        encoding: String.Encoding = .utf8,
        lineTerminator: String = "\n",
        dateFormat: String? = nil
    ) {
        self.delimiter = delimiter
        self.quotechar = quotechar
        self.escapechar = escapechar
        self.includeHeader = includeHeader
        self.includeIndex = includeIndex
        self.naRep = naRep
        self.encoding = encoding
        self.lineTerminator = lineTerminator
        self.dateFormat = dateFormat
    }
}

extension DataFrame {

    public static func readCSV(from path: String, options: CSVReadOptions = CSVReadOptions()) throws -> DataFrame {
        let rawData = try Data(contentsOf: URL(fileURLWithPath: path))
        guard let content = String(data: rawData, encoding: options.encoding) else {
            throw PandaSwiftError.ioError("Failed to decode CSV with encoding \(options.encoding)")
        }
        return try readCSVString(content, options: options)
    }

    public static func readCSVString(_ content: String, options: CSVReadOptions = CSVReadOptions()) throws -> DataFrame {
        var allRows = parseCSVWithOptions(content, options: options)

        if options.skipBlankLines {
            allRows = allRows.filter { row in
                !row.allSatisfy { $0.trimmingCharacters(in: .whitespaces).isEmpty }
            }
        }

        if options.skiprows > 0 {
            allRows = Array(allRows.dropFirst(options.skiprows))
        }

        guard !allRows.isEmpty else { return DataFrame() }

        let header: [String]
        let rawDataRows: [[String]]

        if options.hasHeader {
            header = allRows[0]
            rawDataRows = Array(allRows.dropFirst())
        } else {
            let colCount = allRows[0].count
            header = (0..<colCount).map { "col\($0)" }
            rawDataRows = allRows
        }

        guard !rawDataRows.isEmpty else { return DataFrame() }

        var rows = rawDataRows
        if let nrows = options.nrows {
            rows = Array(rows.prefix(nrows))
        }

        let maxCols = header.count
        var effectiveHeader = header

        if let usecols = options.usecols {
            let useSet = Set(usecols)
            let positions = header.enumerated().compactMap { idx, name -> (Int, String)? in
                if useSet.contains(name) { return (idx, name) }
                if let intIdx = Int(name), useSet.contains(String(intIdx)) { return (idx, name) }
                return nil
            }
            effectiveHeader = positions.map { $0.1 }
        }

        var colIndices: [Int] = []
        for h in effectiveHeader {
            if let idx = header.firstIndex(of: h) {
                colIndices.append(idx)
            } else if let intIdx = Int(h), intIdx < maxCols {
                colIndices.append(intIdx)
            }
        }
        if colIndices.isEmpty {
            colIndices = Array(0..<maxCols)
            effectiveHeader = header
        }

        var cols: [(String, AnySeries)] = []

        for (outIdx, name) in effectiveHeader.enumerated() {
            let colIndex = colIndices[outIdx]
            var scalars: [PandasScalar] = []

            let forceDType = options.dtype?[name]

            for row in rows {
                if colIndex < row.count {
                    let val = row[colIndex]
                    let isNA = isNAValue(val, options: options)
                    if isNA {
                        scalars.append(.missing)
                    } else {
                        scalars.append(parseField(val, dtype: forceDType))
                    }
                } else {
                    scalars.append(.missing)
                }
            }
            let dtype = forceDType ?? AnySeries.fromScalars(scalars).dtype
            cols.append((name, AnySeries.fromScalars(scalars, name: name, dtype: dtype)))
        }

        return DataFrame(cols: cols)
    }

    private static func isNAValue(_ field: String, options: CSVReadOptions) -> Bool {
        let trimmed = options.trimWhitespace ? field.trimmingCharacters(in: .whitespaces) : field
        if trimmed.isEmpty { return true }
        if options.naValues.contains(trimmed) { return true }
        return false
    }

    private static func parseField(_ field: String, dtype: DType?) -> PandasScalar {
        let trimmed = field.trimmingCharacters(in: .whitespaces)

        if let dtype = dtype {
            switch dtype {
            case .int64, .int32:
                if let v = Int64(trimmed) { return .int64(v) }
                return .string(trimmed)
            case .float64:
                if let v = Double(trimmed) { return .float64(v) }
                return .string(trimmed)
            case .float32:
                if let v = Float(trimmed) { return .float32(v) }
                return .string(trimmed)
            case .bool:
                let lower = trimmed.lowercased()
                if ["true", "1", "yes", "t"].contains(lower) { return .bool(true) }
                if ["false", "0", "no", "f"].contains(lower) { return .bool(false) }
                return .string(trimmed)
            case .string:
                return .string(trimmed)
            case .datetime:
                if let date = parseISO8601(trimmed) { return .datetime(date) }
                return .string(trimmed)
            default:
                break
            }
        }

        if let intVal = Int64(trimmed) {
            return .int64(intVal)
        }
        if let doubleVal = Double(trimmed) {
            return .float64(doubleVal)
        }
        let lower = trimmed.lowercased()
        if lower == "true" || lower == "false" {
            return .bool(lower == "true")
        }
        if let date = parseISO8601(trimmed) {
            return .datetime(date)
        }
        return .string(trimmed)
    }

    private static func parseISO8601(_ str: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = formatter.date(from: str) { return date }
        formatter.formatOptions = [.withInternetDateTime]
        if let date = formatter.date(from: str) { return date }
        formatter.formatOptions = [.withFullDate]
        if let date = formatter.date(from: str) { return date }
        return nil
    }

    private static func parseCSVWithOptions(_ content: String, options: CSVReadOptions) -> [[String]] {
        var rows: [[String]] = []
        var currentRow: [String] = []
        var currentField = ""
        var inQuotes = false
        var inEscape = false
        var lineStart = true
        let chars = Array(content)
        var i = 0

        while i < chars.count {
            let ch = chars[i]

            if lineStart, let comment = options.comment, ch == comment {
                while i < chars.count && chars[i] != "\n" && chars[i] != "\r" {
                    i += 1
                }
                lineStart = true
                continue
            }

            if inEscape {
                currentField.append(ch)
                inEscape = false
                i += 1
                continue
            }

            if let esc = options.escapechar, ch == esc {
                inEscape = true
                i += 1
                continue
            }

            if inQuotes {
                if ch == options.quotechar {
                    if i + 1 < chars.count && chars[i + 1] == options.quotechar {
                        currentField.append(options.quotechar)
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    currentField.append(ch)
                }
            } else {
                if ch == options.quotechar {
                    inQuotes = true
                } else if ch == options.delimiter {
                    currentRow.append(trimField(currentField, options: options))
                    currentField = ""
                    lineStart = false
                } else if ch == "\n" {
                    currentRow.append(trimField(currentField, options: options))
                    rows.append(currentRow)
                    currentRow = []
                    currentField = ""
                    lineStart = true
                } else if ch == "\r" {
                    if i + 1 < chars.count && chars[i + 1] == "\n" {
                        i += 1
                    }
                    currentRow.append(trimField(currentField, options: options))
                    rows.append(currentRow)
                    currentRow = []
                    currentField = ""
                    lineStart = true
                } else if options.skipInitialSpace && ch == " " && currentField.isEmpty {
                } else {
                    currentField.append(ch)
                    lineStart = false
                }
            }
            i += 1
        }

        currentRow.append(trimField(currentField, options: options))
        if !currentRow.isEmpty && !currentRow.allSatisfy({ $0.isEmpty }) {
            rows.append(currentRow)
        }

        return rows
    }

    private static func trimField(_ field: String, options: CSVReadOptions) -> String {
        options.trimWhitespace ? field.trimmingCharacters(in: .whitespaces) : field
    }

    public func writeCSV(to path: String, options: CSVWriteOptions = CSVWriteOptions()) throws {
        var lines: [String] = []

        if options.includeHeader {
            var headerFields: [String] = []
            if options.includeIndex {
                headerFields.append("")
            }
            headerFields.append(contentsOf: columnNames.map { escapeCSVField($0, options: options) })
            lines.append(headerFields.joined(separator: String(options.delimiter)))
        }

        for i in 0..<rowCount {
            var rowFields: [String] = []
            if options.includeIndex {
                rowFields.append(index.label(at: i))
            }
            for name in columnNames {
                let s = _columns[name]!.scalar(at: i)
                if s.isMissing {
                    rowFields.append(options.naRep)
                } else {
                    let str: String
                    if case .datetime(let date) = s, let fmt = options.dateFormat {
                        let df = DateFormatter()
                        df.dateFormat = fmt
                        str = df.string(from: date)
                    } else {
                        str = s.description
                    }
                    rowFields.append(escapeCSVField(str, options: options))
                }
            }
            lines.append(rowFields.joined(separator: String(options.delimiter)))
        }

        let content = lines.joined(separator: options.lineTerminator)
        guard let data = content.data(using: options.encoding) else {
            throw PandaSwiftError.ioError("Failed to encode CSV with encoding \(options.encoding)")
        }
        try data.write(to: URL(fileURLWithPath: path))
    }

    private func escapeCSVField(_ field: String, options: CSVWriteOptions) -> String {
        let delim = String(options.delimiter)
        let quote = String(options.quotechar)
        if field.contains(delim) || field.contains(quote) || field.contains("\n") || field.contains("\r") {
            let escaped = field.replacingOccurrences(of: quote, with: quote + quote)
            return "\(options.quotechar)\(escaped)\(options.quotechar)"
        }
        return field
    }

    public func toCSVString(options: CSVWriteOptions = CSVWriteOptions()) -> String {
        var lines: [String] = []

        if options.includeHeader {
            var headerFields: [String] = []
            if options.includeIndex { headerFields.append("") }
            headerFields.append(contentsOf: columnNames.map { escapeCSVField($0, options: options) })
            lines.append(headerFields.joined(separator: String(options.delimiter)))
        }

        for i in 0..<rowCount {
            var rowFields: [String] = []
            if options.includeIndex { rowFields.append(index.label(at: i)) }
            for name in columnNames {
                let s = _columns[name]!.scalar(at: i)
                if s.isMissing {
                    rowFields.append(options.naRep)
                } else {
                    let str: String
                    if case .datetime(let date) = s, let fmt = options.dateFormat {
                        let df = DateFormatter()
                        df.dateFormat = fmt
                        str = df.string(from: date)
                    } else {
                        str = s.description
                    }
                    rowFields.append(escapeCSVField(str, options: options))
                }
            }
            lines.append(rowFields.joined(separator: String(options.delimiter)))
        }

        return lines.joined(separator: options.lineTerminator)
    }
}
