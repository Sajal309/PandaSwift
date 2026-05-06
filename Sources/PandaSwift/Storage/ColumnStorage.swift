public struct ColumnStorage<T> {
    public var values: [T]
    public var validity: [Bool]

    public init(values: [T], validity: [Bool]) {
        precondition(values.count == validity.count, "values and validity must have the same count")
        self.values = values
        self.validity = validity
    }

    public init(values: [T]) {
        self.values = values
        self.validity = Array(repeating: true, count: values.count)
    }

    public var count: Int { values.count }

    public var missingCount: Int {
        validity.reduce(0) { $0 + ($1 ? 0 : 1) }
    }

    public var validCount: Int {
        count - missingCount
    }

    public func isMissing(at position: Int) -> Bool {
        guard position >= 0, position < count else { return true }
        return !validity[position]
    }

    public func get(at position: Int) -> T? {
        guard position >= 0, position < count else { return nil }
        return validity[position] ? values[position] : nil
    }

    public subscript(position: Int) -> T? {
        return get(at: position)
    }

    public func isValid(at position: Int) -> Bool {
        validity[position]
    }

    public mutating func set(_ value: T, at position: Int) {
        guard position >= 0, position < count else { return }
        values[position] = value
        validity[position] = true
    }

    public mutating func setMissing(at position: Int) {
        guard position >= 0, position < count else { return }
        validity[position] = false
    }

    public func take(_ positions: [Int]) -> ColumnStorage<T> {
        var resultValues: [T] = []
        var resultValidity: [Bool] = []
        for pos in positions {
            if pos >= 0, pos < count {
                resultValues.append(values[pos])
                resultValidity.append(validity[pos])
            }
        }
        return ColumnStorage(values: resultValues, validity: resultValidity)
    }

    public func filter(mask: [Bool]) -> ColumnStorage<T> {
        precondition(mask.count == count, "Mask must have same length as storage")
        var resultValues: [T] = []
        var resultValidity: [Bool] = []
        for i in 0..<count where mask[i] {
            resultValues.append(values[i])
            resultValidity.append(validity[i])
        }
        return ColumnStorage(values: resultValues, validity: resultValidity)
    }

    public func isna() -> [Bool] {
        validity.map { !$0 }
    }

    public func notna() -> [Bool] {
        validity
    }

    public func fillna(_ value: T) -> ColumnStorage<T> {
        var result = self
        for i in 0..<count where !validity[i] {
            result.values[i] = value
            result.validity[i] = true
        }
        return result
    }

    public func dropna() -> ColumnStorage<T> {
        var resultValues: [T] = []
        var resultValidity: [Bool] = []
        for i in 0..<count where validity[i] {
            resultValues.append(values[i])
            resultValidity.append(true)
        }
        return ColumnStorage(values: resultValues, validity: resultValidity)
    }

    public func mapValues<U>(_ transform: (T) -> U) -> ColumnStorage<U> {
        ColumnStorage<U>(values: values.map(transform), validity: validity)
    }

    public func mapValues<U>(_ transform: (T?) -> U?) -> ColumnStorage<U> {
        var resultValues: [U] = []
        var resultValidity: [Bool] = []
        for i in 0..<count {
            if validity[i], let val = transform(values[i]) {
                resultValues.append(val)
                resultValidity.append(true)
            } else if let val = transform(nil) {
                resultValues.append(val)
                resultValidity.append(true)
            } else {
                resultValues.append(resultValues.last ?? values[i] as? U ?? (0 as! U))
                resultValidity.append(false)
            }
        }
        return ColumnStorage<U>(values: resultValues, validity: resultValidity)
    }

    public func reorder(_ indices: [Int]) -> ColumnStorage<T> {
        var resultValues: [T] = []
        var resultValidity: [Bool] = []
        for idx in indices {
            resultValues.append(values[idx])
            resultValidity.append(validity[idx])
        }
        return ColumnStorage(values: resultValues, validity: resultValidity)
    }

    public func sortedIndices(ascending: Bool = true) -> [Int] where T: Comparable {
        let enumerated = values.enumerated()
        let sorted = ascending
            ? enumerated.sorted { a, b in
                if !validity[a.offset] { return false }
                if !validity[b.offset] { return true }
                return a.element < b.element
            }
            : enumerated.sorted { a, b in
                if !validity[a.offset] { return false }
                if !validity[b.offset] { return true }
                return a.element > b.element
            }
        return sorted.map(\.offset)
    }
}

extension ColumnStorage: Equatable where T: Equatable {}

extension ColumnStorage: CustomStringConvertible {
    public var description: String {
        var parts: [String] = []
        for i in 0..<count {
            if validity[i] {
                parts.append(String(describing: values[i]))
            } else {
                parts.append("NA")
            }
        }
        return "[\(parts.joined(separator: ", "))]"
    }
}
