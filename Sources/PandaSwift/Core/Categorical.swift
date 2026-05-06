public struct Categorical: Equatable {
    public private(set) var categories: [String]
    public let ordered: Bool
    public var codes: [Int]

    public init(categories: [String], ordered: Bool = false, codes: [Int] = []) {
        self.categories = categories
        self.ordered = ordered
        self.codes = codes
    }

    public init(values: [String], categories: [String]? = nil, ordered: Bool = false) {
        let cats = categories ?? Array(Set(values)).sorted()
        self.categories = cats
        self.ordered = ordered
        let lookup = Dictionary(uniqueKeysWithValues: cats.enumerated().map { ($1, $0) })
        self.codes = values.map { lookup[$0] ?? -1 }
    }

    public subscript(code: Int) -> String {
        categories[code]
    }

    public func code(for category: String) -> Int? {
        categories.firstIndex(of: category)
    }

    public func valueCounts() -> [String: Int] {
        var counts: [String: Int] = [:]
        for cat in categories { counts[cat] = 0 }
        for code in codes where code >= 0 {
            counts[categories[code], default: 0] += 1
        }
        return counts
    }

    public mutating func addCategory(_ category: String) {
        guard !categories.contains(category) else { return }
        categories.append(category)
    }

    public mutating func removeCategory(_ category: String) {
        guard let idx = categories.firstIndex(of: category) else { return }
        categories.remove(at: idx)
        codes = codes.map { $0 == idx ? -1 : ($0 > idx ? $0 - 1 : $0) }
    }

    public func asStrings() -> [String] {
        codes.map { $0 >= 0 ? categories[$0] : "" }
    }
}

extension DataFrame {

    public mutating func categorizeColumn(
        _ column: String,
        categories: [String]? = nil,
        ordered: Bool = false
    ) -> Categorical? {
        guard let col = _columns[column] else { return nil }
        let strings: [String]
        if let typed: Series<String> = col.cast() {
            strings = typed.values
        } else {
            strings = (0..<col.count).map { String(describing: col.value(at: $0)) }
        }
        return Categorical(values: strings, categories: categories, ordered: ordered)
    }
}

extension Series where T == String {

    public func categorize(
        categories: [String]? = nil,
        ordered: Bool = false
    ) -> (Series<String>, Categorical) {
        let cat = Categorical(values: values, categories: categories, ordered: ordered)
        return (self, cat)
    }
}
