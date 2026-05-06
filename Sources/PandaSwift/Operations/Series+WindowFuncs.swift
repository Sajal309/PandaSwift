extension Series where T: Comparable {

    public func rank(ascending: Bool = true, method: RankMethod = .average) -> Series<Double> {
        let indexed = values.enumerated().sorted {
            ascending ? $0.element < $1.element : $0.element > $1.element
        }
        var ranks = [Double](repeating: 0, count: values.count)
        var i = 0
        while i < indexed.count {
            var j = i
            while j < indexed.count && indexed[j].element == indexed[i].element {
                j += 1
            }
            let rank: Double
            switch method {
            case .average:
                rank = (Double(i + 1) + Double(j)) / 2.0
            case .min:
                rank = Double(i + 1)
            case .max:
                rank = Double(j)
            case .first:
                for k in i..<j {
                    ranks[indexed[k].offset] = Double(k + 1)
                }
                i = j
                continue
            case .dense:
                rank = Double(i + 1)
                for k in i..<j {
                    ranks[indexed[k].offset] = rank
                }
                i = j
                continue
            }
            for k in i..<j {
                ranks[indexed[k].offset] = rank
            }
            i = j
        }
        return Series<Double>(ranks, index: index.labels, name: name)
    }

    public enum RankMethod: String {
        case average, min, max, first, dense
    }

    public func nlargest(_ n: Int) -> Series<T> {
        let sorted = values.sorted(by: >)
        let topN = Array(sorted.prefix(n))
        return Series(topN, name: name)
    }

    public func nsmallest(_ n: Int) -> Series<T> {
        let sorted = values.sorted(by: <)
        let topN = Array(sorted.prefix(n))
        return Series(topN, name: name)
    }
}
