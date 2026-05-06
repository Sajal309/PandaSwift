extension Series where T: Hashable {

    public func unique() -> [T] {
        var seen = Set<T>()
        var result: [T] = []
        for val in values {
            if !seen.contains(val) {
                seen.insert(val)
                result.append(val)
            }
        }
        return result
    }

    public func nunique() -> Int {
        Set(values).count
    }

    public func dropDuplicates() -> Series<T> {
        var seen = Set<T>()
        var resultValues: [T] = []
        var resultLabels: [String] = []
        for i in 0..<values.count {
            let val = values[i]
            if !seen.contains(val) {
                seen.insert(val)
                resultValues.append(val)
                resultLabels.append(index.labels[i])
            }
        }
        return Series(resultValues, index: resultLabels, name: name)
    }
}
