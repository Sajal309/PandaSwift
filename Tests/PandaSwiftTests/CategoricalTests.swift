import XCTest
@testable import PandaSwift

final class CategoricalTests: XCTestCase {

    func testCategoricalInit() {
        let cat = Categorical(values: ["red", "blue", "green", "red", "blue"])
        let expected = ["blue", "green", "red"]
        XCTAssertEqual(cat.categories, expected)
        XCTAssertEqual(cat.codes, [2, 0, 1, 2, 0])
        XCTAssertFalse(cat.ordered)
    }

    func testCategoricalOrdered() {
        let cat = Categorical(values: ["c", "a", "b"], categories: ["a", "b", "c"], ordered: true)
        XCTAssertTrue(cat.ordered)
        XCTAssertEqual(cat.categories, ["a", "b", "c"])
        XCTAssertEqual(cat.codes, [2, 0, 1])
    }

    func testCategoricalCodeLookup() {
        let cat = Categorical(values: ["a", "b", "c"], categories: ["c", "b", "a"])
        XCTAssertEqual(cat.code(for: "a"), 2)
        XCTAssertEqual(cat.code(for: "b"), 1)
        XCTAssertEqual(cat.code(for: "nonexistent"), nil)
    }

    func testCategoricalValueCounts() {
        let cat = Categorical(values: ["a", "b", "a", "c", "a", "b"])
        let counts = cat.valueCounts()
        XCTAssertEqual(counts["a"], 3)
        XCTAssertEqual(counts["b"], 2)
        XCTAssertEqual(counts["c"], 1)
    }

    func testAddCategory() {
        var cat = Categorical(categories: ["a", "b"], ordered: false, codes: [0, 1, 0])
        cat.addCategory("c")
        XCTAssertEqual(cat.categories, ["a", "b", "c"])
        XCTAssertEqual(cat.codes, [0, 1, 0])
    }

    func testRemoveCategory() {
        var cat = Categorical(categories: ["a", "b", "c"], ordered: false, codes: [0, 1, 2, 1])
        cat.removeCategory("b")
        XCTAssertEqual(cat.categories, ["a", "c"])
        XCTAssertEqual(cat.codes, [0, -1, 1, -1])
    }

    func testAsStrings() {
        let cat = Categorical(categories: ["x", "y", "z"], ordered: false, codes: [0, 1, 2, 0])
        XCTAssertEqual(cat.asStrings(), ["x", "y", "z", "x"])
    }

    func testSeriesCategorize() {
        let s = Series(["dog", "cat", "dog", "bird"], name: "pets")
        let (_, cat) = s.categorize()
        XCTAssertEqual(cat.categories.sorted(), ["bird", "cat", "dog"])
    }
}
