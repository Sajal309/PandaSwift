import Foundation

// MARK: - All marker for loc

public struct LocAll {}
public let locAll = LocAll()

// MARK: - DataFrameLoc

public struct DataFrameLoc {
    private let df: DataFrame

    public init(_ df: DataFrame) { self.df = df }

    // MARK: Single-argument accessors

    public subscript(label: String) -> [String: PandasScalar] {
        guard let pos = df.index.position(for: label) else {
            return [:]
        }
        var dict: [String: PandasScalar] = [:]
        for name in df.columnNames {
            if let col = df[name] {
                dict[name] = col.scalar(at: pos)
            }
        }
        return dict
    }

    public subscript(labels: [String]) -> DataFrame {
        var allPositions: [Int] = []
        var resultLabels: [String] = []
        for label in labels {
            let positions = df.index.allPositions(for: label)
            allPositions.append(contentsOf: positions)
            resultLabels.append(contentsOf: positions.map { df.index.label(at: $0) })
        }
        guard !allPositions.isEmpty else { return DataFrame() }
        var cols: [(String, AnySeries)] = []
        for name in df.columnNames {
            if let col = df[name] {
                cols.append((name, col.take(allPositions)))
            }
        }
        return DataFrame(cols: cols, index: Index(resultLabels))
    }

    public subscript(slice: ClosedRange<String>) -> DataFrame {
        guard let start = df.index.position(for: slice.lowerBound),
              let end = df.index.position(for: slice.upperBound) else {
            return DataFrame()
        }
        let lower = Swift.min(start, end)
        let upper = Swift.max(start, end)
        let positions = Array(lower...upper)
        var cols: [(String, AnySeries)] = []
        for name in df.columnNames {
            if let col = df[name] {
                cols.append((name, col.take(positions)))
            }
        }
        let newLabels = positions.map { df.index.label(at: $0) }
        return DataFrame(cols: cols, index: Index(newLabels))
    }

    public subscript(mask: [Bool]) -> DataFrame {
        df[mask]
    }

    public func callAsFunction(_ callable: (DataFrame) -> [Bool]) -> DataFrame {
        let mask = callable(df)
        return df[mask]
    }

    // MARK: Two-argument accessors

    public subscript(row: String, col: String) -> PandasScalar {
        guard let pos = df.index.position(for: row),
              let series = df[col] else {
            return .missing
        }
        return series.scalar(at: pos)
    }

    public subscript(row: [String], col: String) -> AnySeries {
        guard let series = df[col] else {
            return AnySeries.fromScalars([], name: col)
        }
        var positions: [Int] = []
        for label in row {
            positions.append(contentsOf: df.index.allPositions(for: label))
        }
        guard !positions.isEmpty else {
            return AnySeries.fromScalars([], name: col)
        }
        return series.take(positions)
    }

    public subscript(row: String, col: [String]) -> [String: PandasScalar] {
        guard let pos = df.index.position(for: row) else { return [:] }
        var dict: [String: PandasScalar] = [:]
        for name in col {
            dict[name] = df[name]?.scalar(at: pos) ?? .missing
        }
        return dict
    }

    public subscript(row: [String], col: [String]) -> DataFrame {
        var allPositions: [Int] = []
        var resultLabels: [String] = []
        for label in row {
            let positions = df.index.allPositions(for: label)
            allPositions.append(contentsOf: positions)
            resultLabels.append(contentsOf: positions.map { df.index.label(at: $0) })
        }
        guard !allPositions.isEmpty else { return DataFrame() }
        var cols: [(String, AnySeries)] = []
        for name in col {
            if let series = df[name] {
                cols.append((name, series.take(allPositions)))
            }
        }
        return DataFrame(cols: cols, index: Index(resultLabels))
    }

    public subscript(row: ClosedRange<String>, col: String) -> AnySeries {
        guard let series = df[col] else {
            return AnySeries.fromScalars([], name: col)
        }
        guard let start = df.index.position(for: row.lowerBound),
              let end = df.index.position(for: row.upperBound) else {
            return AnySeries.fromScalars([], name: col)
        }
        let lower = Swift.min(start, end)
        let upper = Swift.max(start, end)
        return series.take(Array(lower...upper))
    }

    public subscript(row: ClosedRange<String>, col: [String]) -> DataFrame {
        guard let start = df.index.position(for: row.lowerBound),
              let end = df.index.position(for: row.upperBound) else {
            return DataFrame()
        }
        let lower = Swift.min(start, end)
        let upper = Swift.max(start, end)
        let positions = Array(lower...upper)
        var cols: [(String, AnySeries)] = []
        for name in col {
            if let series = df[name] {
                cols.append((name, series.take(positions)))
            }
        }
        let newLabels = positions.map { df.index.label(at: $0) }
        return DataFrame(cols: cols, index: Index(newLabels))
    }

