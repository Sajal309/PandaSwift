import Foundation

public struct ASCIIChart {
    public let width: Int
    public let height: Int

    public init(width: Int = 80, height: Int = 24) {
        self.width = width
        self.height = height
    }

    public func line(x: [Double], y: [Double], title: String? = nil, xlabel: String? = nil, ylabel: String? = nil, color: Bool = false) -> String {
        guard x.count == y.count, !x.isEmpty else { return "No data" }

        let xMin = x.min() ?? 0
        let xMax = x.max() ?? 1
        let yMin = y.min() ?? 0
        let yMax = y.max() ?? 1

        let padX = (xMax - xMin) * 0.1
        let padY = (yMax - yMin) * 0.1
        let plotXMin = xMin - padX
        let plotXMax = xMax + padX
        let plotYMin = yMin - padY
        let plotYMax = yMax + padY

        let plotW = width - 10
        let plotH = height - 4

        var grid = [[Character]](repeating: [Character](repeating: " ", count: plotW), count: plotH)

        let yZeroRow = Int((plotYMax / (plotYMax - plotYMin)) * Double(plotH - 1))
        for row in 0..<plotH {
            for col in 0..<plotW {
                let isYZero = (yZeroRow >= 0 && yZeroRow < plotH && row == yZeroRow)
                let isFirstCol = col == 0
                if isYZero { grid[row][col] = Character("\(col % 5 == 0 ? "+" : "-")") }
                else if isFirstCol { grid[row][col] = "|" }
            }
        }

        for i in 0..<x.count {
            let col = Int(((x[i] - plotXMin) / (plotXMax - plotXMin)) * Double(plotW - 1))
            let row = plotH - 1 - Int(((y[i] - plotYMin) / (plotYMax - plotYMin)) * Double(plotH - 1))
            guard col >= 0, col < plotW, row >= 0, row < plotH else { continue }
            grid[row][col] = "*"
        }

        for i in 1..<x.count {
            let c1 = Int(((x[i-1] - plotXMin) / (plotXMax - plotXMin)) * Double(plotW - 1))
            let r1 = plotH - 1 - Int(((y[i-1] - plotYMin) / (plotYMax - plotYMin)) * Double(plotH - 1))
            let c2 = Int(((x[i] - plotXMin) / (plotXMax - plotXMin)) * Double(plotW - 1))
            let r2 = plotH - 1 - Int(((y[i] - plotYMin) / (plotYMax - plotYMin)) * Double(plotH - 1))
            drawLine(&grid, r1, c1, r2, c2)
        }

        var lines: [String] = []
        if let t = title { lines.append(String(repeating: " ", count: (width - t.count) / 2) + t) }
        lines.append(String(format: "%@ %@", String(repeating: " ", count: 9), String(format: "%g", plotYMax)))
        for row in 0..<plotH {
            let yVal = plotYMax - Double(row) * (plotYMax - plotYMin) / Double(plotH - 1)
            if row % (Swift.max(1, plotH / 8)) == 0 {
                let label = String(format: "%8.1f |", yVal)
                lines.append(label + String(grid[row]))
            } else {
                lines.append(String(repeating: " ", count: 9) + "|" + String(grid[row]))
            }
        }
        lines.append(String(format: "%@ %@", String(repeating: " ", count: 9), String(format: "%g", plotYMin)))
        let xAxisLine = String(repeating: " ", count: 10) + String(repeating: "-", count: plotW)
        lines.append(xAxisLine)
        let xMinStr = String(format: "%g", xMin)
        let xMaxStr = String(format: "%g", xMax)
        let paddingLeft = Swift.max(0, plotW/2 - xMinStr.count)
        let paddingRight = Swift.max(0, plotW/2 - xMaxStr.count)
        lines.append(String(repeating: " ", count: 10) + String(repeating: " ", count: paddingLeft) + xMinStr + xMaxStr + String(repeating: " ", count: paddingRight))
        if let xl = xlabel { lines.append(String(repeating: " ", count: (width - xl.count) / 2) + xl) }

        return lines.joined(separator: "\n")
    }

    public func bar(labels: [String], values: [Double], title: String? = nil, horizontal: Bool = false) -> String {
        guard labels.count == values.count, !values.isEmpty else { return "No data" }

        if horizontal {
            return horizontalBar(labels: labels, values: values, title: title)
        }
        return verticalBar(labels: labels, values: values, title: title)
    }

