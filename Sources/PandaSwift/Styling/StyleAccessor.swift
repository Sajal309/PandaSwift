import Foundation

public struct Styler {
    private var data: [[String]]
    private var columnNames: [String]
    private var indexLabels: [String]

    public init(df: DataFrame, floatFormat: String = "%.6g") {
        self.columnNames = df.columnNames
        self.indexLabels = df.index.labels
        self.data = []
        for i in 0..<df.rowCount {
            var row: [String] = []
            for name in df.columnNames {
                if let col = df[name] {
                    let s = col.scalar(at: i)
                    row.append(Styler.formatScalar(s, floatFormat: floatFormat))
                } else {
                    row.append("")
                }
            }
            self.data.append(row)
        }
    }

    private static func formatScalar(_ s: PandasScalar, floatFormat: String) -> String {
        switch s {
        case .missing: return "NaN"
        case .float64(let v): return v.isNaN ? "NaN" : String(format: floatFormat, v)
        case .float32(let v): return v.isNaN ? "NaN" : String(format: floatFormat, Double(v))
        case .int64(let v): return String(v)
        case .int32(let v): return String(v)
        case .bool(let v): return String(v)
        case .string(let v): return v
        case .datetime(let v): return ISO8601DateFormatter().string(from: v)
        case .categorical(_, let cats, _): return cats.joined(separator: ",")
        }
    }

    public func backgroundGradient(cmap: String = "viridis", axis: Int = 0) -> String {
        var html = "<style>"
        html += ".dataframe { border-collapse: collapse; font-family: monospace; }"
        html += ".dataframe th, .dataframe td { padding: 4px 8px; text-align: right; border: 1px solid #ccc; }"
        html += ".dataframe th { background-color: #f0f0f0; }"
        html += "</style>\n"

        html += "<table class=\"dataframe\">\n"
        html += "<thead><tr><th></th>"
        for name in columnNames { html += "<th>\(escapeHTML(name))</th>" }
        html += "</tr></thead>\n<tbody>\n"

        let numericCols: [Int] = columnNames.enumerated().compactMap { idx, _ in
            let hasNumeric = !data.isEmpty && Double(data[0][idx]) != nil
            return hasNumeric ? idx : nil
        }

        var colMinMax: [(min: Double, max: Double)] = []
        for col in numericCols {
            let vals = data.compactMap { Double($0[col]) }
            colMinMax.append((vals.min() ?? 0, vals.max() ?? 1))
        }

        for (rowIdx, row) in data.enumerated() {
            html += "<tr>"
            html += "<th>\(escapeHTML(indexLabels[rowIdx]))</th>"
            for (colIdx, cell) in row.enumerated() {
                if let numColIdx = numericCols.firstIndex(of: colIdx) {
                    let (minV, maxV) = colMinMax[numColIdx]
                    let range = Swift.max(maxV - minV, 1e-9)
                    var ratio: Double = 0.5
                    if let cellVal = Double(cell) {
                        ratio = (cellVal - minV) / range
                    }
                    let bgColor = gradientColor(ratio: ratio, cmap: cmap)
                    let textColor = ratio > 0.5 ? "white" : "black"
                    html += "<td style=\"background-color:\(bgColor);color:\(textColor)\">\(escapeHTML(cell))</td>"
                } else {
                    html += "<td>\(escapeHTML(cell))</td>"
                }
            }
            html += "</tr>\n"
        }
        html += "</tbody></table>"
        return html
    }

    public func highlightMax(color: String = "yellow", axis: Int = 0) -> String {
        var html = "<style>"
        html += ".dataframe { border-collapse: collapse; font-family: monospace; }"
        html += ".dataframe th, .dataframe td { padding: 4px 8px; text-align: right; border: 1px solid #ccc; }"
        html += ".dataframe th { background-color: #f0f0f0; }"
        html += "</style>\n"

        html += "<table class=\"dataframe\">\n"
        html += "<thead><tr><th></th>"
        for name in columnNames { html += "<th>\(escapeHTML(name))</th>" }
        html += "</tr></thead>\n<tbody>\n"

        let numericCols: [Int] = columnNames.enumerated().compactMap { idx, _ in
            let hasNumeric = !data.isEmpty && Double(data[0][idx]) != nil
            return hasNumeric ? idx : nil
        }

        var colMaxIndex: [Int: Int] = [:]
        for col in numericCols {
            var maxVal = -Double.infinity
            var maxIdx = -1
            for (rowIdx, row) in data.enumerated() {
                if let v = Double(row[col]), v > maxVal {
                    maxVal = v
                    maxIdx = rowIdx
                }
            }
            colMaxIndex[col] = maxIdx
        }

        for (rowIdx, row) in data.enumerated() {
            html += "<tr>"
            html += "<th>\(escapeHTML(indexLabels[rowIdx]))</th>"
            for (colIdx, cell) in row.enumerated() {
                if colMaxIndex[colIdx] == rowIdx {
                    html += "<td style=\"background-color:\(color)\">\(escapeHTML(cell))</td>"
                } else {
                    html += "<td>\(escapeHTML(cell))</td>"
                }
            }
            html += "</tr>\n"
        }
        html += "</tbody></table>"
        return html
    }