    public subscript(row: ClosedRange<String>, col: ClosedRange<String>) -> DataFrame {
        guard let rowStart = df.index.position(for: row.lowerBound),
              let rowEnd = df.index.position(for: row.upperBound) else {
            return DataFrame()
        }
        let rowLower = Swift.min(rowStart, rowEnd)
        let rowUpper = Swift.max(rowStart, rowEnd)
        let rowPositions = Array(rowLower...rowUpper)

        let colStartIdx = df.columnNames.firstIndex(of: col.lowerBound)
        let colEndIdx = df.columnNames.firstIndex(of: col.upperBound)
        guard let cStart = colStartIdx, let cEnd = colEndIdx else { return DataFrame() }
        let cLower = Swift.min(cStart, cEnd)
        let cUpper = Swift.max(cStart, cEnd)
        let colNames = Array(df.columnNames[cLower...cUpper])

        var cols: [(String, AnySeries)] = []
        for name in colNames {
            if let series = df[name] {
                cols.append((name, series.take(rowPositions)))
            }
        }
        let newLabels = rowPositions.map { df.index.label(at: $0) }
        return DataFrame(cols: cols, index: Index(newLabels))
    }

    public subscript(row: [Bool], col: String) -> AnySeries {
        precondition(row.count == df.rowCount,
                     "Boolean mask must have same length as DataFrame rows")
        guard let series = df[col] else {
            return AnySeries.fromScalars([], name: col)
        }
        return series.filter(mask: row)
    }

    public subscript(row: [Bool], col: [String]) -> DataFrame {
        let filtered = df[row]
        return filtered[col]
    }

    public subscript(row: [Bool], col: ClosedRange<String>) -> DataFrame {
        let filtered = df[row]
        return filtered.loc[locAll, col]
    }

    // MARK: LocAll marker for rows

    public subscript(row: LocAll, col: String) -> AnySeries {
        df[col] ?? AnySeries.fromScalars([], name: col)
    }

    public subscript(row: LocAll, col: [String]) -> DataFrame {
        df[col]
    }

    public subscript(row: LocAll, col: ClosedRange<String>) -> DataFrame {
        let colStartIdx = df.columnNames.firstIndex(of: col.lowerBound)
        let colEndIdx = df.columnNames.firstIndex(of: col.upperBound)
        guard let cStart = colStartIdx, let cEnd = colEndIdx else { return DataFrame() }
        let cLower = Swift.min(cStart, cEnd)
        let cUpper = Swift.max(cStart, cEnd)
        return df[Array(df.columnNames[cLower...cUpper])]
    }

    public subscript(row: LocAll, col: LocAll) -> DataFrame {
        df
    }

    // MARK: LocAll marker for columns

    public subscript(row: String, col: LocAll) -> [String: PandasScalar] {
        self[row]
    }

    public subscript(row: [String], col: LocAll) -> DataFrame {
        self[row]
    }

    public subscript(row: ClosedRange<String>, col: LocAll) -> DataFrame {
        self[row]
    }

    public subscript(row: [Bool], col: LocAll) -> DataFrame {
        df[row]
    }
}

// MARK: - SeriesLoc

public struct SeriesLoc<T: PandasType> {
    private let series: Series<T>

    public init(_ series: Series<T>) { self.series = series }

    public subscript(label: String) -> T? {
        series[label]
    }

    public subscript(labels: [String]) -> Series<T> {
        let allScalars = series.scalars
        var newScalars: [PandasScalar] = []
        var newLabels: [String] = []
        for label in labels {
            let positions = series.positions(forLabel: label)
            for pos in positions {
                newScalars.append(allScalars[pos])
                newLabels.append(series.index.label(at: pos))
            }
        }
        return Series(storage: AnySeries.fromScalars(newScalars, name: series.name), index: Index(newLabels))
    }

    public subscript(slice: ClosedRange<String>) -> Series<T> {
        guard let start = series.index.position(for: slice.lowerBound),
              let end = series.index.position(for: slice.upperBound) else {
            return Series([], name: series.name)
        }
        let lower = Swift.min(start, end)
        let upper = Swift.max(start, end)
        let allScalars = series.scalars
        let positions = Array(lower...upper)
        let newScalars = positions.map { allScalars[$0] }
        let newLabels = positions.map { series.index.label(at: $0) }
        return Series(storage: AnySeries.fromScalars(newScalars, name: series.name), index: Index(newLabels))
    }

    public subscript(mask: [Bool]) -> Series<T> {
        precondition(mask.count == series.count, "Boolean mask must have same length as Series")
        let allScalars = series.scalars
        let indices = (0..<mask.count).filter { mask[$0] }
        let newScalars = indices.map { allScalars[$0] }
        let newLabels = indices.map { series.index.label(at: $0) }
        return Series(storage: AnySeries.fromScalars(newScalars, name: series.name), index: Index(newLabels))
    }

    public func callAsFunction(_ callable: (Series<T>) -> [Bool]) -> Series<T> {
        let mask = callable(series)
        return self[mask]
    }
}

// MARK: - DataFrame .loc extension

extension DataFrame {
    public var loc: DataFrameLoc {
        DataFrameLoc(self)
    }
}

// MARK: - Series .loc extension

extension Series {
    public var loc: SeriesLoc<T> {
        SeriesLoc(self)
    }
}
