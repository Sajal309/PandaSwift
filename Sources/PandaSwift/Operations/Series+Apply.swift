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
}
