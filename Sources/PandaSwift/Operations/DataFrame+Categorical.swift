extension DataFrame {

    public func oneHotEncode(_ column: String, prefix: String? = nil) -> DataFrame? {
        guard let col = _columns[column] else { return nil }

        let strings: [String] = (0..<col.count).map { String(describing: col.value(at: $0)) }
        let uniqueVals = Array(Set(strings)).sorted()
        let pfx = prefix ?? column

        var dict: [String: AnySeries] = [:]

        for name in columnNames {
            guard name != column, let existing = _columns[name] else { continue }
            dict[name] = existing
        }

        for cat in uniqueVals {
            let encoded = strings.map { $0 == cat ? 1 : 0 }
            let colName = "\(pfx)_\(cat)"
            dict[colName] = AnySeries(Series(encoded, name: colName))
        }

        return DataFrame(dict, index: index)
    }

    public func labelEncode(_ column: String) -> (DataFrame, [String: Int])? {
        guard let col = _columns[column] else { return nil }

        let strings: [String] = (0..<col.count).map { String(describing: col.value(at: $0)) }
        var labelMap: [String: Int] = [:]
        var currentLabel = 0
        for s in strings {
            if labelMap[s] == nil {
                labelMap[s] = currentLabel
                currentLabel += 1
            }
        }

        let encoded = strings.map { labelMap[$0]! }

        var dict: [String: AnySeries] = [:]
        for name in columnNames {
            guard let existing = _columns[name] else { continue }
            if name == column {
                dict[name] = AnySeries(Series(encoded, name: col.name))
            } else {
                dict[name] = existing
            }
        }
        return (DataFrame(dict, index: index), labelMap)
    }
}
