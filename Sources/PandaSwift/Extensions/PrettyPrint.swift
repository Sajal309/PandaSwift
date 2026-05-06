extension DataFrame {
    public func prettyPrint(maxRows: Int = 20, maxCols: Int = 10) -> String {
        guard !columnNames.isEmpty else { return "Empty DataFrame" }

        let cols = Array(columnNames.prefix(maxCols))
        let rows = Swift.min(rowCount, maxRows)

        var widths: [String: Int] = [:]
        let indexWidth = Swift.max(String(rowCount - 1).count, 5)
        widths["__index__"] = indexWidth

        for name in cols {
            var maxWidth = name.count
            for i in 0..<rows {
                let str = _columns[name]!.scalar(at: i).description
                maxWidth = Swift.max(maxWidth, str.count)
            }
            widths[name] = Swift.max(maxWidth, 4)
        }

        var lines: [String] = []
        let indexPadding = String(repeating: " ", count: indexWidth)
        var header = indexPadding + " |"
        for name in cols {
            header += " " + name.padded(to: widths[name]!) + " |"
        }
        lines.append(header)

        var sep = String(repeating: "-", count: indexWidth) + "-+"
        for name in cols {
            sep += String(repeating: "-", count: widths[name]! + 2) + "+"
        }
        lines.append(sep)

        for i in 0..<rows {
            var row = String(i).padded(to: indexWidth) + " |"
            for name in cols {
                let str = _columns[name]!.scalar(at: i).description
                row += " " + str.padded(to: widths[name]!) + " |"
            }
            lines.append(row)
        }

        if rowCount > maxRows {
            lines.append("... \(rowCount - maxRows) more rows")
        }
        if columnNames.count > maxCols {
            lines.append("... \(columnNames.count - maxCols) more columns")
        }

        lines.append("[\(rowCount) rows x \(colCount) columns]")
        return lines.joined(separator: "\n")
    }
}

extension String {
    func padded(to length: Int) -> String {
        if count >= length { return self }
        return self + String(repeating: " ", count: length - count)
    }
}
