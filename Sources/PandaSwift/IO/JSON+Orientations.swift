import Foundation

public enum JSONOrient: String {
    case records
    case split
    case index
    case columns
    case values
    case table
}

public enum JSONLinesFormat {
    case standard
    case ndjson
}

extension DataFrame {

    public static func readJSON(from path: String, orient: JSONOrient = .records) throws -> DataFrame {
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        return try readJSON(data, orient: orient)
    }

    public static func readJSON(_ data: Data, orient: JSONOrient = .records) throws -> DataFrame {
        let json = try JSONSerialization.jsonObject(with: data, options: [])
        return try readJSONObject(json, orient: orient)
    }

    public static func readJSONString(_ content: String, orient: JSONOrient = .records) throws -> DataFrame {
        guard let data = content.data(using: .utf8) else {
            throw PandaSwiftError.ioError("Invalid UTF-8 string")
        }
        return try readJSON(data, orient: orient)
    }

    private static func readJSONObject(_ json: Any, orient: JSONOrient) throws -> DataFrame {
        switch orient {
        case .records:
            guard let array = json as? [[String: Any]] else {
                throw PandaSwiftError.ioError("Expected JSON array of objects for 'records' orientation")
            }
            return readRecordsArray(array)

        case .split:
            guard let dict = json as? [String: Any] else {
                throw PandaSwiftError.ioError("Expected JSON object for 'split' orientation")
            }
            return try readSplitObject(dict)

        case .index:
            guard let dict = json as? [String: [String: Any]] else {
                throw PandaSwiftError.ioError("Expected JSON object for 'index' orientation")
            }
            return readIndexObject(dict)

        case .columns:
            guard let dict = json as? [String: [String: Any]] else {
                throw PandaSwiftError.ioError("Expected JSON object for 'columns' orientation")
            }
            return readColumnsObject(dict)

        case .values:
            guard let rowArray = json as? [[Any]] else {
                throw PandaSwiftError.ioError("Expected JSON array of arrays for 'values' orientation")
            }
            return readValuesArray(rowArray)

        case .table:
            guard let dict = json as? [String: Any] else {
                throw PandaSwiftError.ioError("Expected JSON object for 'table' orientation")
            }
            return try readTableObject(dict)
        }
    }

    private static func readRecordsArray(_ array: [[String: Any]]) -> DataFrame {
        guard !array.isEmpty else { return DataFrame() }

        var allKeys = Set<String>()
        for record in array {
            for key in record.keys { allKeys.insert(key) }
        }
        let orderedKeys = Array(allKeys).sorted()

        var colScalars: [String: [PandasScalar]] = [:]
        for key in orderedKeys { colScalars[key] = [] }

        for record in array {
            for key in orderedKeys {
                if let val = record[key] {
                    colScalars[key]!.append(anyToScalar(val))
                } else {
                    colScalars[key]!.append(.missing)
                }
            }
        }

        var cols: [(String, AnySeries)] = []
        for key in orderedKeys {
            cols.append((key, AnySeries.fromScalars(colScalars[key]!)))
        }
        return DataFrame(cols: cols)
    }

    private static func readSplitObject(_ dict: [String: Any]) throws -> DataFrame {
        guard let columns = dict["columns"] as? [String],
              let data = dict["data"] as? [[Any]] else {
            throw PandaSwiftError.ioError("Split orientation requires 'columns' and 'data' fields")
        }
        guard !data.isEmpty else { return DataFrame() }

        var colScalars: [String: [PandasScalar]] = [:]
        for col in columns { colScalars[col] = [] }

        for row in data {
            for (idx, col) in columns.enumerated() {
                if idx < row.count {
                    colScalars[col]!.append(anyToScalar(row[idx]))
                } else {
                    colScalars[col]!.append(.missing)
                }
            }
        }

        var cols: [(String, AnySeries)] = []
        for col in columns {
            cols.append((col, AnySeries.fromScalars(colScalars[col]!)))
        }

        var index: Index?
        if let indexData = dict["index"] as? [Any] {
            index = Index(indexData.map { String(describing: $0) })
        }

        return DataFrame(cols: cols, index: index)
    }

    private static func readIndexObject(_ dict: [String: [String: Any]]) -> DataFrame {
        let indexLabels = Array(dict.keys).sorted()
        var allKeys = Set<String>()
        for (_, row) in dict {
            for key in row.keys { allKeys.insert(key) }
        }
        let orderedKeys = Array(allKeys).sorted()

        var colScalars: [String: [PandasScalar]] = [:]
        for key in orderedKeys { colScalars[key] = [] }

        for label in indexLabels {
            let row = dict[label]!
            for key in orderedKeys {
                if let val = row[key] {
                    colScalars[key]!.append(anyToScalar(val))
                } else {
                    colScalars[key]!.append(.missing)
                }
            }
        }

        var cols: [(String, AnySeries)] = []
        for key in orderedKeys {
            cols.append((key, AnySeries.fromScalars(colScalars[key]!)))
        }
        return DataFrame(cols: cols, index: Index(indexLabels))
    }

