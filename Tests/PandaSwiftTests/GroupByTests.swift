import XCTest
@testable import PandaSwift

final class GroupByTests: XCTestCase {

    func makeSalesDF() -> DataFrame {
        DataFrame([
            "dept": AnySeries(Series(["Eng", "Sales", "Eng", "HR", "Sales", "Eng"])),
            "amount": AnySeries(Series([100.0, 200.0, 150.0, 75.0, 250.0, 120.0])),
        ])
    }

    func testGroupBySum() {
        let df = makeSalesDF()
        let gb = df.groupby("dept")
        let result = gb.sum("amount")!
        XCTAssertEqual(result.shape.rows, 3)
        let amt: Series<Double>? = result["amount"]?.cast()
        XCTAssertNotNil(amt)
        let amounts = amt!.values.sorted()
        XCTAssertEqual(amounts, [75.0, 370.0, 450.0])
    }

    func testGroupByMean() {
        let df = makeSalesDF()
        let result = df.groupby("dept").mean("amount")!
        let amt: Series<Double>? = result["amount"]?.cast()
        let amounts = amt!.values.sorted()
        XCTAssertEqual(amounts[0], 75.0, accuracy: 0.01)
        XCTAssertEqual(amounts[1], 123.33, accuracy: 0.01)
        XCTAssertEqual(amounts[2], 225.0, accuracy: 0.01)
    }

    func testGroupByCount() {
        let df = makeSalesDF()
        let result = df.groupby("dept").count()
        XCTAssertEqual(result.shape.rows, 3)
        let counts: Series<Double>? = result["count"]?.cast()
        let sorted = counts!.values.sorted()
        XCTAssertEqual(sorted, [1.0, 2.0, 3.0])
    }

    func testGroupByMax() {
        let df = makeSalesDF()
        let result = df.groupby("dept").max("amount")!
        let amt: Series<Double>? = result["amount"]?.cast()
        let amounts = amt!.values.sorted()
        XCTAssertEqual(amounts, [75.0, 150.0, 250.0])
    }

    func testGroupByMin() {
        let df = makeSalesDF()
        let result = df.groupby("dept").min("amount")!
        let amt: Series<Double>? = result["amount"]?.cast()
        let amounts = amt!.values.sorted()
        XCTAssertEqual(amounts, [75.0, 100.0, 200.0])
    }

    func testGroupByKeyColumnPreserved() {
        let df = makeSalesDF()
        let result = df.groupby("dept").sum("amount")!
        let depts: Series<String>? = result["dept"]?.cast()
        XCTAssertNotNil(depts)
        XCTAssertTrue(depts!.values.contains("Eng"))
        XCTAssertTrue(depts!.values.contains("Sales"))
        XCTAssertTrue(depts!.values.contains("HR"))
    }

    func testGroupByIntKey() {
        let df = DataFrame([
            "grp": AnySeries(Series([1, 1, 2, 2, 3])),
            "val": AnySeries(Series([10.0, 20.0, 30.0, 40.0, 50.0])),
        ])
        let result = df.groupby("grp").sum("val")!
        let keys: Series<Int>? = result["grp"]?.cast()
        XCTAssertEqual(keys?.values.sorted(), [1, 2, 3])
    }
}
