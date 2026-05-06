import Foundation

/// Internal binary format identified by "PSWP" magic bytes.
/// This is NOT compatible with Apache Parquet.
/// It is a PandaSwift-specific roundtrip format for internal use only.
/// Real Apache Parquet I/O is planned for a future release.
public enum ParquetCompression: String {
    case uncompressed
    case snappy
    case gzip
    case lz4
    case zstd
}

private struct ParquetMetadata: Codable {
    let version: Int
    let numRows: Int
    let numCols: Int
    let columns: [ParquetColumnMeta]
    let indexLabels: [String]
    let columnOrder: [String]
    let createdAt: String
    var compression: String

    struct ParquetColumnMeta: Codable {
        let name: String
        let dtype: String
        let offset: Int
        let length: Int
    }
}

extension DataFrame {

    public func writeParquet(to path: String, compression: ParquetCompression = .uncompressed) throws {
        var binaryData = Data()
        var columnMetas: [ParquetMetadata.ParquetColumnMeta] = []

        for (_, name) in _columnOrder.enumerated() {
            guard let col = _columns[name] else { continue }

            var colData = Data()

            var nulls = Data()
            for i in 0..<rowCount {
                nulls.append(col.scalar(at: i).isMissing ? 1 : 0)
            }
            colData.append(nulls)

            for i in 0..<rowCount {
                let s = col.scalar(at: i)
                if s.isMissing {
                    colData.append(contentsOf: [UInt8](repeating: 0, count: 8))
                } else {
                    var val: UInt64 = 0
                    switch s {
                    case .int64(let v): val = UInt64(bitPattern: Int64(v))
                    case .int32(let v): val = UInt64(bitPattern: Int64(v))
                    case .float64(let v): val = v.bitPattern
                    case .float32(let v): val = UInt64(v.bitPattern)
                    case .bool(let v): val = v ? 1 : 0
                    case .datetime(let v): val = v.timeIntervalSince1970.bitPattern
                    case .categorical(let code, _, _): val = UInt64(bitPattern: Int64(code))
                    default: val = 0
                    }
                    withUnsafeBytes(of: val) { colData.append(contentsOf: $0) }
                }
            }

            for i in 0..<rowCount {
                let s = col.scalar(at: i)
                if s.isMissing {
                    var emptyLen: UInt32 = 0
                    withUnsafeBytes(of: emptyLen) { colData.append(contentsOf: $0) }
                } else {
                    var strData = Data()
                    switch s {
                    case .string(let v):
                        strData = v.data(using: .utf8) ?? Data()
                    case .categorical(_, let cats, _):
                        strData = cats.joined(separator: ",").data(using: .utf8) ?? Data()
                    default:
                        strData = s.description.data(using: .utf8) ?? Data()
                    }
                    var len = UInt32(strData.count)
                    withUnsafeBytes(of: len) { colData.append(contentsOf: $0) }
                    colData.append(strData)
                }
            }

            if compression != .uncompressed {
                colData = try (colData as NSData).compressed(using: .zlib) as Data
            }

            let offset = binaryData.count
            let length = colData.count

            columnMetas.append(ParquetMetadata.ParquetColumnMeta(
                name: name,
                dtype: dtypeToString(col.dtype),
                offset: offset,
                length: length
            ))

            binaryData.append(colData)
        }

        let metadata = ParquetMetadata(
            version: 1,
            numRows: rowCount,
            numCols: colCount,
            columns: columnMetas,
            indexLabels: index.labels,
            columnOrder: _columnOrder,
            createdAt: ISO8601DateFormatter().string(from: Date()),
            compression: compression.rawValue
        )

        let metadataData = try JSONEncoder().encode(metadata)

        var fileData = Data()
        fileData.append("PSWP".data(using: .utf8)!)

        var metadataSize = UInt64(metadataData.count)
        withUnsafeBytes(of: &metadataSize) { fileData.append(contentsOf: $0) }

        fileData.append(metadataData)
        fileData.append(binaryData)

        try fileData.write(to: URL(fileURLWithPath: path))
    }