    private static func readColumnsObject(_ dict: [String: [String: Any]]) -> DataFrame {
        let colNames = Array(dict.keys).sorted()
        guard !colNames.isEmpty else { return DataFrame() }

        var maxLen = 0
        for (_, vals) in dict {
            maxLen = Swift.max(maxLen, vals.keys.count)
        }

        var colScalars: [String: [PandasScalar]] = [:]
        for col in colNames {
            let colDict = dict[col]!
            let sortedKeys = colDict.keys.sorted { lhs, rhs in
                (Int(lhs) ?? 0) < (Int(rhs) ?? 0)
            }
            colScalars[col] = sortedKeys.map { key in
                anyToScalar(colDict[key]!)
            }
        }

        var cols: [(String, AnySeries)] = []
        for col in colNames {
            cols.append((col, AnySeries.fromScalars(colScalars[col]!)))
        }
        return DataFrame(cols: cols)
    }

    private static func readValuesArray(_ rows: [[Any]]) -> DataFrame {
        guard !rows.isEmpty else { return DataFrame() }

        let maxCols = rows.map { $0.count }.max() ?? 0
        let colNames = (0..<maxCols).map { "col\($0)" }

        var colScalars: [String: [PandasScalar]] = [:]
        for col in colNames { colScalars[col] = [] }

        for row in rows {
            for idx in 0..<maxCols {
                if idx < row.count {
                    colScalars[colNames[idx]]!.append(anyToScalar(row[idx]))
                } else {
                    colScalars[colNames[idx]]!.append(.missing)
                }
            }
        }

        var cols: [(String, AnySeries)] = []
        for col in colNames {
            cols.append((col, AnySeries.fromScalars(colScalars[col]!)))
        }
        return DataFrame(cols: cols)
    }

    private static func readTableObject(_ dict: [String: Any]) throws -> DataFrame {
        let schema = dict["schema"] as? [String: Any]
        let fields = schema?["fields"] as? [[String: Any]]
        guard let data = dict["data"] as? [[Any]],
              let fields = fields else {
            throw PandaSwiftError.ioError("Table orientation requires 'schema.fields' and 'data' fields")
        }

        let colNames = fields.compactMap { $0["name"] as? String }
        let colTypes = fields.compactMap { $0["type"] as? String }
        guard colNames.count == colTypes.count else {
            throw PandaSwiftError.ioError("Schema fields must have 'name' and 'type'")
        }

        var colScalars: [String: [PandasScalar]] = [:]
        for col in colNames { colScalars[col] = [] }

        for row in data {
            for (idx, col) in colNames.enumerated() {
                if idx < row.count {
                    colScalars[col]!.append(anyToScalar(row[idx]))
                } else {
                    colScalars[col]!.append(.missing)
                }
            }
        }

        var cols: [(String, AnySeries)] = []
        for (idx, col) in colNames.enumerated() {
            let typeName = colTypes[idx]
            let dtype = dtypeFromTableType(typeName)
            cols.append((col, AnySeries.fromScalars(colScalars[col]!, name: col, dtype: dtype)))
        }
        return DataFrame(cols: cols)
    }

    private static func dtypeFromTableType(_ type: String) -> DType {
        switch type.lowercased() {
        case "integer", "int", "int64": return .int64(nullable: true)
        case "number", "float", "double", "float64": return .float64(nullable: true)
        case "boolean", "bool": return .bool(nullable: true)
        case "string": return .string(nullable: true)
        case "datetime", "date": return .datetime(unit: .nanosecond, timezone: nil)
        default: return .string(nullable: true)
        }
    }

    private static func anyToScalar(_ val: Any) -> PandasScalar {
        if val is NSNull { return .missing }
        if let intVal = val as? Int { return .int64(Int64(intVal)) }
        if let doubleVal = val as? Double { return .float64(doubleVal) }
        if let boolVal = val as? Bool { return .bool(boolVal) }
        if let strVal = val as? String {
            if let date = ISO8601DateFormatter().date(from: strVal) {
                return .datetime(date)
            }
            return .string(strVal)
        }
        if let floatVal = val as? Float { return .float32(floatVal) }
        if let int64Val = val as? Int64 { return .int64(int64Val) }
        return .string(String(describing: val))
    }

    public func writeJSON(to path: String, orient: JSONOrient = .records, pretty: Bool = false) throws {
        let data = try toJSONData(orient: orient, pretty: pretty)
        try data.write(to: URL(fileURLWithPath: path))
    }

    public func toJSONData(orient: JSONOrient = .records, pretty: Bool = false) throws -> Data {
        let obj = try toJSONObject(orient: orient)
        let options: JSONSerialization.WritingOptions = pretty ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
        return try JSONSerialization.data(withJSONObject: obj, options: options)
    }

