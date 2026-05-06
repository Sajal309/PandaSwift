import XCTest
@testable import PandaSwift

final class EncodingTests: XCTestCase {

    func makeColorDF() -> DataFrame {
        DataFrame([
            "color": AnySeries(Series(["red", "blue", "green", "red", "blue"])),
            "value": AnySeries(Series([10, 20, 30, 40, 50])),
        ])
    }

    func testOneHotEncode() {
        let df = makeColorDF()
        let encoded = df.oneHotEncode("color")!
        XCTAssertTrue(encoded.columnNames.contains("color_blue"))
        XCTAssertTrue(encoded.columnNames.contains("color_green"))
        XCTAssertTrue(encoded.columnNames.contains("color_red"))
        XCTAssertTrue(encoded.columnNames.contains("value"))
        XCTAssertEqual(encoded.shape.rows, 5)
    }

    func testOneHotEncodeWithPrefix() {
        let df = makeColorDF()
        let encoded = df.oneHotEncode("color", prefix: "clr")!
        XCTAssertTrue(encoded.columnNames.contains("clr_red"))
    }

    func testLabelEncode() {
        let df = makeColorDF()
        let (leDF, labelMap) = df.labelEncode("color")!
        XCTAssertFalse(labelMap.isEmpty)
        let encoded: Series<Int>? = leDF["color"]?.castOrFill(0)
        XCTAssertNotNil(encoded)
    }

    func testOneHotEncodeBinaryValues() {
        let df = DataFrame([
            "color": AnySeries(Series(["red", "blue", "green", "red", "blue"])),
            "value": AnySeries(Series([10, 20, 30, 40, 50])),
        ])
        let encoded = df.oneHotEncode("color")!
        let redCol: Series<Int>? = encoded["color_red"]?.castOrFill(0)
        XCTAssertEqual(redCol?.values, [1, 0, 0, 1, 0])
    }
}
