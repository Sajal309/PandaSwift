import Foundation
#if os(macOS)
import AppKit
#endif

public enum DictOrient: String {
    case dict
    case list
    case series
    case split
    case records
    case index
}

extension DataFrame {

    public func toDict(orient: DictOrient = .dict) -> [String: Any] {
        switch orient {
        case .dict:
            return toDictMapping()
        case .list:
            return toDictList()
        case .series:
            return toDictSeries()
        case .split:
            return toSplitDict()
        case .records:
            return ["records": toRecordsInternal()]
        case .index:
            return toIndexDict()
        }
    }

    private func toDictMapping() -> [String: Any] {
        var result: [String: Any] = [:]
        for name in columnNames {
            guard let col = _columns[name] else { continue }
            var values: [Any] = []
            for i in 0..<col.count {
                values.append(scalarToAny(col.scalar(at: i)))
            }
            result[name] = values
        }
        return result
    }

    private func toDictList() -> [String: Any] {
        var result: [String: Any] = [:]
        for name in columnNames {
            guard let col = _columns[name] else { continue }
            var values: [Any] = []
            for i in 0..<col.count {
                values.append(scalarToAny(col.scalar(at: i)))
            }
            result[name] = values
        }
        return result
    }

    private func toDictSeries() -> [String: Any] {
        var result: [String: Any] = [:]
        for name in columnNames {
            guard let col = _columns[name] else { continue }
            var series: [Any] = []
            for i in 0..<col.count {
                series.append(scalarToAny(col.scalar(at: i)))
            }
            result[name] = series
        }
        return result
    }

