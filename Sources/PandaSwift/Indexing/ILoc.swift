import Foundation

public struct DataFrameILoc {
    private let df: DataFrame

    public init(_ df: DataFrame) { self.df = df }

    private func validateRow(_ pos: Int) throws {
        guard pos >= 0, pos < df.rowCount else {
            throw PandaSwiftError.indexNotFound(
                "Row position \(pos) out of bounds for DataFrame with \(df.rowCount) rows"
            )
        }
    }

    private func validateColumn(_ pos: Int) throws {
        guard pos >= 0, pos < df.colCount else {
            throw PandaSwiftError.indexNotFound(
                "Column position \(pos) out of bounds for DataFrame with \(df.colCount) columns"
            )
        }
    }

    private func validateRowPositions(_ positions: [Int]) throws {
        for pos in positions {
            try validateRow(pos)
        }
    }

    private func validateColumnPositions(_ positions: [Int]) throws {
        for pos in positions {
            try validateColumn(pos)
        }
    }

    private func columnName(at pos: Int) throws -> String {
        try validateColumn(pos)
        return df._columnOrder[pos]
    }

    private func column(at pos: Int) throws -> AnySeries {
        let name = try columnName(at: pos)
        guard let col = df._columns[name] else {
            throw PandaSwiftError.columnNotFound("Column '\(name)' not found at position \(pos)")
        }
        return col
    }

    private func columnNames(at positions: [Int]) throws -> [String] {
        try positions.map { try columnName(at: $0) }
    }

    private func rangeAsPositions(_ range: Range<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(df.rowCount, range.upperBound)
        guard lower < upper else { return [] }
        return Array(lower..<upper)
    }

    private func closedRangeAsPositions(_ range: ClosedRange<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(df.rowCount - 1, range.upperBound)
        guard lower <= upper else { return [] }
        return Array(lower...upper)
    }

    private func partialRangeFromAsPositions(_ range: PartialRangeFrom<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        guard lower < df.rowCount else { return [] }
        return Array(lower..<df.rowCount)
    }

    private func partialRangeThroughAsPositions(_ range: PartialRangeThrough<Int>) -> [Int] {
        let upper = Swift.min(df.rowCount - 1, range.upperBound)
        guard 0 <= upper else { return [] }
        return Array(0...upper)
    }

    private func partialRangeUpToAsPositions(_ range: PartialRangeUpTo<Int>) -> [Int] {
        let upper = Swift.min(df.rowCount, range.upperBound)
        guard 0 < upper else { return [] }
        return Array(0..<upper)
    }

    private func resolveColumnRange(_ range: Range<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(df.colCount, range.upperBound)
        guard lower < upper else { return [] }
        return Array(lower..<upper)
    }

    private func resolveColumnClosedRange(_ range: ClosedRange<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(df.colCount - 1, range.upperBound)
        guard lower <= upper else { return [] }
        return Array(lower...upper)
    }

    private func buildDataFrame(rows: [Int], cols: [Int]) throws -> DataFrame {
        guard !rows.isEmpty else {
            let names = try columnNames(at: cols)
            return DataFrame(cols: names.map { ($0, AnySeries.fromScalars([], name: $0)) }, index: Index([String]()))
        }
        var colTuples: [(String, AnySeries)] = []
        for colPos in cols {
            let name = try columnName(at: colPos)
            guard let col = df._columns[name] else { continue }
            colTuples.append((name, col.take(rows)))
        }
        let newIndex = Index(rows.map { df.index.label(at: $0) })
        return DataFrame(cols: colTuples, index: newIndex)
    }

    private func buildDataFrame(mask: [Bool], cols: [Int]? = nil) throws -> DataFrame {
        let keepIndices = (0..<mask.count).filter { mask[$0] }
        let selectedCols: [Int]
        if let cols = cols {
            selectedCols = cols
        } else {
            selectedCols = Array(0..<df.colCount)
        }
        return try buildDataFrame(rows: keepIndices, cols: selectedCols)
    }

    // MARK: - Single-argument subscripts

