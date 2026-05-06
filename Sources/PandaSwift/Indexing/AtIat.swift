import Foundation

// MARK: - DataFrameAt

public struct DataFrameAt {
    private let df: DataFrame

    public init(_ df: DataFrame) { self.df = df }

    public subscript(row: String, col: String) -> PandasScalar {
        guard let pos = df.index.position(for: row) else {
            return .missing
        }
        guard let series = df[col] else {
            return .missing
        }
        return series.scalar(at: pos)
    }
}

// MARK: - DataFrameIAt

public struct DataFrameIAt {
    private let df: DataFrame

    public init(_ df: DataFrame) { self.df = df }

    public subscript(row: Int, col: Int) -> PandasScalar {
        guard row >= 0, row < df.rowCount, col >= 0, col < df.colCount else {
            return .missing
        }
        let colName = df._columnOrder[col]
        guard let series = df._columns[colName] else {
            return .missing
        }
        return series.scalar(at: row)
    }
}

// MARK: - SeriesAt

public struct SeriesAt<T: PandasType> {
    private let series: Series<T>

    public init(_ series: Series<T>) { self.series = series }

    public subscript(label: String) -> T? {
        guard let pos = series.index.position(for: label) else { return nil }
        let s = series.scalars[pos]
        if s.isMissing { return nil }
        return convertScalar(s)
    }

    private func convertScalar(_ s: PandasScalar) -> T? {
        switch s {
        case .int64(let v): return v as? T ?? Int(v) as? T
        case .int32(let v): return v as? T ?? Int(v) as? T
        case .float64(let v): return v as? T
        case .float32(let v): return v as? T ?? Double(v) as? T
        case .bool(let v): return v as? T
        case .string(let v): return v as? T
        case .missing: return nil
        default: return nil
        }
    }
}

// MARK: - SeriesIAt

public struct SeriesIAt<T: PandasType> {
    private let series: Series<T>

    public init(_ series: Series<T>) { self.series = series }

    public subscript(pos: Int) -> T? {
        guard pos >= 0, pos < series.count else { return nil }
        let s = series.scalars[pos]
        if s.isMissing { return nil }
        switch s {
        case .int64(let v): return v as? T
        case .int32(let v): return v as? T ?? Int(v) as? T
        case .float64(let v): return v as? T
        case .float32(let v): return v as? T ?? Double(v) as? T
        case .bool(let v): return v as? T
        case .string(let v): return v as? T
        case .missing: return nil
        default: return nil
        }
    }
}

// MARK: - Computed properties

extension DataFrame {
    public var at: DataFrameAt { DataFrameAt(self) }
    public var iat: DataFrameIAt { DataFrameIAt(self) }
}

extension Series {
    public var at: SeriesAt<T> { SeriesAt(self) }
    public var iat: SeriesIAt<T> { SeriesIAt(self) }
}
