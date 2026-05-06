extension Series {

    public func shift(periods: Int = 1) -> Series<T> {
        guard periods != 0 else { return self }
        let fillValue: T
        if T.self == Double.self { fillValue = Double.nan as! T }
        else if T.self == Float.self { fillValue = Float.nan as! T }
        else if T.self == Int.self { fillValue = 0 as! T }
        else if T.self == Int32.self { fillValue = 0 as! T }
        else if T.self == String.self { fillValue = "" as! T }
        else if T.self == Bool.self { fillValue = false as! T }
        else { fillValue = values[0] }

        var shifted = [T](repeating: fillValue, count: values.count)

        if periods > 0 {
            for i in periods..<values.count {
                shifted[i] = values[i - periods]
            }
        } else {
            let offset = -periods
            for i in 0..<(values.count - offset) {
                shifted[i] = values[i + offset]
            }
        }
        return Series(shifted, index: index.labels, name: name)
    }
}

extension Series where T: Numeric {

    public func diff(periods: Int = 1) -> Series<T> {
        let s = shift(periods: periods)
        return Series(
            zip(values, s.values).map { $0 - $1 },
            index: index.labels,
            name: name
        )
    }

    public func pctChange(periods: Int = 1) -> Series<Double> {
        let shifted = shift(periods: periods)
        var result = [Double](repeating: 0, count: values.count)
        for i in 0..<values.count {
            let prev: Double
            if T.self == Double.self { prev = shifted.values[i] as! Double }
            else if T.self == Float.self { prev = Double(shifted.values[i] as! Float) }
            else if T.self == Int.self { prev = Double(shifted.values[i] as! Int) }
            else if T.self == Int32.self { prev = Double(shifted.values[i] as! Int32) }
            else { prev = 0 }

            if prev == 0 || prev.isNaN {
                result[i] = .nan
            } else {
                let cur: Double
                if T.self == Double.self { cur = values[i] as! Double }
                else if T.self == Float.self { cur = Double(values[i] as! Float) }
                else if T.self == Int.self { cur = Double(values[i] as! Int) }
                else if T.self == Int32.self { cur = Double(values[i] as! Int32) }
                else { cur = 0 }
                result[i] = (cur - prev) / prev
            }
        }
        return Series<Double>(result, index: index.labels, name: name)
    }
}
