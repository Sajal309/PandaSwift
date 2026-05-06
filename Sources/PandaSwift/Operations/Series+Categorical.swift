import Foundation

extension Series where T: PandasNumeric {

    public func cut(bins: Int = 3, labels: [String]? = nil) -> (Series<String>, Categorical) {
        let dv = values.map(\.doubleValue)
        let sorted = dv.sorted()
        guard let minVal = sorted.first, let maxVal = sorted.last, minVal < maxVal else {
            let cat = Categorical(categories: labels ?? [], ordered: true)
            return (Series<String>([], name: name), cat)
        }

        let range = maxVal - minVal
        let binWidth = range / Double(bins)
        let binLabels: [String]
        if let lbls = labels {
            binLabels = Array(lbls.prefix(bins))
        } else {
            binLabels = makeLabels(bins: bins, min: minVal, max: maxVal, width: binWidth)
        }

        var resultStrings: [String] = []
        var codes: [Int] = []

        for val in dv {
            var binIdx = Int((val - minVal) / binWidth)
            binIdx = Swift.min(binIdx, bins - 1)
            if val == maxVal { binIdx = bins - 1 }
            resultStrings.append(binLabels[binIdx])
            codes.append(binIdx)
        }

        let cat = Categorical(categories: binLabels, ordered: true, codes: codes)
        return (Series<String>(resultStrings, index: index.labels, name: name), cat)
    }

    public func qcut(bins: Int = 4, labels: [String]? = nil) -> (Series<String>, Categorical) {
        let dv = values.map(\.doubleValue)
        let sorted = dv.sorted()
        guard sorted.count >= bins, let _ = sorted.first, let maxVal = sorted.last else {
            let cat = Categorical(categories: labels ?? [], ordered: true)
            return (Series<String>([], name: name), cat)
        }

        let n = sorted.count
        var edges: [Double] = []
        for i in 0..<bins {
            let idx = Int((Double(i) / Double(bins)) * Double(n - 1))
            edges.append(sorted[Swift.min(idx, n - 1)])
        }
        if edges.last! < maxVal {
            edges.append(maxVal + 1e-10)
        } else {
            edges[edges.count - 1] += 1e-10
        }

        let binLabels: [String]
        if let lbls = labels {
            binLabels = Array(lbls.prefix(bins))
        } else {
            binLabels = (0..<bins).map { "Q\($0 + 1)" }
        }

        var resultStrings: [String] = []
        var codes: [Int] = []

        for val in dv {
            var binIdx = bins - 1
            for j in 1..<edges.count {
                if val < edges[j] {
                    binIdx = j - 1
                    break
                }
            }
            resultStrings.append(binLabels[binIdx])
            codes.append(binIdx)
        }

        let cat = Categorical(categories: binLabels, ordered: true, codes: codes)
        return (Series<String>(resultStrings, index: index.labels, name: name), cat)
    }

    private func makeLabels(bins: Int, min: Double, max: Double, width: Double) -> [String] {
        var labels: [String] = []
        for i in 0..<bins {
            let lo = String(format: "%.1f", min + Double(i) * width)
            let hi = String(format: "%.1f", min + Double(i + 1) * width)
            labels.append("(\(lo), \(hi)]")
        }
        return labels
    }
}
