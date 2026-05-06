import Foundation

extension Series where T: Hashable {
    public func isin(_ values: [T]) -> Series<Bool> {
        let valueSet = Set(values)
        let bools = self.optionalValues.map { opt -> Bool in
            guard let v = opt else { return false }
            return valueSet.contains(v)
        }
        return Series<Bool>(bools, index: self.index.labels, name: self.name)
    }
}

extension DataFrame {
    public func isin(_ values: [PandasScalar]) -> DataFrame {
        var cols: [(String, AnySeries)] = []
        for name in _columnOrder {
            guard let col = _columns[name] else { continue }
            let bools: [Bool] = (0..<rowCount).map { i in
                let s = col.scalar(at: i)
                if s.isMissing { return false }
                return values.contains(s)
            }
            cols.append((name, AnySeries.bool(bools, name: name)))
        }
        return DataFrame(cols: cols, index: index)
    }
}