    public func highlightMin(color: String = "lightblue", axis: Int = 0) -> String {
        var html = "<style>"
        html += ".dataframe { border-collapse: collapse; font-family: monospace; }"
        html += ".dataframe th, .dataframe td { padding: 4px 8px; text-align: right; border: 1px solid #ccc; }"
        html += ".dataframe th { background-color: #f0f0f0; }"
        html += "</style>\n"

        html += "<table class=\"dataframe\">\n"
        html += "<thead><tr><th></th>"
        for name in columnNames { html += "<th>\(escapeHTML(name))</th>" }
        html += "</tr></thead>\n<tbody>\n"

        let numericCols: [Int] = columnNames.enumerated().compactMap { idx, _ in
            let hasNumeric = !data.isEmpty && Double(data[0][idx]) != nil
            return hasNumeric ? idx : nil
        }

        var colMinIndex: [Int: Int] = [:]
        for col in numericCols {
            var minVal = Double.infinity
            var minIdx = -1
            for (rowIdx, row) in data.enumerated() {
                if let v = Double(row[col]), v < minVal {
                    minVal = v
                    minIdx = rowIdx
                }
            }
            colMinIndex[col] = minIdx
        }

        for (rowIdx, row) in data.enumerated() {
            html += "<tr>"
            html += "<th>\(escapeHTML(indexLabels[rowIdx]))</th>"
            for (colIdx, cell) in row.enumerated() {
                if colMinIndex[colIdx] == rowIdx {
                    html += "<td style=\"background-color:\(color)\">\(escapeHTML(cell))</td>"
                } else {
                    html += "<td>\(escapeHTML(cell))</td>"
                }
            }
            html += "</tr>\n"
        }
        html += "</tbody></table>"
        return html
    }

    public func format(formatter: [String: String]) -> Styler {
        var newData = data
        for (colName, fmt) in formatter {
            guard let colIdx = columnNames.firstIndex(of: colName) else { continue }
            for rowIdx in 0..<newData.count {
                if let num = Double(newData[rowIdx][colIdx]) {
                    newData[rowIdx][colIdx] = String(format: fmt, num)
                }
            }
        }
        var copy = self
        copy.data = newData
        return copy
    }

    public func setPrecision(_ decimals: Int) -> Styler {
        let fmt = "%.\(decimals)f"
        var formatter: [String: String] = [:]
        for name in columnNames { formatter[name] = fmt }
        return format(formatter: formatter)
    }

    public func render() -> String {
        var html = "<style>"
        html += ".dataframe { border-collapse: collapse; font-family: monospace; }"
        html += ".dataframe th, .dataframe td { padding: 4px 8px; text-align: right; border: 1px solid #ccc; }"
        html += ".dataframe th { background-color: #f0f0f0; }"
        html += "</style>\n"

        html += "<table class=\"dataframe\">\n"
        html += "<thead><tr><th></th>"
        for name in columnNames { html += "<th>\(escapeHTML(name))</th>" }
        html += "</tr></thead>\n<tbody>\n"

        for (rowIdx, row) in data.enumerated() {
            html += "<tr>"
            html += "<th>\(escapeHTML(indexLabels[rowIdx]))</th>"
            for cell in row {
                html += "<td>\(escapeHTML(cell))</td>"
            }
            html += "</tr>\n"
        }
        html += "</tbody></table>"
        return html
    }

    public func toMarkdown() -> String {
        var lines: [String] = []
        var header = "|"
        header += " |"
        for name in columnNames { header += " \(name) |" }
        lines.append(header)

        var sep = "|"
        sep += "---|"
        for _ in columnNames { sep += " --- |" }
        lines.append(sep)

        for (rowIdx, row) in data.enumerated() {
            var line = "| \(indexLabels[rowIdx]) |"
            for cell in row { line += " \(cell) |" }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }

    private func gradientColor(ratio: Double, cmap: String) -> String {
        let r: Int, g: Int, b: Int
        switch cmap.lowercased() {
        case "viridis":
            if ratio < 0.33 { r = 68; g = 1; b = 84 }
            else if ratio < 0.66 { r = 49; g = 104; b = 142 }
            else { r = 253; g = 231; b = 37 }
        case "blues":
            let v = Int(255 * (1 - ratio))
            r = v; g = v; b = 255
        case "reds":
            let v = Int(255 * (1 - ratio))
            r = 255; g = v; b = v
        case "greens":
            let v = Int(255 * (1 - ratio))
            r = v; g = 255; b = v
        case "coolwarm":
            if ratio < 0.5 {
                let v = Int(255 * (1 - 2 * ratio))
                r = v; g = v; b = 255
            } else {
                let v = Int(255 * (2 * ratio - 1))
                r = 255; g = 255 - v; b = 255 - v
            }
        default:
            let v = Int(255 * ratio)
            r = v + Int(68 * (1 - ratio))
            g = Int(1 + 230 * ratio)
            b = Int(84 + (37 - 84) * ratio)
        }
        return String(format: "#%02X%02X%02X", r, g, b)
    }

    private func escapeHTML(_ str: String) -> String {
        str.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}

extension DataFrame {
    public var style: Styler {
        Styler(df: self)
    }

    public func styled(floatFormat: String = "%.6g") -> Styler {
        Styler(df: self, floatFormat: floatFormat)
    }
}
