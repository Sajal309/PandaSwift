extension Series {

    public func mapValues<U: PandasType>(_ transform: (T) -> U) -> Series<U> {
        Series<U>(values.map(transform), index: index.labels, name: name)
    }

    public func mapValues(_ transform: (T) -> T) -> Series<T> {
        Series(values.map(transform), index: index.labels, name: name)
    }

    public func filterValues(_ predicate: (T) -> Bool) -> Series<T> {
        var filtered: [T] = []
        var labels: [String] = []
        for i in 0..<values.count {
            if predicate(values[i]) {
                filtered.append(values[i])
                labels.append(index.labels[i])
            }
        }
        return Series(filtered, index: labels, name: name)
    }

    public func filter(mask: [Bool]) -> Series<T> {
        precondition(mask.count == count, "Mask must have same length as Series")
        let anyS = toAnySeries()
        let filtered = anyS.filter(mask: mask)
        var newLabels: [String] = []
        for i in 0..<mask.count where mask[i] {
            newLabels.append(index.label(at: i))
        }
        return Series(storage: filtered, index: AnyIndex(newLabels))
    }
}
