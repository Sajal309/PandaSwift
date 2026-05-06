extension Series {

    public func astype<U: PandasType>(_ type: U.Type) -> Series<U>? {
        switch U.dtype {
        case .int64:
            let result: Series<Int>? = castToInt64()
            if let r = result { return r as? Series<U> }
            return nil
        case .int32:
            let result: Series<Int32>? = castToInt32()
            if let r = result { return r as? Series<U> }
            return nil
        case .float64:
            let result: Series<Double>? = castToFloat64()
            if let r = result { return r as? Series<U> }
            return nil
        case .float32:
            let result: Series<Float>? = castToFloat32()
            if let r = result { return r as? Series<U> }
            return nil
        case .string:
            let result: Series<String>? = castToString()
            if let r = result { return r as? Series<U> }
            return nil
        case .bool:
            let result: Series<Bool>? = castToBool()
            if let r = result { return r as? Series<U> }
            return nil
        default:
            return nil
        }
    }

    private func anyToDouble(_ val: Any) -> Double? {
        switch val {
        case let d as Double: return d
        case let f as Float: return Double(f)
        case let i as Int: return Double(i)
        case let i64 as Int64: return Double(i64)
        case let i32 as Int32: return Double(i32)
        case let s as String: return Double(s)
        case let b as Bool: return b ? 1.0 : 0.0
        default: return nil
        }
    }

    private func anyToInt(_ val: Any) -> Int? {
        switch val {
        case let i as Int: return i
        case let i64 as Int64: return Int(i64)
        case let i32 as Int32: return Int(i32)
        case let d as Double: return Int(d)
        case let f as Float: return Int(f)
        case let s as String: return Int(s)
        case let b as Bool: return b ? 1 : 0
        default: return nil
        }
    }

    private func anyToString(_ val: Any) -> String {
        String(describing: val)
    }

    private func anyToBool(_ val: Any) -> Bool? {
        switch val {
        case let b as Bool: return b
        case let i as Int: return i != 0
        case let d as Double: return d != 0.0
        case let s as String: return !s.isEmpty
        default: return nil
        }
    }

    private func mapValues<U>(_ transform: (Any) -> U?) -> [U] {
        values.compactMap { transform($0 as Any) }
    }

    private func castToInt64() -> Series<Int>? {
        let converted: [Int] = mapValues(anyToInt)
        guard converted.count == values.count else { return nil }
        return Series<Int>(converted, index: index.labels, name: name)
    }

    private func castToInt32() -> Series<Int32>? {
        let converted: [Int32] = mapValues { anyToInt($0).map(Int32.init) }
        guard converted.count == values.count else { return nil }
        return Series<Int32>(converted, index: index.labels, name: name)
    }

    private func castToFloat64() -> Series<Double>? {
        let converted: [Double] = mapValues(anyToDouble)
        guard converted.count == values.count else { return nil }
        return Series<Double>(converted, index: index.labels, name: name)
    }

    private func castToFloat32() -> Series<Float>? {
        let converted: [Float] = mapValues { anyToDouble($0).map(Float.init) }
        guard converted.count == values.count else { return nil }
        return Series<Float>(converted, index: index.labels, name: name)
    }

    private func castToString() -> Series<String>? {
        return Series<String>(values.map(anyToString), index: index.labels, name: name)
    }

    private func castToBool() -> Series<Bool>? {
        let converted: [Bool] = mapValues(anyToBool)
        guard converted.count == values.count else { return nil }
        return Series<Bool>(converted, index: index.labels, name: name)
    }
}
