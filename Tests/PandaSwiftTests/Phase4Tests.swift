import XCTest
@testable import PandaSwift

final class GroupByAdvancedTests: XCTestCase {

    func makeDF() -> DataFrame {
        let name = AnySeries.string(["Alice", "Bob", "Alice", "Bob", "Charlie"], name: "name")
        let score = AnySeries.float([10.0, 20.0, 30.0, 40.0, 50.0], name: "score")
        let age = AnySeries.int64([25, 30, 25, 30, 35], name: "age")
        return DataFrame(cols: [("name", name), ("score", score), ("age", age)])
    }

    // MARK: - 4.1: GroupBy.agg with multiple functions

    func testAggMultiFunction() {
        let result = makeDF().groupby("name").agg(["score": [.sum, .mean]])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.columnNames.contains("score_sum"), true)
        XCTAssertEqual(result?.columnNames.contains("score_mean"), true)
    }

    func testAggNamedTuples() {
        let result = makeDF().groupby("name").agg([("score", .mean, "avg_score"), ("age", .max, "max_age")])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.columnNames.contains("avg_score"), true)
        XCTAssertEqual(result?.columnNames.contains("max_age"), true)
    }

    func testAggSingleOperation() {
        let result = makeDF().groupby("name").agg(operations: ["score": .sum])
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.colCount, 2)
    }

    // MARK: - 4.2: GroupBy.transform

    func testTransform() {
        let result = makeDF().groupby("name").transform("score", .mean)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.count, 5)
    }

    func testApply() {
        let result = makeDF().groupby("name").apply { group in
            let vals = group["score"]?.toValues() ?? []
            let sum = vals.compactMap { $0.doubleValue }.reduce(0, +)
            return .float64(sum)
        }
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.rowCount, 3)
        XCTAssertEqual(result?.columnNames.contains("result"), true)
    }

    func testApplySeries() {
        let result = makeDF().groupby("name").applySeries { group in
            group["score"]
        }
        XCTAssertNotNil(result)
    }

    func testFilter() {
        let result = makeDF().groupby("name").filter { group in
            let sum = group["score"]?.toValues().compactMap { $0.doubleValue }.reduce(0, +) ?? 0
            return sum > 50
        }
        XCTAssertEqual(result.rowCount, 2)
    }

    // MARK: - 4.3: GroupBy.first, last, nth, median, var, quantile

    func testFirst() {
        let result = makeDF().groupby("name").first()
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.rowCount, 3)
    }

    func testLast() {
        let result = makeDF().groupby("name").last()
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.rowCount, 3)
    }

    func testNth() {
        let result = makeDF().groupby("name").nth(0)
        XCTAssertNotNil(result)
    }

    func testNthOutOfBounds() {
        let result = makeDF().groupby("name").nth(5)
        XCTAssertNotNil(result)
    }

    func testMedian() {
        let result = makeDF().groupby("name").median("score")
        XCTAssertNotNil(result)
    }

    func testMedianAllNumeric() {
        let result = makeDF().groupby("name").median()
        XCTAssertNotNil(result)
    }

    func testVar() {
        let result = makeDF().groupby("name").var("score")
        XCTAssertNotNil(result)
    }

    func testQuantile() {
        let result = makeDF().groupby("name").quantile(0.5, "score")
        XCTAssertNotNil(result)
    }
}

final class MergeAdvancedTests: XCTestCase {

    func makeLeft() -> DataFrame {
        let id = AnySeries.int64([1, 2, 3], name: "id")
        let val = AnySeries.string(["a", "b", "c"], name: "val")
        return DataFrame(cols: [("id", id), ("val", val)])
    }

    func makeRight() -> DataFrame {
        let id = AnySeries.int64([1, 2, 4], name: "id")
        let extra = AnySeries.string(["x", "y", "z"], name: "extra")
        return DataFrame(cols: [("id", id), ("extra", extra)])
    }

    // MARK: - 4.4: Enhanced merge (indicator, validate)

    func testMergeIndicator() throws {
        let result = try makeLeft().merge(makeRight(), how: .outer, on: ["id"], indicator: true)
        XCTAssertNotNil(result)
        XCTAssertTrue(result?.columnNames.contains("_merge") ?? false)
    }

    func testMergeValidate() throws {
        let result = try makeLeft().merge(makeRight(), how: .inner, on: ["id"], validate: "many_to_many")
        XCTAssertNotNil(result)
    }

    func testMergeValidateFail() {
        let left = DataFrame(cols: [("id", AnySeries.int64([1, 1, 2], name: "id")), ("v", AnySeries.string(["a", "b", "c"], name: "v"))])
        let right = DataFrame(cols: [("id", AnySeries.int64([1, 2], name: "id")), ("x", AnySeries.string(["x", "y"], name: "x"))])
        XCTAssertThrowsError(try left.merge(right, how: .inner, on: ["id"], validate: "one_to_one"))
    }

