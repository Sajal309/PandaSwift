public struct DataFrame {
    var _columnOrder: [String]
    var _columns: [String: AnySeries]
    public var index: AnyIndex

    public init(_ columns: [String: AnySeries], index: AnyIndex? = nil) {
        let rowCount = columns.values.first?.count ?? 0
        for (name, col) in columns {
            precondition(col.count == rowCount,
                "Column '\(name)' has \(col.count) rows, expected \(rowCount)")
        }
        self._columnOrder = Array(columns.keys)
        self._columns = columns
        let inferredIndex = columns.values.first?.index
        self.index = index ?? inferredIndex ?? AnyIndex(count: rowCount)
    }

    public init() {
        self._columnOrder = []
        self._columns = [:]
        self.index = AnyIndex(count: 0)
    }

    public init(cols: [(String, AnySeries)], index: AnyIndex? = nil) {
        var dict: [String: AnySeries] = [:]
        var order: [String] = []
        let rowCount = cols.first?.1.count ?? 0
        for (name, col) in cols {
            precondition(dict[name] == nil, "Duplicate column name: \(name)")
            precondition(col.count == rowCount || cols.count == 1,
                "Column '\(name)' has \(col.count) rows, expected \(rowCount)")
            dict[name] = col
            order.append(name)
        }
        self._columnOrder = order
        self._columns = dict
        let inferredIndex = cols.first?.1.index
        self.index = index ?? inferredIndex ?? AnyIndex(count: rowCount)
    }

    public var columnNames: [String] { _columnOrder }
    public var colCount: Int { _columnOrder.count }
    public var rowCount: Int { index.count }
    public var shape: (rows: Int, cols: Int) { (rowCount, colCount) }

    public subscript(column: String) -> AnySeries? {
        _columns[column]
    }

    public subscript(columnNames: [String]) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in columnNames {
            if let col = _columns[name] {
                cols.append((name, col))
            }
        }
        return DataFrame(cols: cols, index: index)
    }

    public subscript(row rowIndex: Int) -> [String: PandasScalar] {
        var dict: [String: PandasScalar] = [:]
        for name in _columnOrder {
            if let col = _columns[name] {
                dict[name] = col.scalar(at: rowIndex)
            }
        }
        return dict
    }

    public func rows(forLabel label: String) -> DataFrame {
        let positions = index.allPositions(for: label)
        guard !positions.isEmpty else { return DataFrame() }
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            if let col = _columns[name] {
                cols.append((name, col.take(positions)))
            }
        }
        let newLabels = positions.map { index.label(at: $0) }
        return DataFrame(cols: cols, index: AnyIndex(newLabels))
    }

    public func head(_ n: Int = 5) -> DataFrame {
        slice(0..<Swift.min(n, rowCount))
    }

    public func tail(_ n: Int = 5) -> DataFrame {
        let start = Swift.max(0, rowCount - n)
        return slice(start..<rowCount)
    }

    public func slice(_ range: Range<Int>) -> DataFrame {
        let lower = Swift.max(0, range.lowerBound)
        let upper = Swift.min(rowCount, range.upperBound)
        guard lower < upper else { return DataFrame() }
        var cols: [(String, AnySeries)] = []
        let positions = Array(lower..<upper)
        for name in _columnOrder {
            if let col = _columns[name] {
                cols.append((name, col.take(positions)))
            }
        }
        return DataFrame(cols: cols, index: index.slice(range))
    }

    public mutating func addColumn(_ name: String, series: AnySeries) {
        precondition(series.count == rowCount || _columns.isEmpty,
            "Column '\(name)' has \(series.count) rows, expected \(rowCount)")
        if !_columnOrder.contains(name) {
            _columnOrder.append(name)
        }
        _columns[name] = series
        if index.count == 0 {
            index = AnyIndex(count: series.count)
        }
    }

    public subscript(mask: [Bool]) -> DataFrame {
        precondition(mask.count == rowCount, "Boolean mask must have same length as DataFrame rows")
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            cols.append((name, col.filter(mask: mask)))
        }
        let keepIndices = (0..<mask.count).filter { mask[$0] }
        return DataFrame(cols: cols, index: Index(keepIndices.map { index.label(at: $0) }))
    }

    public subscript<T: PandasType>(column: String, as type: T.Type) -> Series<T>? {
        _columns[column]?.cast()
    }

    public subscript(mask: Series<Bool>) -> DataFrame {
        self[mask.values]
    }

    public func isna() -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            let naValues = col.isna()
            cols.append((name, AnySeries.bool(naValues, name: name)))
        }
        return DataFrame(cols: cols, index: index)
    }

    public func dropna() -> DataFrame {
        var keepMask = [Bool](repeating: true, count: rowCount)
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            let naMask = col.isna()
            for i in 0..<rowCount where naMask[i] {
                keepMask[i] = false
            }
        }
        return self[keepMask]
    }

    public func fillna(_ value: PandasScalar) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            cols.append((name, col.fillna(value)))
        }
        return DataFrame(cols: cols, index: index)
    }

    public func dropDuplicates(subset: [String]? = nil) -> DataFrame {
        let keys = subset ?? _columnOrder
        var seen = Set<String>()
        var keepIndices: [Int] = []

        for i in 0..<rowCount {
            let keyParts = keys.compactMap { name -> String? in
                guard let col = _columns[name] else { return nil }
                return col.scalar(at: i).description
            }
            let key = keyParts.joined(separator: "\0")
            if !seen.contains(key) {
                seen.insert(key)
                keepIndices.append(i)
            }
        }

        guard keepIndices.count < rowCount else { return self }
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            cols.append((name, col.take(keepIndices)))
        }
        return DataFrame(cols: cols, index: AnyIndex(keepIndices.map { index.label(at: $0) }))
    }

    public func align(_ other: DataFrame, join: JoinType = .outer, axis: Axis? = nil) -> (DataFrame, DataFrame) {
        if axis == nil || axis == .index {
            let allLabels = joinIndexLabels(
                leftLabels: index.labels,
                rightLabels: other.index.labels,
                join: join
            )
            return (reindex(labels: allLabels), other.reindex(labels: allLabels))
        }
        let allCols = joinIndexLabels(
            leftLabels: _columnOrder,
            rightLabels: other._columnOrder,
            join: join
        )
        return (self[allCols], other[allCols])
    }

    public func reindexColumns(_ col: AnySeries, to indices: [Int], originalCount: Int) -> AnySeries {
        var scalars: [PandasScalar] = []
        for idx in indices {
            if idx >= 0, idx < originalCount {
                scalars.append(col.scalar(at: idx))
            } else {
                scalars.append(.missing)
            }
        }
        return AnySeries.fromScalars(scalars, name: col.name, dtype: col.dtype)
    }

    private func joinIndexLabels(leftLabels: [String], rightLabels: [String], join: JoinType) -> [String] {
        var result: [String] = []
        var seen = Set<String>()
        switch join {
        case .outer:
            for l in leftLabels {
                if !seen.contains(l) { result.append(l); seen.insert(l) }
            }
            for l in rightLabels {
                if !seen.contains(l) { result.append(l); seen.insert(l) }
            }
        case .inner:
            let rightSet = Set(rightLabels)
            for l in leftLabels where rightSet.contains(l) && !seen.contains(l) {
                result.append(l); seen.insert(l)
            }
        case .left:
            for l in leftLabels where !seen.contains(l) {
                result.append(l); seen.insert(l)
            }
        case .right:
            for l in rightLabels where !seen.contains(l) {
                result.append(l); seen.insert(l)
            }
        }
        return result
    }

    public mutating func setIndex(_ column: String) throws {
        guard let col = _columns[column] else {
            throw PandaSwiftError.columnNotFound(column)
        }
        let newLabels = (0..<rowCount).map { col.scalar(at: $0).description }
        index = AnyIndex(newLabels)
        _columnOrder.removeAll { $0 == column }
        _columns.removeValue(forKey: column)
    }

    public func resetIndex(drop: Bool = false) -> DataFrame {
        if drop {
            var cols: [(String, AnySeries)] = []
            for name in _columnOrder {
                if let col = _columns[name] {
                    cols.append((name, col))
                }
            }
            return DataFrame(cols: cols, index: AnyIndex(count: rowCount))
        }
        let indexCol = AnySeries.string(index.labels, name: "index")
        var cols = [(String, AnySeries)]()
        cols.append(("index", indexCol))
        for name in _columnOrder {
            if let col = _columns[name] {
                cols.append((name, col))
            }
        }
        return DataFrame(cols: cols, index: AnyIndex(count: rowCount))
    }
}

extension DataFrame {
    static func == (lhs: DataFrame, rhs: DataFrame) -> Bool {
        guard lhs._columnOrder == rhs._columnOrder else { return false }
        guard lhs.index.labels == rhs.index.labels else { return false }
        guard lhs.rowCount == rhs.rowCount else { return false }
        for name in lhs._columnOrder {
            guard let l = lhs._columns[name], let r = rhs._columns[name] else { return false }
            for i in 0..<lhs.rowCount where l.scalar(at: i) != r.scalar(at: i) {
                return false
            }
        }
        return true
    }
}

extension DataFrame: CustomStringConvertible {
    public var description: String {
        return prettyPrint()
    }
}