    public func toJSONString(orient: JSONOrient = .records, pretty: Bool = false) throws -> String {
        let data = try toJSONData(orient: orient, pretty: pretty)
        return String(data: data, encoding: .utf8) ?? ""
    }

    private func toJSONObject(orient: JSONOrient) throws -> Any {
        switch orient {
        case .records:
            return toRecordsArray()
        case .split:
            return toSplitObject()
        case .index:
            return toIndexObject()
        case .columns:
            return toColumnsObject()
        case .values:
            return toValuesArray()
        case .table:
            return toTableObject()
        }
    }

    private func toSplitObject() -> [String: Any] {
        var result: [String: Any] = [:]
        result["columns"] = columnNames
        result["index"] = index.labels
        var data: [[Any]] = []
        for i in 0..<rowCount {
            var row: [Any] = []
            for name in columnNames {
                row.append(scalarToAny(_columns[name]!.scalar(at: i)))
            }
            data.append(row)
        }
        result["data"] = data
        return result
    }

    private func toIndexObject() -> [String: [String: Any]] {
        var result: [String: [String: Any]] = [:]
        for i in 0..<rowCount {
            var row: [String: Any] = [:]
            for name in columnNames {
                row[name] = scalarToAny(_columns[name]!.scalar(at: i))
            }
            result[index.label(at: i)] = row
        }
        return result
    }

    private func toColumnsObject() -> [String: [String: Any]] {
        var result: [String: [String: Any]] = [:]
        for name in columnNames {
            guard let col = _columns[name] else { continue }
            var colDict: [String: Any] = [:]
            for i in 0..<col.count {
                colDict[String(i)] = scalarToAny(col.scalar(at: i))
            }
            result[name] = colDict
        }
        return result
    }

    private func toValuesArray() -> [[Any]] {
        var rows: [[Any]] = []
        for i in 0..<rowCount {
            var row: [Any] = []
            for name in columnNames {
                row.append(scalarToAny(_columns[name]!.scalar(at: i)))
            }
            rows.append(row)
        }
        return rows
    }

    private func toTableObject() -> [String: Any] {
        let fields: [[String: Any]] = columnNames.enumerated().map { idx, name in
            let dtype = _columns[name]!.dtype
            return [
                "name": name,
                "type": tableTypeFromDtype(dtype),
            ]
        }
        let schema: [String: Any] = ["fields": fields]
        let data = toValuesArray()
        return ["schema": schema, "data": data]
    }

    private func tableTypeFromDtype(_ dtype: DType) -> String {
        switch dtype {
        case .int64, .int32: return "integer"
        case .float64, .float32: return "number"
        case .bool: return "boolean"
        case .string: return "string"
        case .datetime: return "datetime"
        case .categorical: return "string"
        case .object: return "string"
        }
    }

    private func scalarToAny(_ s: PandasScalar) -> Any {
        switch s {
        case .missing: return NSNull()
        case .int64(let v): return v
        case .int32(let v): return v
        case .float64(let v):
            if v.isNaN { return NSNull() }
            return v
        case .float32(let v):
            if v.isNaN { return NSNull() }
            return v
        case .bool(let v): return v
        case .string(let v): return v
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .categorical(_, let cats, _): return cats.joined(separator: ",")
        }
    }
}

extension DataFrame {

    public static func readNDJSON(from path: String) throws -> DataFrame {
        let content = try String(contentsOfFile: path, encoding: .utf8)
        return try readNDJSONString(content)
    }

    public static func readNDJSONString(_ content: String) throws -> DataFrame {
        let lines = content.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        guard !lines.isEmpty else { return DataFrame() }

        var allRecords: [[String: Any]] = []
        for line in lines {
            guard let data = line.data(using: .utf8) else { continue }
            if let record = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                allRecords.append(record)
            }
        }

        return readRecordsArray(allRecords)
    }

    public func writeNDJSON(to path: String) throws {
        var lines: [String] = []
        for i in 0..<rowCount {
            var record: [String: Any] = [:]
            for name in columnNames {
                record[name] = scalarToAny(_columns[name]!.scalar(at: i))
            }
            let data = try JSONSerialization.data(withJSONObject: record)
            let line = String(data: data, encoding: .utf8) ?? ""
            lines.append(line)
        }
        let content = lines.joined(separator: "\n") + "\n"
        try content.write(toFile: path, atomically: true, encoding: .utf8)
    }

    public func toNDJSONString() throws -> String {
        var lines: [String] = []
        for i in 0..<rowCount {
            var record: [String: Any] = [:]
            for name in columnNames {
                record[name] = scalarToAny(_columns[name]!.scalar(at: i))
            }
            let data = try JSONSerialization.data(withJSONObject: record)
            let line = String(data: data, encoding: .utf8) ?? ""
            lines.append(line)
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