    func testMergeLeftOnRightOn() throws {
        let left = DataFrame(cols: [("lid", AnySeries.int64([1, 2, 3], name: "lid")), ("v", AnySeries.string(["a", "b", "c"], name: "v"))])
        let right = DataFrame(cols: [("rid", AnySeries.int64([1, 2, 4], name: "rid")), ("x", AnySeries.string(["x", "y", "z"], name: "x"))])
        let result = try left.merge(right, how: .inner, leftOn: ["lid"], rightOn: ["rid"])
        XCTAssertNotNil(result)
    }

    func testMergeLeftIndexRightIndex() throws {
        let left = DataFrame(cols: [("v", AnySeries.string(["a", "b"], name: "v"))], index: Index(["k1", "k2"]))
        let right = DataFrame(cols: [("x", AnySeries.string(["x", "y"], name: "x"))], index: Index(["k1", "k2"]))
        let result = try left.merge(right, how: .inner, leftIndex: true, rightIndex: true)
        XCTAssertNotNil(result)
    }

    // MARK: - 4.5: DataFrame.join

    func testJoin() {
        let left = DataFrame(cols: [("id", AnySeries.int64([1, 2, 3], name: "id")), ("a", AnySeries.string(["x", "y", "z"], name: "a"))])
        let right = DataFrame(cols: [("id", AnySeries.int64([1, 2, 4], name: "id")), ("b", AnySeries.string(["p", "q", "r"], name: "b"))])
        let result = left.join(right, on: "id", how: .inner)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.rowCount, 2)
    }

    func testJoinIndex() {
        let left = DataFrame(cols: [("a", AnySeries.string(["x", "y"], name: "a"))], index: Index(["r1", "r2"]))
        let right = DataFrame(cols: [("b", AnySeries.string(["p", "q"], name: "b"))], index: Index(["r1", "r2"]))
        let result = left.join(right)
        XCTAssertNotNil(result)
    }

    // MARK: - 4.6: merge_asof, merge_ordered

    func testMergeAsof() {
        let left = DataFrame(cols: [("t", AnySeries.int64([1, 5, 10], name: "t")), ("v", AnySeries.string(["a", "b", "c"], name: "v"))])
        let right = DataFrame(cols: [("t", AnySeries.int64([2, 3, 8], name: "t")), ("x", AnySeries.string(["x", "y", "z"], name: "x"))])
        let result = left.merge_asof(right, on: "t")
        XCTAssertNotNil(result)
    }

    func testMergeOrdered() {
        let left = DataFrame(cols: [("t", AnySeries.int64([1, 3, 5], name: "t")), ("v", AnySeries.string(["a", "b", "c"], name: "v"))])
        let right = DataFrame(cols: [("t", AnySeries.int64([2, 4, 6], name: "t")), ("x", AnySeries.string(["x", "y", "z"], name: "x"))])
        let result = left.merge_ordered(right, on: "t")
        XCTAssertNotNil(result)
    }
}

final class ConcatReshapeTests: XCTestCase {

    // MARK: - 4.7: Enhanced concat

    func testConcatInnerJoin() throws {
        let a = DataFrame(cols: [("x", AnySeries.float([1, 2], name: "x")), ("y", AnySeries.string(["a", "b"], name: "y"))])
        let b = DataFrame(cols: [("x", AnySeries.float([3, 4], name: "x"))])
        let result = try DataFrame.concat([a, b], join: "inner")
        XCTAssertEqual(result.colCount, 1)
        XCTAssertEqual(result.columnNames, ["x"])
    }

    func testConcatKeys() throws {
        let a = DataFrame(cols: [("x", AnySeries.float([1, 2], name: "x"))])
        let b = DataFrame(cols: [("x", AnySeries.float([3, 4], name: "x"))])
        let result = try DataFrame.concat([a, b], keys: ["A", "B"])
        XCTAssertEqual(result.rowCount, 4)
        XCTAssertTrue(result.index.labels[0].hasPrefix("A_"))
        XCTAssertTrue(result.index.labels[2].hasPrefix("B_"))
    }

    func testConcatVerifyIntegrity() throws {
        let a = DataFrame(cols: [("x", AnySeries.float([1, 2], name: "x"))], index: Index(["a", "b"]))
        let b = DataFrame(cols: [("x", AnySeries.float([3, 4], name: "x"))], index: Index(["c", "d"]))
        let result = try DataFrame.concat([a, b], verifyIntegrity: true)
        XCTAssertEqual(result.rowCount, 4)
    }

    func testConcatVerifyIntegrityFail() {
        let a = DataFrame(cols: [("x", AnySeries.float([1, 2], name: "x"))], index: Index(["a", "b"]))
        let b = DataFrame(cols: [("x", AnySeries.float([3, 4], name: "x"))], index: Index(["a", "c"]))
        XCTAssertThrowsError(try DataFrame.concat([a, b], verifyIntegrity: true))
    }

