import Foundation

// MARK: - CatAccessor

public struct CatAccessor {
    private let series: Series<String>
    private var categorical: Categorical
    private let indexLabels: [String]
    private let seriesName: String?

    public init(_ series: Series<String>, categorical: Categorical) {
        self.series = series
        self.categorical = categorical
        self.indexLabels = series.index.labels
        self.seriesName = series.name
    }

    // MARK: - Properties

    public var categories: [String] { categorical.categories }
    public var codes: [Int] { categorical.codes }
    public var ordered: Bool { categorical.ordered }

    // MARK: - Mutating operations (return new Series/Categorical)

    public func setCategories(_ newCategories: [String], ordered: Bool? = nil) -> Series<String> {
        var cat = Categorical(categories: newCategories, ordered: ordered ?? categorical.ordered)
        let newCodes = categorical.codes.map { code -> Int in
            guard code >= 0, code < categorical.categories.count else { return -1 }
            let label = categorical.categories[code]
            return cat.code(for: label) ?? -1
        }
        cat.codes = newCodes
        let resultValues = newCodes.map { $0 >= 0 && $0 < newCategories.count ? newCategories[$0] : "" }
        return Series(resultValues, index: indexLabels, name: seriesName)
    }

    public func addCategories(_ newCategories: [String]) -> (Series<String>, Categorical) {
        var cat = categorical
        for c in newCategories { cat.addCategory(c) }
        let resultValues = cat.asStrings()
        return (Series(resultValues, index: indexLabels, name: seriesName), cat)
    }

    public func removeCategories(_ toRemove: [String]) -> (Series<String>, Categorical) {
        var cat = categorical
        for c in toRemove { cat.removeCategory(c) }
        let resultValues = cat.asStrings()
        return (Series(resultValues, index: indexLabels, name: seriesName), cat)
    }

    public func removeUnusedCategories() -> (Series<String>, Categorical) {
        let usedIndices = Set(categorical.codes.filter { $0 >= 0 })
        let usedCategories = usedIndices.sorted().map { categorical.categories[$0] }
        var cat = Categorical(categories: usedCategories, ordered: categorical.ordered)
        let newCodes = categorical.codes.map { code -> Int in
            guard code >= 0, code < categorical.categories.count else { return -1 }
            return cat.code(for: categorical.categories[code]) ?? -1
        }
        cat.codes = newCodes
        let resultValues = cat.asStrings()
        return (Series(resultValues, index: indexLabels, name: seriesName), cat)
    }

    public func reorderCategories(_ newOrder: [String], ordered: Bool? = nil) -> (Series<String>, Categorical) {
        let isOrdered = ordered ?? true
        let allSet = Set(categorical.categories)
        let newSet = Set(newOrder)
        guard allSet == newSet else {
            return (series, categorical)
        }
        var cat = Categorical(categories: newOrder, ordered: isOrdered)
        let newCodes = categorical.codes.map { code -> Int in
            guard code >= 0, code < categorical.categories.count else { return -1 }
            let label = categorical.categories[code]
            return newOrder.firstIndex(of: label) ?? -1
        }
        cat.codes = newCodes
        let resultValues = cat.asStrings()
        return (Series(resultValues, index: indexLabels, name: seriesName), cat)
    }

    public func asOrdered() -> (Series<String>, Categorical) {
        var cat = categorical
        return (series, Categorical(categories: cat.categories, ordered: true, codes: cat.codes))
    }

    public func asUnordered() -> (Series<String>, Categorical) {
        return (series, Categorical(categories: categorical.categories, ordered: false, codes: categorical.codes))
    }

    // MARK: - Value counts

    public func valueCounts() -> [String: Int] {
        categorical.valueCounts()
    }

    public var count: Int { series.count }
}
