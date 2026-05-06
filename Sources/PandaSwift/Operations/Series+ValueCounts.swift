extension Series {
    public func valueCounts() -> [T: Int] {
        var counts: [T: Int] = [:]
        for val in values {
            counts[val, default: 0] += 1
        }
        return counts
    }
}
