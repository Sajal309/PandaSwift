import Foundation

extension DataFrame {

    public static func readJSON(from path: String) throws -> DataFrame {
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        return try readJSON(data)
    }

    public static func readJSON(_ data: Data) throws -> DataFrame {
        let json = try JSONSerialization.jsonObject(with: data, options: [])
        guard let array = json as? [[String: Any]] else {
            throw PandaSwiftError.ioError("Expected JSON array of objects")
        }
        return readJSONArray(array)
    }

    public static func readJSONString(_ content: String) throws -> DataFrame {
        guard let data = content.data(using: .utf8) else {
            throw PandaSwiftError.ioError("Invalid UTF-8 string")
        }
        return try readJSON(data)
    }

    private static func readJSONArray(_ array: [[String: Any]]) -> DataFrame {
        guard !array.isEmpty else { return DataFrame() }

        var allKeys = Set<String>()
        for record in array {
            for key in record.keys {
                allKeys.insert(key)
            }
        }
        let orderedKeys = Array(allKeys).sorted()

        var colScalars: [String: [PandasScalar]] = [:]
        for key in orderedKeys { colScalars[key] = [] }

        for record in array {
            for key in orderedKeys {
                if let val = record[key] {
                    if val is NSNull {
                        colScalars[key]!.append(.missing)
                    } else if let intVal = val as? Int {
                        colScalars[key]!.append(.int64(Int64(intVal)))
                    } else if let doubleVal = val as? Double {
                        colScalars[key]!.append(.float64(doubleVal))
                    } else if let boolVal = val as? Bool {
                        colScalars[key]!.append(.bool(boolVal))
                    } else if let strVal = val as? String {
                        colScalars[key]!.append(.string(strVal))
                    } else {
                        colScalars[key]!.append(.string(String(describing: val)))
                    }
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

    public func writeJSON(to path: String, pretty: Bool = false) throws {
        let data = try toJSONData(pretty: pretty)
        try data.write(to: URL(fileURLWithPath: path))
    }

    public func toJSONData(pretty: Bool = false) throws -> Data {
        var records: [[String: Any]] = []
        for i in 0..<rowCount {
            var record: [String: Any] = [:]
            for name in columnNames {
                let s = _columns[name]!.scalar(at: i)
                switch s {
                case .missing: record[name] = NSNull()
                case .int64(let v): record[name] = v
                case .int32(let v): record[name] = v
                case .float64(let v): record[name] = v
                case .float32(let v): record[name] = v
                case .bool(let v): record[name] = v
                case .string(let v): record[name] = v
                case .datetime(let v): record[name] = ISO8601DateFormatter().string(from: v)
                case .categorical(_, let cats, _):
                    record[name] = cats.joined(separator: ",")
                }
            }
            records.append(record)
        }
        let options: JSONSerialization.WritingOptions = pretty ? [.prettyPrinted, .sortedKeys] : [.sortedKeys]
        return try JSONSerialization.data(withJSONObject: records, options: options)
    }
}
