import Foundation

// MARK: - DataFrame info, memory_usage, properties

extension DataFrame {

    public var ndim: Int { 2 }

    public var size: Int { rowCount * colCount }

    public var empty: Bool { rowCount == 0 || colCount == 0 }

    public var axes: [Any] {
        [index.labels, _columnOrder]
    }

    public func memory_usage(deep: Bool = false) -> [String: Int] {
        var result: [String: Int] = [:]
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            var bytes: Int
            switch col.dtype {
            case .int64: bytes = col.count * 8
            case .int32: bytes = col.count * 4
            case .float64: bytes = col.count * 8
            case .float32: bytes = col.count * 4
            case .bool: bytes = col.count * 1
            case .string:
                bytes = (0..<col.count).reduce(0) { acc, i in
                    acc + (col.scalar(at: i).stringValue?.utf8.count ?? 0)
                }
            case .datetime: bytes = col.count * 8
            case .categorical:
                bytes = col.count * 8
                if deep {
                    let cats = col.toValues().compactMap { $0.categoricalCategories }.first ?? []
                    bytes += cats.reduce(0) { $0 + $1.utf8.count }
                }
            case .object: bytes = col.count * 8
            }
            result[name] = bytes
        }
        if deep {
            let idxBytes = index.labels.reduce(0) { $0 + $1.utf8.count }
            result["Index"] = idxBytes
        }
        return result
    }

    public func info() -> String {
        var lines: [String] = []
        lines.append("<DataFrame>")
        lines.append("Rows: \(rowCount), Columns: \(colCount)")
        lines.append("")

        let header = padRight("Column", 20) + padRight("Dtype", 12) + "Non-Null"
        lines.append(header)
        lines.append(String(repeating: "-", count: 44))

        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            let naMask = col.isna()
            let nonNull = naMask.filter { !$0 }.count
            let dtypeStr = String(describing: col.dtype)
            lines.append(padRight(name, 20) + padRight(dtypeStr, 12) + "\(nonNull)")
        }

        lines.append("")
        let mem = memory_usage(deep: true)
        let totalMem = mem.values.reduce(0, +)
        let memStr = totalMem < 1024 ? "\(totalMem) B" :
                     totalMem < 1024*1024 ? "\(totalMem/1024) KB" :
                     "\(totalMem/(1024*1024)) MB"
        lines.append("Memory: \(memStr)")

        return lines.joined(separator: "\n")
    }

    private func padRight(_ s: String, _ width: Int) -> String {
        if s.count >= width { return String(s.prefix(width)) }
        return s + String(repeating: " ", count: width - s.count)
    }
}