    // MARK: - 4.8: melt, stack, unstack, explode

    func testMelt() {
        let a = AnySeries.float([1.0, 2.0], name: "A")
        let b = AnySeries.float([3.0, 4.0], name: "B")
        let df = DataFrame(cols: [("A", a), ("B", b)], index: Index(["x", "y"]))
        let result = df.melt(idVars: nil, valueVars: ["A", "B"])
        XCTAssertEqual(result.rowCount, 4)
        XCTAssertEqual(result.colCount, 2)
    }

    func testMeltWithIdVars() {
        let id = AnySeries.string(["r0", "r1"], name: "id")
        let a = AnySeries.float([1.0, 2.0], name: "A")
        let b = AnySeries.float([3.0, 4.0], name: "B")
        let df = DataFrame(cols: [("id", id), ("A", a), ("B", b)])
        let result = df.melt(idVars: ["id"])
        XCTAssertEqual(result.rowCount, 4)
        XCTAssertTrue(result.columnNames.contains("id"))
        XCTAssertTrue(result.columnNames.contains("variable"))
        XCTAssertTrue(result.columnNames.contains("value"))
    }

    func testStack() {
        let a = AnySeries.float([1.0, 2.0], name: "A")
        let b = AnySeries.float([3.0, 4.0], name: "B")
        let df = DataFrame(cols: [("A", a), ("B", b)], index: Index(["x", "y"]))
        let result = df.stack()
        XCTAssertEqual(result.rowCount, 4)
    }

    func testUnstack() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "A")
        let b = AnySeries.float([4.0, 5.0, 6.0], name: "B")
        let df = DataFrame(cols: [("A", a), ("B", b)], index: Index(["x", "y", "z"]))
        let stacked = df.stack()
        let result = stacked.unstack()
        XCTAssertNotNil(result)
    }

    func testExplode() {
        let tags = AnySeries.string(["a,b", "c,d,e", "f"], name: "tags")
        let df = DataFrame(cols: [("tags", tags)])
        let result = df.explode("tags", separator: ",")
        XCTAssertEqual(result.rowCount, 6)
    }
}

final class CrosstabTests: XCTestCase {

    // MARK: - 4.9: crosstab, factorize

    func testCrosstab() {
        let index = Series(["cat", "dog", "cat", "dog", "cat"], name: "animal")
        let columns = Series(["red", "blue", "red", "red", "blue"], name: "color")
        let result = DataFrame.crosstab(index: index, columns: columns)
        XCTAssertNotNil(result)
        XCTAssertEqual(result?.colCount, 3)
    }

    func testCrosstabWithValues() {
        let index = Series(["a", "a", "b"], name: "idx")
        let columns = Series(["x", "y", "x"], name: "col")
        let values = Series([1.0, 2.0, 3.0], name: "vals")
        let result = DataFrame.crosstab(index: index, columns: columns, values: values, aggFunc: .sum)
        XCTAssertNotNil(result)
    }

    func testCrosstabNormalize() {
        let index = Series(["a", "a", "b", "b"], name: "idx")
        let columns = Series(["x", "x", "x", "y"], name: "col")
        let result = DataFrame.crosstab(index: index, columns: columns, normalize: true)
        XCTAssertNotNil(result)
    }

    func testCrosstabMargins() {
        let index = Series(["a", "a", "b", "b"], name: "idx")
        let columns = Series(["x", "y", "x", "y"], name: "col")
        let result = DataFrame.crosstab(index: index, columns: columns, margins: true)
        XCTAssertNotNil(result)
        XCTAssertTrue(result?.columnNames.contains("All") ?? false)
    }

    func testCrosstabInstance() {
        let animal = AnySeries.string(["cat", "dog", "cat"], name: "animal")
        let color = AnySeries.string(["red", "blue", "red"], name: "color")
        let df = DataFrame(cols: [("animal", animal), ("color", color)])
        let result = df.crosstab(index: "animal", columns: "color")
        XCTAssertNotNil(result)
    }

    func testFactorize() {
        let s = Series(["a", "b", "a", "c", "b"], name: "letters")
        let (codes, categories) = DataFrame.factorize(s)
        XCTAssertEqual(codes, [0, 1, 0, 2, 1])
        XCTAssertEqual(categories, ["a", "b", "c"])
    }

    func testFactorizeDataFrame() {
        let labels = AnySeries.string(["cat", "dog", "cat", "bird"], name: "labels")
        let df = DataFrame(cols: [("labels", labels)])
        let (codes, categories) = df.factorize("labels")!
        XCTAssertEqual(categories.count, 3)
        XCTAssertEqual(codes, [0, 1, 0, 2])
    }

    func testFactorizeGeneric() {
        let s = Series([3, 1, 3, 2, 1], name: "nums")
        let (codes, categories) = DataFrame.factorize(s)
        XCTAssertEqual(codes, [0, 1, 0, 2, 1])
    }
}
