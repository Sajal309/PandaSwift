import Foundation

public struct PlotAccessor {
    private let series: AnySeries
    private let indexLabels: [String]
    private let name: String?
    private let columnNames: [String]?
    private let columns: [String: AnySeries]?

    init(series: AnySeries, index: Index) {
        self.series = series
        self.indexLabels = index.labels
        self.name = series.name
        self.columnNames = nil
        self.columns = nil
    }

    init(df: DataFrame) {
        self.series = AnySeries.fromScalars([])
        self.indexLabels = df.index.labels
        self.name = nil
        self.columnNames = df.columnNames
        self.columns = df._columns
    }

    public func line(title: String? = nil, xlabel: String? = nil, ylabel: String? = nil) -> String {
        let chart = ASCIIChart(width: 80, height: 24)

        if let cols = columns, let colNames = columnNames, cols.count >= 2 {
            let numericCols = colNames.filter { cols[$0]?.dtype.isNumeric ?? false }
            if numericCols.count >= 2 {
                let xCol = cols[numericCols[0]]!
                let yCol = cols[numericCols[1]]!
                let xVals = extractDoubles(xCol)
                let yVals = extractDoubles(yCol)
                return chart.line(x: xVals, y: yVals, title: title ?? "\(numericCols[1]) vs \(numericCols[0])", xlabel: xlabel ?? numericCols[0], ylabel: ylabel ?? numericCols[1])
            }
        }

        let vals = extractDoubles(series)
        let xVals = Array(0..<vals.count).map(Double.init)
        return chart.line(x: xVals, y: vals, title: title ?? name ?? "Series", xlabel: xlabel ?? "index", ylabel: ylabel ?? "value")
    }

    public func bar(title: String? = nil, horizontal: Bool = false) -> String {
        let chart = ASCIIChart(width: 80, height: 24)

        if let cols = columns, let colNames = columnNames {
            let numericCols = colNames.filter { cols[$0]?.dtype.isNumeric ?? false }
            if !numericCols.isEmpty {
                let firstCol = cols[numericCols[0]]!
                let vals = extractDoubles(firstCol)
                let labels = (0..<vals.count).map { indexLabels.indices.contains($0) ? indexLabels[$0] : String($0) }
                return chart.bar(labels: labels, values: vals, title: title ?? numericCols[0], horizontal: horizontal)
            }
        }

        let vals = extractDoubles(series)
        let labels = (0..<vals.count).map { indexLabels.indices.contains($0) ? indexLabels[$0] : String($0) }
        return chart.bar(labels: labels, values: vals, title: title ?? name ?? "Series", horizontal: horizontal)
    }

    public func hist(bins: Int = 10, title: String? = nil) -> String {
        let chart = ASCIIChart(width: 80, height: 30)

        var vals: [Double]
        if let cols = columns, let colNames = columnNames {
            vals = []
            for name in colNames {
                if let col = cols[name], col.dtype.isNumeric {
                    vals.append(contentsOf: extractDoubles(col))
                }
            }
            if vals.isEmpty {
                vals = extractDoubles(series)
            }
        } else {
            vals = extractDoubles(series)
        }

        return chart.hist(values: vals, bins: bins, title: title ?? name ?? "Histogram")
    }

    public func scatter(x: String? = nil, y: String? = nil, title: String? = nil) -> String {
        let chart = ASCIIChart(width: 80, height: 24)

        if let cols = columns, let xName = x, let yName = y,
           let xCol = cols[xName], let yCol = cols[yName] {
            let xVals = extractDoubles(xCol)
            let yVals = extractDoubles(yCol)
            return chart.scatter(x: xVals, y: yVals, title: title ?? "\(yName) vs \(xName)", xlabel: xName, ylabel: yName)
        }

        if let cols = columns, let colNames = columnNames {
            let numericCols = colNames.filter { cols[$0]?.dtype.isNumeric ?? false }
            if numericCols.count >= 2 {
                let xCol = cols[numericCols[0]]!
                let yCol = cols[numericCols[1]]!
                let xVals = extractDoubles(xCol)
                let yVals = extractDoubles(yCol)
                return chart.scatter(x: xVals, y: yVals, title: title ?? "\(numericCols[1]) vs \(numericCols[0])", xlabel: numericCols[0], ylabel: numericCols[1])
            }
        }

        let vals = extractDoubles(series)
        let xVals = Array(0..<vals.count).map(Double.init)
        return chart.scatter(x: xVals, y: vals, title: title ?? name ?? "Series", xlabel: "index", ylabel: "value")
    }

    private func extractDoubles(_ series: AnySeries) -> [Double] {
        (0..<series.count).compactMap { i in
            let s = series.scalar(at: i)
            return s.isMissing ? nil : s.doubleValue
        }
    }
}

extension Series where T: PandasNumeric {
    public var plot: PlotAccessor {
        PlotAccessor(series: toAnySeries(), index: index)
    }
}

extension Series {
    public var plotNum: PlotAccessor? {
        let anyS = toAnySeries()
        guard anyS.dtype.isNumeric else { return nil }
        return PlotAccessor(series: anyS, index: index)
    }
}

extension DataFrame {
    public var plot: PlotAccessor {
        PlotAccessor(df: self)
    }
}