    public subscript(pos: Int) -> [String: PandasScalar] {
        get throws {
            try validateRow(pos)
            var dict: [String: PandasScalar] = [:]
            for name in df._columnOrder {
                if let col = df._columns[name] {
                    dict[name] = col.scalar(at: pos)
                }
            }
            return dict
        }
    }

    public subscript(positions: [Int]) -> DataFrame {
        get throws {
            try validateRowPositions(positions)
            return try buildDataFrame(rows: positions, cols: Array(0..<df.colCount))
        }
    }

    public subscript(range: Range<Int>) -> DataFrame {
        get throws {
            let positions = rangeAsPositions(range)
            return try buildDataFrame(rows: positions, cols: Array(0..<df.colCount))
        }
    }

    public subscript(range: ClosedRange<Int>) -> DataFrame {
        get throws {
            let positions = closedRangeAsPositions(range)
            return try buildDataFrame(rows: positions, cols: Array(0..<df.colCount))
        }
    }

    public subscript(range: PartialRangeFrom<Int>) -> DataFrame {
        get throws {
            let positions = partialRangeFromAsPositions(range)
            return try buildDataFrame(rows: positions, cols: Array(0..<df.colCount))
        }
    }

    public subscript(range: PartialRangeThrough<Int>) -> DataFrame {
        get throws {
            let positions = partialRangeThroughAsPositions(range)
            return try buildDataFrame(rows: positions, cols: Array(0..<df.colCount))
        }
    }

    public subscript(range: PartialRangeUpTo<Int>) -> DataFrame {
        get throws {
            let positions = partialRangeUpToAsPositions(range)
            return try buildDataFrame(rows: positions, cols: Array(0..<df.colCount))
        }
    }

    public subscript(mask: [Bool]) -> DataFrame {
        get throws {
            guard mask.count == df.rowCount else {
                throw PandaSwiftError.shapeMismatch(
                    "Boolean mask length \(mask.count) must match DataFrame row count \(df.rowCount)"
                )
            }
            return try buildDataFrame(mask: mask)
        }
    }

    public func callAsFunction(_ callable: (DataFrame) -> [Bool]) throws -> DataFrame {
        let mask = callable(df)
        guard mask.count == df.rowCount else {
            throw PandaSwiftError.shapeMismatch(
                "Boolean mask length \(mask.count) must match DataFrame row count \(df.rowCount)"
            )
        }
        return try buildDataFrame(mask: mask)
    }

    // MARK: - Two-argument subscripts: (row, col)

    public subscript(row: Int, col: Int) -> PandasScalar {
        get throws {
            try validateRow(row)
            try validateColumn(col)
            let name = df._columnOrder[col]
            guard let column = df._columns[name] else {
                throw PandaSwiftError.columnNotFound(name)
            }
            return column.scalar(at: row)
        }
    }

    public subscript(row: Int, col: [Int]) -> [String: PandasScalar] {
        get throws {
            try validateRow(row)
            try validateColumnPositions(col)
            var dict: [String: PandasScalar] = [:]
            for c in col {
                let name = df._columnOrder[c]
                if let column = df._columns[name] {
                    dict[name] = column.scalar(at: row)
                }
            }
            return dict
        }
    }

    public subscript(row: [Int], col: Int) -> AnySeries {
        get throws {
            try validateRowPositions(row)
            let series = try column(at: col)
            return series.take(row)
        }
    }

    public subscript(row: [Int], col: [Int]) -> DataFrame {
        get throws {
            try validateRowPositions(row)
            try validateColumnPositions(col)
            return try buildDataFrame(rows: row, cols: col)
        }
    }

    public subscript(row: Range<Int>, col: Int) -> AnySeries {
        get throws {
            let series = try column(at: col)
            let positions = rangeAsPositions(row)
            return series.take(positions)
        }
    }

    public subscript(row: Range<Int>, col: [Int]) -> DataFrame {
        get throws {
            try validateColumnPositions(col)
            let positions = rangeAsPositions(row)
            return try buildDataFrame(rows: positions, cols: col)
        }
    }

