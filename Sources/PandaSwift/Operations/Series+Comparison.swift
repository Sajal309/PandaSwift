extension Series where T: Equatable {

    public static func == (lhs: Series<T>, rhs: T) -> Series<Bool> {
        Series<Bool>(lhs.values.map { $0 == rhs }, index: lhs.index.labels, name: lhs.name)
    }

    public static func != (lhs: Series<T>, rhs: T) -> Series<Bool> {
        Series<Bool>(lhs.values.map { $0 != rhs }, index: lhs.index.labels, name: lhs.name)
    }

    public static func == (lhs: Series<T>, rhs: Series<T>) -> Series<Bool> {
        precondition(lhs.count == rhs.count, "Series must have same length for element-wise comparison")
        return Series<Bool>(zip(lhs.values, rhs.values).map(==), index: lhs.index.labels, name: lhs.name)
    }

    public static func != (lhs: Series<T>, rhs: Series<T>) -> Series<Bool> {
        precondition(lhs.count == rhs.count, "Series must have same length for element-wise comparison")
        return Series<Bool>(zip(lhs.values, rhs.values).map(!=), index: lhs.index.labels, name: lhs.name)
    }
}

extension Series where T: Comparable {

    public static func < (lhs: Series<T>, rhs: T) -> Series<Bool> {
        Series<Bool>(lhs.values.map { $0 < rhs }, index: lhs.index.labels, name: lhs.name)
    }

    public static func <= (lhs: Series<T>, rhs: T) -> Series<Bool> {
        Series<Bool>(lhs.values.map { $0 <= rhs }, index: lhs.index.labels, name: lhs.name)
    }

    public static func > (lhs: Series<T>, rhs: T) -> Series<Bool> {
        Series<Bool>(lhs.values.map { $0 > rhs }, index: lhs.index.labels, name: lhs.name)
    }

    public static func >= (lhs: Series<T>, rhs: T) -> Series<Bool> {
        Series<Bool>(lhs.values.map { $0 >= rhs }, index: lhs.index.labels, name: lhs.name)
    }

    public static func < (lhs: Series<T>, rhs: Series<T>) -> Series<Bool> {
        precondition(lhs.count == rhs.count, "Series must have same length for element-wise comparison")
        return Series<Bool>(zip(lhs.values, rhs.values).map(<), index: lhs.index.labels, name: lhs.name)
    }

    public static func <= (lhs: Series<T>, rhs: Series<T>) -> Series<Bool> {
        precondition(lhs.count == rhs.count, "Series must have same length for element-wise comparison")
        return Series<Bool>(zip(lhs.values, rhs.values).map(<=), index: lhs.index.labels, name: lhs.name)
    }

    public static func > (lhs: Series<T>, rhs: Series<T>) -> Series<Bool> {
        precondition(lhs.count == rhs.count, "Series must have same length for element-wise comparison")
        return Series<Bool>(zip(lhs.values, rhs.values).map(>), index: lhs.index.labels, name: lhs.name)
    }

    public static func >= (lhs: Series<T>, rhs: Series<T>) -> Series<Bool> {
        precondition(lhs.count == rhs.count, "Series must have same length for element-wise comparison")
        return Series<Bool>(zip(lhs.values, rhs.values).map(>=), index: lhs.index.labels, name: lhs.name)
    }

    public func min() -> T? {
        values.min()
    }

    public func max() -> T? {
        values.max()
    }

    public func sortValues(ascending: Bool = true, naPosition: String = "last") -> Series<T> {
        let allScalars = scalars
        let pairs = allScalars.enumerated().map { ($1, $0) }
        let sortedPairs: [(PandasScalar, Int)]
        if ascending {
            sortedPairs = pairs.sorted { a, b in
                if a.0.isMissing { return naPosition == "first" }
                if b.0.isMissing { return naPosition != "first" }
                return a.0.compare(b.0) == .orderedAscending
            }
        } else {
            sortedPairs = pairs.sorted { a, b in
                if a.0.isMissing { return naPosition == "first" }
                if b.0.isMissing { return naPosition != "first" }
                return a.0.compare(b.0) == .orderedDescending
            }
        }
        let order = sortedPairs.map { $0.1 }
        let newScalars = order.map { allScalars[$0] }
        let newLabels = order.map { index.label(at: $0) }
        return Series(storage: AnySeries.fromScalars(newScalars, name: name), index: Index(newLabels))
    }
}