    private func verticalBar(labels: [String], values: [Double], title: String?) -> String {
        let maxVal = values.max() ?? 1
        let plotH = height - 4

        var lines: [String] = []
        if let t = title { lines.append(String(repeating: " ", count: (width - t.count) / 2) + t) }

        let barWidth = Swift.max(1, (width - 12) / labels.count)
        let maxBarH = plotH - 1

        for row in (0...maxBarH).reversed() {
            var line = String(format: "%8.1f |", maxVal * Double(row) / Double(maxBarH))
            for i in 0..<labels.count {
                let h = Int((values[i] / maxVal) * Double(maxBarH))
                if row < h {
                    let fill = String(repeating: "█", count: barWidth)
                    line += fill
                } else {
                    line += String(repeating: " ", count: barWidth)
                }
                if i < labels.count - 1 { line += " " }
            }
            lines.append(line)
        }

        var axisLine = String(repeating: " ", count: 9) + "+"
        for i in 0..<labels.count {
            axisLine += String(repeating: "-", count: barWidth)
            if i < labels.count - 1 { axisLine += "+" }
        }
        lines.append(axisLine)

        var labelLine = String(repeating: " ", count: 10)
        for i in 0..<labels.count {
            let truncated = String(labels[i].prefix(barWidth))
            labelLine += truncated.padded(to: barWidth)
            if i < labels.count - 1 { labelLine += " " }
        }
        lines.append(labelLine)

        return lines.joined(separator: "\n")
    }

    private func horizontalBar(labels: [String], values: [Double], title: String?) -> String {
        let maxVal = values.max() ?? 1
        let maxLabelLen = labels.map { $0.count }.max() ?? 10
        let barArea = width - maxLabelLen - 15

        var lines: [String] = []
        if let t = title { lines.append(t) }
        lines.append("")

        for i in 0..<labels.count {
            let barLen = Int((values[i] / maxVal) * Double(barArea))
            let bar = String(repeating: "█", count: barLen)
            let label = labels[i].padded(to: maxLabelLen)
            lines.append("\(label) |\(bar) \(String(format: "%.1f", values[i]))")
        }

        lines.append(String(repeating: "-", count: width))
        return lines.joined(separator: "\n")
    }

    public func hist(values: [Double], bins: Int = 10, title: String? = nil) -> String {
        guard !values.isEmpty else { return "No data" }
        let minVal = values.min() ?? 0
        let maxVal = values.max() ?? 1
        let binWidth = (maxVal - minVal) / Double(bins)

        var counts = [Int](repeating: 0, count: bins)
        for v in values {
            let idx = Swift.min(bins - 1, Swift.max(0, Int((v - minVal) / binWidth)))
            counts[idx] += 1
        }

        let maxCount = counts.max() ?? 1
        let plotW = width - 20

        var lines: [String] = []
        if let t = title { lines.append(String(repeating: " ", count: (width - t.count) / 2) + t) }
        lines.append("")

        for i in 0..<bins {
            let low = String(format: "%6.1f", minVal + Double(i) * binWidth)
            let high = String(format: "%6.1f", minVal + Double(i + 1) * binWidth)
            let barLen = Int((Double(counts[i]) / Double(maxCount)) * Double(plotW))
            let bar = String(repeating: "█", count: barLen)
            lines.append("\(low)-\(high) |\(bar) \(counts[i])")
        }

        lines.append(String(repeating: "-", count: width))
        return lines.joined(separator: "\n")
    }

    public func scatter(x: [Double], y: [Double], title: String? = nil, xlabel: String? = nil, ylabel: String? = nil) -> String {
        return line(x: x, y: y, title: title, xlabel: xlabel, ylabel: ylabel, color: false)
            .replacingOccurrences(of: "*", with: "●")
    }

    private func drawLine(_ grid: inout [[Character]], _ r1: Int, _ c1: Int, _ r2: Int, _ c2: Int) {
        let steps = Swift.max(abs(r2 - r1), abs(c2 - c1))
        guard steps > 0 else { return }
        for i in 0...steps {
            let r = r1 + (r2 - r1) * i / steps
            let c = c1 + (c2 - c1) * i / steps
            guard r >= 0, r < grid.count, c >= 0, c < grid[0].count else { continue }
            let existing = grid[r][c]
            if existing == " " || existing == "." { grid[r][c] = "." }
        }
    }
}
