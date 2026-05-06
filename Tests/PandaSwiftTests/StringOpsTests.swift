import XCTest
@testable import PandaSwift

final class StringOpsTests: XCTestCase {

    func testLowercased() {
        let s = Series(["Hello", "WORLD", "Swift"], name: "text")
        XCTAssertEqual(s.lowercased().values, ["hello", "world", "swift"])
    }

    func testUppercased() {
        let s = Series(["hello", "world"])
        XCTAssertEqual(s.uppercased().values, ["HELLO", "WORLD"])
    }

    func testContains() {
        let s = Series(["hello world", "foo bar", "baz"])
        XCTAssertEqual(s.contains("o").values, [true, true, false])
    }

    func testContainsCaseInsensitive() {
        let s = Series(["Hello", "WORLD"])
        XCTAssertEqual(s.contains("hello", caseSensitive: false).values, [true, false])
    }

    func testReplace() {
        let s = Series(["a-b", "c-d", "e-f"])
        XCTAssertEqual(s.replace("-", with: "_").values, ["a_b", "c_d", "e_f"])
    }

    func testStrip() {
        let s = Series(["  hello  ", "\tworld\n", "ok"])
        XCTAssertEqual(s.strip().values, ["hello", "world", "ok"])
    }

    func testStartsWith() {
        let s = Series(["apple", "banana", "apricot"])
        XCTAssertEqual(s.startsWith("ap").values, [true, false, true])
    }

    func testEndsWith() {
        let s = Series(["hello.txt", "world.jpg", "data.txt"])
        XCTAssertEqual(s.endsWith(".txt").values, [true, false, true])
    }

    func testStrLen() {
        let s = Series(["a", "ab", "abc"])
        let result = s.strLen()
        XCTAssertEqual(result.values, [1, 2, 3])
    }
}