    public subscript(row: Range<Int>, col: Range<Int>) -> DataFrame {
        get throws {
            let rowPositions = rangeAsPositions(row)
            let colPositions = resolveColumnRange(col)
            return try buildDataFrame(rows: rowPositions, cols: colPositions)
        }
    }

    public subscript(row: ClosedRange<Int>, col: Int) -> AnySeries {
        get throws {
            let series = try column(at: col)
            let positions = closedRangeAsPositions(row)
            return series.take(positions)
        }
    }

    public subscript(row: ClosedRange<Int>, col: [Int]) -> DataFrame {
        get throws {
            try validateColumnPositions(col)
            let positions = closedRangeAsPositions(row)
            return try buildDataFrame(rows: positions, cols: col)
        }
    }

    public subscript(row: ClosedRange<Int>, col: Range<Int>) -> DataFrame {
        get throws {
            let rowPositions = closedRangeAsPositions(row)
            let colPositions = resolveColumnRange(col)
            return try buildDataFrame(rows: rowPositions, cols: colPositions)
        }
    }

    public subscript(row: ClosedRange<Int>, col: ClosedRange<Int>) -> DataFrame {
        get throws {
            let rowPositions = closedRangeAsPositions(row)
            let colPositions = resolveColumnClosedRange(col)
            return try buildDataFrame(rows: rowPositions, cols: colPositions)
        }
    }

    public subscript(row: PartialRangeFrom<Int>, col: Int) -> AnySeries {
        get throws {
            let series = try column(at: col)
            let positions = partialRangeFromAsPositions(row)
            return series.take(positions)
        }
    }

    public subscript(row: PartialRangeFrom<Int>, col: [Int]) -> DataFrame {
        get throws {
            try validateColumnPositions(col)
            let positions = partialRangeFromAsPositions(row)
            return try buildDataFrame(rows: positions, cols: col)
        }
    }

    public subscript(row: PartialRangeFrom<Int>, col: Range<Int>) -> DataFrame {
        get throws {
            let rowPositions = partialRangeFromAsPositions(row)
            let colPositions = resolveColumnRange(col)
            return try buildDataFrame(rows: rowPositions, cols: colPositions)
        }
    }

    public subscript(row: PartialRangeThrough<Int>, col: Int) -> AnySeries {
        get throws {
            let series = try column(at: col)
            let positions = partialRangeThroughAsPositions(row)
            return series.take(positions)
        }
    }

    public subscript(row: PartialRangeThrough<Int>, col: [Int]) -> DataFrame {
        get throws {
            try validateColumnPositions(col)
            let positions = partialRangeThroughAsPositions(row)
            return try buildDataFrame(rows: positions, cols: col)
        }
    }

    public subscript(row: PartialRangeThrough<Int>, col: Range<Int>) -> DataFrame {
        get throws {
            let rowPositions = partialRangeThroughAsPositions(row)
            let colPositions = resolveColumnRange(col)
            return try buildDataFrame(rows: rowPositions, cols: colPositions)
        }
    }

    public subscript(row: PartialRangeUpTo<Int>, col: Int) -> AnySeries {
        get throws {
            let series = try column(at: col)
            let positions = partialRangeUpToAsPositions(row)
            return series.take(positions)
        }
    }

    public subscript(row: PartialRangeUpTo<Int>, col: [Int]) -> DataFrame {
        get throws {
            try validateColumnPositions(col)
            let positions = partialRangeUpToAsPositions(row)
            return try buildDataFrame(rows: positions, cols: col)
        }
    }

    public subscript(row: PartialRangeUpTo<Int>, col: Range<Int>) -> DataFrame {
        get throws {
            let rowPositions = partialRangeUpToAsPositions(row)
            let colPositions = resolveColumnRange(col)
            return try buildDataFrame(rows: rowPositions, cols: colPositions)
        }
    }

    // MARK: - Two-argument subscripts: (mask, col)
    // Mask+column access is supported via chaining: df.iloc[mask: boolMask]["colName"]
    // or df.iloc[mask: boolMask][["col1", "col2"]]
}

// MARK: - SeriesILoc

public struct SeriesILoc<T: PandasType> {
    private let series: Series<T>