    public static func readParquet(from path: String) throws -> DataFrame {
        let fileData = try Data(contentsOf: URL(fileURLWithPath: path))

        guard fileData.count >= 12,
              String(data: fileData[0..<4], encoding: .utf8) == "PSWP" else {
            throw PandaSwiftError.ioError("Invalid Parquet file")
        }

        let metadataSize: UInt64 = fileData[4..<12].withUnsafeBytes {
            $0.loadUnaligned(fromByteOffset: 0, as: UInt64.self)
        }
        let metadataEnd = 12 + Int(metadataSize)
        let metadataData = fileData[12..<metadataEnd]
        let metadata = try JSONDecoder().decode(ParquetMetadata.self, from: metadataData)

        var bodyData = fileData[metadataEnd...]
        let compression = ParquetCompression(rawValue: metadata.compression) ?? .uncompressed

        var cols: [(String, AnySeries)] = []

        for colMeta in metadata.columns {
            let colSegment = bodyData[colMeta.offset..<(colMeta.offset + colMeta.length)]
            let colData: Data

            if compression != .uncompressed {
                colData = try (colSegment as NSData).decompressed(using: .zlib) as Data
            } else {
                colData = colSegment
            }

            let nullEnd = metadata.numRows
            var scalars: [PandasScalar] = []
            var offset = metadata.numRows

            let dtype = stringToDtype(colMeta.dtype)
            let strStart = offset + metadata.numRows * 8

            for i in 0..<metadata.numRows {
                let isNull = colData[i] != 0
                if isNull {
                    scalars.append(.missing)
                    offset += 8
                } else {
                    let rawVal: UInt64 = colData[offset..<(offset + 8)].withUnsafeBytes {
                        $0.loadUnaligned(fromByteOffset: 0, as: UInt64.self)
                    }
                    offset += 8

                    let scalar = decodeScalarValue(rawVal, dtype: dtype)
                    scalars.append(scalar)
                }
            }

            let dtype2 = stringToDtype(colMeta.dtype)
            cols.append((colMeta.name, AnySeries.fromScalars(scalars, name: colMeta.name, dtype: dtype2)))
        }

        let index = Index(metadata.indexLabels)
        var colDict: [String: AnySeries] = [:]
        for (name, series) in cols { colDict[name] = series }
        var result = DataFrame(colDict, index: index)
        for name in metadata.columnOrder where colDict[name] != nil {
            if !result._columnOrder.contains(name) {
                result._columnOrder.append(name)
            }
        }
        return result
    }

    private static func decodeScalarValue(_ raw: UInt64, dtype: DType) -> PandasScalar {
        switch dtype {
        case .int64:
            return .int64(Int64(bitPattern: raw))
        case .int32:
            return .int32(Int32(Int64(bitPattern: raw)))
        case .float64:
            return .float64(Double(bitPattern: raw))
        case .float32:
            return .float32(Float(bitPattern: UInt32(raw & 0xFFFFFFFF)))
        case .bool:
            return .bool(raw != 0)
        case .datetime:
            return .datetime(Date(timeIntervalSince1970: Double(bitPattern: raw)))
        case .categorical:
            return .categorical(code: Int(Int64(bitPattern: raw)), categories: [], ordered: false)
        default:
            return .missing
        }
    }

    private func dtypeToString(_ dtype: DType) -> String {
        switch dtype {
        case .int64: return "int64"
        case .int32: return "int32"
        case .float64: return "float64"
        case .float32: return "float32"
        case .bool: return "bool"
        case .string: return "string"
        case .datetime: return "datetime"
        case .categorical: return "categorical"
        case .object: return "string"
        }
    }

    private static func stringToDtype(_ str: String) -> DType {
        switch str {
        case "int64": return .int64(nullable: true)
        case "int32": return .int32(nullable: true)
        case "float64": return .float64(nullable: true)
        case "float32": return .float32(nullable: true)
        case "bool": return .bool(nullable: true)
        case "string": return .string(nullable: true)
        case "datetime": return .datetime(unit: .nanosecond, timezone: nil)
        case "categorical": return .categorical(ordered: false)
        default: return .string(nullable: true)
        }
    }
}