    private func toSplitDict() -> [String: Any] {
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

    private func toIndexDict() -> [String: Any] {
        var result: [String: Any] = [:]
        for i in 0..<rowCount {
            var row: [String: Any] = [:]
            for name in columnNames {
                row[name] = scalarToAny(_columns[name]!.scalar(at: i))
            }
            result[index.label(at: i)] = row
        }
        return result
    }

    public func toRecordsArray() -> [[String: Any]] {
        var records: [[String: Any]] = []
        for i in 0..<rowCount {
            var record: [String: Any] = [:]
            for name in columnNames {
                record[name] = scalarToAny(_columns[name]!.scalar(at: i))
            }
            records.append(record)
        }
        return records
    }

    public func toRecords() -> [[String: Any]] {
        return toRecordsArray()
    }

    public func toRecords<T: Decodable>(as type: T.Type) throws -> [T] {
        let records = toRecordsInternal()
        let data = try JSONSerialization.data(withJSONObject: records)
        return try JSONDecoder().decode([T].self, from: data)
    }

    public func toMarkdown(index: Bool = true, floatFormat: String = "%.6g") -> String {
        guard !columnNames.isEmpty else { return "Empty DataFrame" }

        var lines: [String] = []

        var header = "|"
        if index { header += " |" }
        for name in columnNames {
            header += " \(name) |"
        }
        lines.append(header)

        var sep = "|"
        if index { sep += "---|" }
        for _ in columnNames {
            sep += " --- |"
        }
        lines.append(sep)

        for i in 0..<rowCount {
            var row = "|"
            if index { row += " \(self.index.label(at: i)) |" }
            for name in columnNames {
                let s = _columns[name]!.scalar(at: i)
                let cell = formatMarkdownCell(s, floatFormat: floatFormat)
                row += " \(cell) |"
            }
            lines.append(row)
        }

        return lines.joined(separator: "\n")
    }

    private func formatMarkdownCell(_ s: PandasScalar, floatFormat: String) -> String {
        switch s {
        case .missing: return "NaN"
        case .float64(let v):
            if v.isNaN { return "NaN" }
            return String(format: floatFormat, v)
        case .float32(let v):
            if v.isNaN { return "NaN" }
            return String(format: floatFormat, Double(v))
        case .int64(let v): return String(v)
        case .int32(let v): return String(v)
        case .bool(let v): return String(v)
        case .string(let v): return v
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .categorical(_, let cats, _): return cats.joined(separator: ",")
        }
    }

    public func toHTML(
        classes: String = "dataframe",
        border: Int = 1,
        index: Bool = true,
        maxRows: Int? = nil
    ) -> String {
        guard !columnNames.isEmpty else { return "<table></table>" }

        var lines: [String] = []
        lines.append("<table class=\"\(classes)\" border=\"\(border)\">")

        lines.append("<thead><tr>")
        if index { lines.append("<th></th>") }
        for name in columnNames {
            lines.append("<th>\(escapeHTML(name))</th>")
        }
        lines.append("</tr></thead>")

        let showRows = maxRows ?? rowCount
        lines.append("<tbody>")
        for i in 0..<showRows {
            lines.append("<tr>")
            if index {
                lines.append("<th>\(escapeHTML(self.index.label(at: i)))</th>")
            }
            for name in columnNames {
                let s = _columns[name]!.scalar(at: i)
                let cell = formatHTMLCell(s)
                lines.append("<td>\(cell)</td>")
            }
            lines.append("</tr>")
        }
        if let max = maxRows, max < rowCount {
            lines.append("<tr><td colspan=\"\(colCount + (index ? 1 : 0))\" style=\"text-align:center\">... \(rowCount - max) more rows</td></tr>")
        }
        lines.append("</tbody>")

        lines.append("</table>")
        return lines.joined(separator: "\n")
    }

    private func escapeHTML(_ str: String) -> String {
        str.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
    }

    private func formatHTMLCell(_ s: PandasScalar) -> String {
        switch s {
        case .missing: return "NaN"
        case .float64(let v):
            if v.isNaN { return "NaN" }
            return String(v)
        case .float32(let v):
            if v.isNaN { return "NaN" }
            return String(v)
        case .int64(let v): return String(v)
        case .int32(let v): return String(v)
        case .bool(let v): return String(v)
        case .string(let v): return escapeHTML(v)
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .categorical(_, let cats, _): return cats.joined(separator: ",")
        }
    }

    public func toLatex(
        index: Bool = true,
        columnFormat: String? = nil,
        caption: String? = nil,
        label: String? = nil,
        position: String = "htbp",
        escape: Bool = true,
        floatFormat: String = "%.6g"
    ) -> String {
        var lines: [String] = []
        let colCount = columnNames.count + (index ? 1 : 0)
        let fmt = columnFormat ?? String(repeating: "c", count: colCount)

        lines.append("\\begin{table}[\(position)]")
        if let cap = caption { lines.append("  \\caption{\(escape ? escapeLatex(cap) : cap)}") }
        if let lbl = label { lines.append("  \\label{\(lbl)}") }
        lines.append("  \\begin{tabular}{\(fmt)}")
        lines.append("    \\toprule")

        var header = ""
        if index { header += " & " }
        header += columnNames.map { escapeLatex($0) }.joined(separator: " & ")
        lines.append("    \(header) \\\\")
        lines.append("    \\midrule")

        for i in 0..<rowCount {
            var row = ""
            if index { row += "\(escapeLatex(self.index.label(at: i))) & " }
            let cells = columnNames.map { name -> String in
                let s = _columns[name]!.scalar(at: i)
                return formatLatexCell(s, floatFormat: floatFormat, escape: escape)
            }
            row += cells.joined(separator: " & ")
            row += " \\\\"
            lines.append("    \(row)")
        }

        lines.append("    \\bottomrule")
        lines.append("  \\end{tabular}")
        lines.append("\\end{table}")

        return lines.joined(separator: "\n")
    }

    private func formatLatexCell(_ s: PandasScalar, floatFormat: String, escape: Bool) -> String {
        switch s {
        case .missing: return "NaN"
        case .float64(let v):
            if v.isNaN { return "NaN" }
            return String(format: floatFormat, v)
        case .float32(let v):
            if v.isNaN { return "NaN" }
            return String(format: floatFormat, Double(v))
        case .int64(let v): return String(v)
        case .int32(let v): return String(v)
        case .bool(let v): return String(v)
        case .string(let v): return escape ? escapeLatex(v) : v
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .categorical(_, let cats, _): return cats.joined(separator: ",")
        }
    }

    private func escapeLatex(_ str: String) -> String {
        str.replacingOccurrences(of: "\\", with: "\\textbackslash ")
            .replacingOccurrences(of: "&", with: "\\&")
            .replacingOccurrences(of: "%", with: "\\%")
            .replacingOccurrences(of: "$", with: "\\$")
            .replacingOccurrences(of: "#", with: "\\#")
            .replacingOccurrences(of: "_", with: "\\_")
            .replacingOccurrences(of: "{", with: "\\{")
            .replacingOccurrences(of: "}", with: "\\}")
            .replacingOccurrences(of: "~", with: "\\textasciitilde ")
            .replacingOccurrences(of: "^", with: "\\textasciicircum ")
    }

    #if os(macOS)
    public func toClipboard(header: Bool = true, index: Bool = false) {
        var lines: [String] = []
        if header {
            var hdr: [String] = []
            if index { hdr.append("") }
            hdr.append(contentsOf: columnNames)
            lines.append(hdr.joined(separator: "\t"))
        }
        for i in 0..<rowCount {
            var row: [String] = []
            if index { row.append(self.index.label(at: i)) }
            for name in columnNames {
                let s = _columns[name]!.scalar(at: i)
                switch s {
                case .missing: row.append("NA")
                case .float64(let v): row.append(v.isNaN ? "NaN" : String(v))
                case .float32(let v): row.append(v.isNaN ? "NaN" : String(v))
                default: row.append(s.description)
                }
            }
            lines.append(row.joined(separator: "\t"))
        }
        let text = lines.joined(separator: "\n")
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
    #endif

    private func scalarToAny(_ s: PandasScalar) -> Any {
        switch s {
        case .missing: return NSNull()
        case .int64(let v): return v
        case .int32(let v): return v
        case .float64(let v): return v.isNaN ? NSNull() : v
        case .float32(let v): return v.isNaN ? NSNull() : v
        case .bool(let v): return v
        case .string(let v): return v
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .categorical(_, let cats, _): return cats.joined(separator: ",")
        }
    }

    private func toRecordsInternal() -> [[String: Any]] {
        var records: [[String: Any]] = []
        for i in 0..<rowCount {
            var record: [String: Any] = [:]
            for name in columnNames {
                record[name] = scalarToAny(_columns[name]!.scalar(at: i))
            }
            records.append(record)
        }
        return records
    }
}
