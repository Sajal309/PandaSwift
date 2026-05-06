extension Series where T: Numeric {

    public func cumsum() -> Series<T> {
        var result = [T]()
        var total = T.zero
        for val in values {
            total = total + val
            result.append(total)
        }
        return Series(result, index: index.labels, name: name)
    }
}

extension Series where T: Numeric & Comparable {
    public func cummax() -> Series<T> {
        var result = [T]()
        var currentMax = values[0]
        for val in values {
            if val > currentMax { currentMax = val }
            result.append(currentMax)
        }
        return Series(result, index: index.labels, name: name)
    }

    public func cummin() -> Series<T> {
        var result = [T]()
        var currentMin = values[0]
        for val in values {
            if val < currentMin { currentMin = val }
            result.append(currentMin)
        }
        return Series(result, index: index.labels, name: name)
    }
}