    public init(_ series: Series<T>) { self.series = series }

    private func validatePos(_ pos: Int) throws {
        guard pos >= 0, pos < series.count else {
            throw PandaSwiftError.indexNotFound(
                "Position \(pos) out of bounds for Series with \(series.count) elements"
            )
        }
    }

    private func validatePositions(_ positions: [Int]) throws {
        for pos in positions {
            try validatePos(pos)
        }
    }

    private func positionsInRange(_ range: Range<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(series.count, range.upperBound)
        guard lower < upper else { return [] }
        return Array(lower..<upper)
    }

    private func positionsInClosedRange(_ range: ClosedRange<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(series.count - 1, range.upperBound)
        guard lower <= upper else { return [] }
        return Array(lower...upper)
    }

    private func positionsInPartialFrom(_ range: PartialRangeFrom<Int>) -> [Int] {
        let lower = Swift.max(0, range.lowerBound)
        guard lower < series.count else { return [] }
        return Array(lower..<series.count)
    }

    private func positionsInPartialThrough(_ range: PartialRangeThrough<Int>) -> [Int] {
        let upper = Swift.min(series.count - 1, range.upperBound)
        guard 0 <= upper else { return [] }
        return Array(0...upper)
    }

    private func positionsInPartialUpTo(_ range: PartialRangeUpTo<Int>) -> [Int] {
        let upper = Swift.min(series.count, range.upperBound)
        guard 0 < upper else { return [] }
        return Array(0..<upper)
    }

    private func buildSeries(from positions: [Int]) -> Series<T> {
        guard !positions.isEmpty else { return Series([], name: series.name) }
        let storage = series.toAnySeries()
        let taken = storage.take(positions)
        let newLabels = positions.map { series.index.label(at: $0) }
        return Series(storage: taken, index: Index(newLabels))
    }

    // MARK: - Subscripts

    public subscript(pos: Int) -> T {
        get throws {
            try validatePos(pos)
            return series.values[pos]
        }
    }

    public subscript(positions: [Int]) -> Series<T> {
        get throws {
            try validatePositions(positions)
            return buildSeries(from: positions)
        }
    }

    public subscript(range: Range<Int>) -> Series<T> {
        get throws {
            let positions = positionsInRange(range)
            return buildSeries(from: positions)
        }
    }

    public subscript(range: ClosedRange<Int>) -> Series<T> {
        get throws {
            let positions = positionsInClosedRange(range)
            return buildSeries(from: positions)
        }
    }

    public subscript(range: PartialRangeFrom<Int>) -> Series<T> {
        get throws {
            let positions = positionsInPartialFrom(range)
            return buildSeries(from: positions)
        }
    }

    public subscript(range: PartialRangeThrough<Int>) -> Series<T> {
        get throws {
            let positions = positionsInPartialThrough(range)
            return buildSeries(from: positions)
        }
    }

    public subscript(range: PartialRangeUpTo<Int>) -> Series<T> {
        get throws {
            let positions = positionsInPartialUpTo(range)
            return buildSeries(from: positions)
        }
    }

    public subscript(mask: [Bool]) -> Series<T> {
        get throws {
            guard mask.count == series.count else {
                throw PandaSwiftError.shapeMismatch(
                    "Boolean mask length \(mask.count) must match Series count \(series.count)"
                )
            }
            let keepIndices = (0..<mask.count).filter { mask[$0] }
            return buildSeries(from: keepIndices)
        }
    }

    public func callAsFunction(_ callable: (Series<T>) -> [Bool]) throws -> Series<T> {
        let mask = callable(series)
        guard mask.count == series.count else {
            throw PandaSwiftError.shapeMismatch(
                "Boolean mask length \(mask.count) must match Series count \(series.count)"
            )
        }
        let keepIndices = (0..<mask.count).filter { mask[$0] }
        return buildSeries(from: keepIndices)
    }
}

// MARK: - iloc computed properties

extension DataFrame {
    public var iloc: DataFrameILoc { DataFrameILoc(self) }
}

extension Series {
    public var iloc: SeriesILoc<T> { SeriesILoc(self) }
}
