extension Series {

    public static func concat(_ series: [Series<T>], ignoreIndex: Bool = false) -> Series<T> {
        guard !series.isEmpty else { return Series([], name: nil) }
        if series.count == 1 {
            return ignoreIndex ? series[0].withRangeIndex() : series[0]
        }

        var allScalars: [PandasScalar] = []
        var allLabels: [String] = []

        for s in series {
            if ignoreIndex {
                for _ in 0..<s.count {
                    allLabels.append(String(allLabels.count))
                }
            } else {
                for i in 0..<s.count {
                    allLabels.append(s.index.label(at: i))
                }
            }
            for i in 0..<s.count {
                allScalars.append(s.scalars[i])
            }
        }

        return Series(
            storage: AnySeries.fromScalars(allScalars, name: series[0].name),
            index: AnyIndex(allLabels)
        )
    }

    private func withRangeIndex() -> Series<T> {
        return Series(storage: toAnySeries(), index: AnyIndex(count: count))
    }
}
