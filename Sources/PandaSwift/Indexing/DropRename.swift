import Foundation

// MARK: - DataFrame.drop

extension DataFrame {
    public func drop(labels: [String], axis: Axis = .index) -> DataFrame {
        switch axis {
        case .index:
            let dropSet = Set(labels)
            var mask = [Bool](repeating: true, count: rowCount)
            for i in 0..<rowCount {
                if dropSet.contains(index.label(at: i)) {
                    mask[i] = false
                }
            }
            return self[mask]

        case .columns:
            let dropSet = Set(labels)
            let remainingCols = _columnOrder.filter { !dropSet.contains($0) }
            return self[remainingCols]
        }
    }

    public func rename(mapper: [String: String]) -> DataFrame {
        return rename(index: mapper)
    }

    public func rename(columns: [String: String]? = nil, index indexMapper: [String: String]? = nil) -> DataFrame {
        var result = self

        if let colMap = columns {
            var newDict: [String: AnySeries] = [:]
            var newOrder: [String] = []
            for name in _columnOrder {
                let newName = colMap[name] ?? name
                newOrder.append(newName)
                newDict[newName] = _columns[name]
            }
            result = DataFrame(newDict, index: result.index)
            result._columnOrder = newOrder
        }

        if let idxMap = indexMapper {
            let newLabels = result.index.labels.map { idxMap[$0] ?? $0 }
            result = DataFrame(cols: Array(zip(result._columnOrder, result._columnOrder.compactMap { result._columns[$0] })), index: Index(newLabels))
        }

        return result
    }
}

// MARK: - Series.drop

extension Series {
    public func drop(labels: [String]) -> Series<T> {
        let dropSet = Set(labels)
        var keepIndices: [Int] = []
        for i in 0..<count {
            if !dropSet.contains(index.label(at: i)) {
                keepIndices.append(i)
            }
        }
        guard keepIndices.count < count else { return self }
        let allScalars = scalars
        let newScalars = keepIndices.map { allScalars[$0] }
        let newLabels = keepIndices.map { index.label(at: $0) }
        return Series(storage: AnySeries.fromScalars(newScalars, name: name), index: Index(newLabels))
    }

    public func rename(_ mapper: [String: String]) -> Series<T> {
        return rename(index: mapper)
    }

    public func rename(index mapper: [String: String]) -> Series<T> {
        let newLabels = index.labels.map { mapper[$0] ?? $0 }
        return Series(storage: toAnySeries(), index: Index(newLabels))
    }
}
