import XCTest
@testable import PandaSwift

final class Phase7AccessorTests: XCTestCase {

    // MARK: - 7.1: StringAccessor (.str)

    func testStrSplit() {
        let s = Series(["a,b,c", "d,e", "f"], name: "tags")
        let result = s.str.split(",")
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result[0].values, ["a", "d", "f"])
        XCTAssertEqual(result[1].values, ["b", "e", ""])
    }

    func testStrExtract() {
        let s = Series(["abc123", "def456", "ghi789"], name: "code")
        let result = s.str.extract("([a-z]+)(\\d+)")
        XCTAssertEqual(result.values, ["abc", "def", "ghi"])
    }

    func testStrFindall() {
        let s = Series(["a1b2", "c3", ""], name: "data")
        let result = s.str.findall("\\d")
        XCTAssertTrue(result.values[0].contains("1"))
        XCTAssertTrue(result.values[0].contains("2"))
        XCTAssertTrue(result.values[2].contains("[]"))
    }

    func testStrFullmatch() {
        let s = Series(["abc", "ab", "abcd"], name: "txt")
        let result = s.str.fullmatch("ab")
        XCTAssertEqual(result.values, [false, true, false])
    }

    func testStrGet() {
        let s = Series(["hello", "world"], name: "w")
        XCTAssertEqual(s.str.get(0).values, ["h", "w"])
        XCTAssertEqual(s.str.get(1).values, ["e", "o"])
    }

    func testStrJoin() {
        let s = Series(["a", "b", "c"], name: "chars")
        XCTAssertEqual(s.str.join(","), "a,b,c")
    }

    func testStrPad() {
        let s = Series(["a", "bc", "def"], name: "p")
        let left = s.str.pad(3, side: "left", pad: "0")
        XCTAssertEqual(left.values, ["00a", "0bc", "def"])
        let right = s.str.pad(3, side: "right", pad: "0")
        XCTAssertEqual(right.values, ["a00", "bc0", "def"])
    }

    func testStrRepeat() {
        let s = Series(["a", "b"], name: "r")
        XCTAssertEqual(s.str.repeat(3).values, ["aaa", "bbb"])
    }

    func testStrSlice() {
        let s = Series(["abcdef", "ghijkl"], name: "sl")
        XCTAssertEqual(s.str.slice(start: 1, stop: 4).values, ["bcd", "hij"])
        XCTAssertEqual(s.str.slice(start: 2).values, ["cdef", "ijkl"])
    }

    func testStrWrap() {
        let s = Series(["abcdef", "ghijkl"], name: "wr")
        let result = s.str.wrap(3)
        XCTAssertTrue(result.values[0].contains("\n"))
    }

    func testStrZfill() {
        let s = Series(["1", "23", "456"], name: "z")
        XCTAssertEqual(s.str.zfill(3).values, ["001", "023", "456"])
    }

    func testStrIsAlpha() {
        let s = Series(["abc", "123", "a1b", ""], name: "ia")
        XCTAssertEqual(s.str.isAlpha().values, [true, false, false, false])
    }

    func testStrIsNumeric() {
        let s = Series(["123", "abc", "12a", ""], name: "in")
        XCTAssertEqual(s.str.isNumeric().values, [true, false, false, false])
    }

    func testStrIsAlnum() {
        let s = Series(["abc", "123", "a1b", "-"], name: "ial")
        XCTAssertEqual(s.str.isAlnum().values, [true, true, true, false])
    }

    func testStrIsDigit() {
        let s = Series(["123", "abc", ""], name: "id")
        XCTAssertEqual(s.str.isDigit().values, [true, false, false])
    }

    func testStrIsSpace() {
        let s = Series(["   ", "a b", ""], name: "is")
        XCTAssertEqual(s.str.isSpace().values, [true, false, false])
    }

    func testStrIsLower() {
        let s = Series(["abc", "Abc", "123", ""], name: "il")
        XCTAssertEqual(s.str.isLower().values, [true, false, false, false])
    }

    func testStrIsUpper() {
        let s = Series(["ABC", "Abc", ""], name: "iu")
        XCTAssertEqual(s.str.isUpper().values, [true, false, false])
    }

    func testStrIsTitle() {
        let s = Series(["Hello World", "Hello world", "hello", ""], name: "it")
        XCTAssertEqual(s.str.isTitle().values, [true, false, false, false])
    }

    func testStrExtractAll() {
        let s = Series(["a1b2", "c3d4"], name: "ea")
        let result = s.str.extractAll("(\\D)(\\d)")
        XCTAssertEqual(result.count, 4)
    }

    // MARK: - 7.2: DatetimeAccessor (.dt)

    func testDtFieldAccess() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 6, day: 15, hour: 14, minute: 30, second: 45))!
        let d2 = calendar.date(from: DateComponents(year: 2024, month: 1, day: 1, hour: 0, minute: 0, second: 0))!
        let col = AnySeries.datetime([d1, d2], name: "dates")
        let df = DataFrame(cols: [("dates", col)])

        guard let dt = df["dates"]?.dt else { XCTFail("dt accessor should be available"); return }
        XCTAssertEqual(dt.year.values, [2023, 2024])
        XCTAssertEqual(dt.month.values, [6, 1])
        XCTAssertEqual(dt.day.values, [15, 1])
        XCTAssertEqual(dt.hour.values, [14, 0])
        XCTAssertEqual(dt.minute.values, [30, 0])
        XCTAssertEqual(dt.second.values, [45, 0])
    }

    func testDtQuarter() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 3, day: 1))!
        let d2 = calendar.date(from: DateComponents(year: 2023, month: 7, day: 1))!
        let d3 = calendar.date(from: DateComponents(year: 2023, month: 11, day: 1))!
        let col = AnySeries.datetime([d1, d2, d3], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        XCTAssertEqual(dt.quarter.values, [1, 3, 4])
    }

    func testDtDayOfYear() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 1, day: 1))!
        let d2 = calendar.date(from: DateComponents(year: 2023, month: 12, day: 31))!
        let col = AnySeries.datetime([d1, d2], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        XCTAssertEqual(dt.dayofyear.values.count, 2)
    }

    func testDtWeekOfYear() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 1, day: 1))!
        let col = AnySeries.datetime([d1], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        XCTAssertTrue(dt.weekofyear.values[0] > 0)
    }

    func testDtIsLeapYear() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2020, month: 1, day: 1))!
        let d2 = calendar.date(from: DateComponents(year: 2021, month: 1, day: 1))!
        let col = AnySeries.datetime([d1, d2], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        XCTAssertEqual(dt.isLeapYear.values, [true, false])
    }

    func testDtDaysInMonth() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 2, day: 1))!
        let d2 = calendar.date(from: DateComponents(year: 2024, month: 2, day: 1))!
        let col = AnySeries.datetime([d1, d2], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        XCTAssertEqual(dt.daysInMonth.values, [28, 29])
    }

    func testDtWeekday() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 1, day: 2))! // Monday
        let col = AnySeries.datetime([d1], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        XCTAssertTrue(dt.weekday.values[0] >= 1 && dt.weekday.values[0] <= 7)
    }

    func testDtStrftime() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 6, day: 15))!
        let col = AnySeries.datetime([d1], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        let result = dt.strftime("yyyy-MM-dd")
        XCTAssertEqual(result.values[0], "2023-06-15")
    }

    func testDtDateAndTime() {
        let calendar = Calendar.current
        let d1 = calendar.date(from: DateComponents(year: 2023, month: 6, day: 15, hour: 14, minute: 30, second: 0))!
        let col = AnySeries.datetime([d1], name: "d")
        let df = DataFrame(cols: [("d", col)])
        guard let dt = df["d"]?.dt else { XCTFail(); return }
        XCTAssertEqual(dt.date.values[0], "2023-06-15")
        XCTAssertEqual(dt.time.values[0], "14:30:00")
    }

    // MARK: - 7.3: CatAccessor (.cat)

    func testCatCategories() {
        let cat = Categorical(values: ["a", "b", "a", "c", "b"])
        // Test basic categorical properties
        XCTAssertEqual(cat.categories.sorted(), ["a", "b", "c"])
        XCTAssertEqual(cat.valueCounts()["a"], 2)
    }

    func testCatSetCategories() {
        let cat = Categorical(values: ["a", "b", "a", "c", "b"])
        let s = Series(cat.asStrings(), name: "cat")
        let accessor = CatAccessor(s, categorical: cat)
        let result = accessor.setCategories(["c", "b", "a"])
        XCTAssertEqual(result.values, ["a", "b", "a", "c", "b"])
    }

    func testCatReorderCategories() {
        let cat = Categorical(values: ["a", "b", "c", "a"])
        let s = Series(cat.asStrings(), name: "cat")
        let accessor = CatAccessor(s, categorical: cat)
        let (result, _) = accessor.reorderCategories(["c", "b", "a"])
        XCTAssertEqual(result.values, ["a", "b", "c", "a"])
    }

    func testCatRemoveCategories() {
        let cat = Categorical(values: ["a", "b", "c", "a", "b"])
        let s = Series(cat.asStrings(), name: "cat")
        let accessor = CatAccessor(s, categorical: cat)
        let (result, _) = accessor.removeCategories(["c"])
        let nonEmpty = result.values.filter { !$0.isEmpty }
        XCTAssertEqual(nonEmpty.count, 4)
    }

    func testCatAddCategories() {
        let cat = Categorical(values: ["a", "b", "a"])
        let s = Series(cat.asStrings(), name: "cat")
        let accessor = CatAccessor(s, categorical: cat)
        let (result, newCat) = accessor.addCategories(["c", "d"])
        XCTAssertEqual(result.values, ["a", "b", "a"])
        XCTAssertTrue(newCat.categories.contains("c"))
    }

    func testCatRemoveUnused() {
        let cat = Categorical(values: ["a", "b", "a"])
        var cat2 = cat
        cat2.addCategory("c")
        let s = Series(cat2.asStrings(), name: "cat")
        let accessor = CatAccessor(s, categorical: cat2)
        let (_, cleaned) = accessor.removeUnusedCategories()
        XCTAssertFalse(cleaned.categories.contains("c"))
    }

    func testCatValueCounts() {
        let cat = Categorical(values: ["a", "b", "a", "c", "b", "b"])
        let s = Series(cat.asStrings(), name: "cat")
        let accessor = CatAccessor(s, categorical: cat)
        let counts = accessor.valueCounts()
        XCTAssertEqual(counts["a"], 2)
        XCTAssertEqual(counts["b"], 3)
        XCTAssertEqual(counts["c"], 1)
    }

    // MARK: - 7.4: DataFrame.dtypes, .select_dtypes

    func testDtypes() {
        let a = AnySeries.float([1.0, 2.0], name: "x")
        let b = AnySeries.string(["a", "b"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let dtypes = df.dtypes
        XCTAssertEqual(dtypes.count, 2)
    }

    func testSelectDtypes() {
        let a = AnySeries.float([1.0, 2.0], name: "x")
        let b = AnySeries.string(["a", "b"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let numeric = df.select_dtypes(include: [.float64(nullable: false)])
        XCTAssertEqual(numeric.columnNames, ["x"])
    }

    func testSelectDtypesExclude() {
        let a = AnySeries.float([1.0, 2.0], name: "x")
        let b = AnySeries.string(["a", "b"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let result = df.select_dtypes(exclude: [.string(nullable: false)])
        XCTAssertEqual(result.columnNames, ["x"])
    }

    // MARK: - 7.5: DataFrame info, memory_usage, properties

    func testProperties() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "x")
        let b = AnySeries.string(["a", "b", "c"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        XCTAssertEqual(df.ndim, 2)
        XCTAssertEqual(df.size, 6)
        XCTAssertFalse(df.empty)
        XCTAssertEqual(df.axes.count, 2)
    }

    func testEmptyProperties() {
        let df = DataFrame()
        XCTAssertTrue(df.empty)
        XCTAssertEqual(df.size, 0)
    }

    func testMemoryUsage() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "x")
        let b = AnySeries.string(["a", "b", "c"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let mem = df.memory_usage()
        XCTAssertTrue(mem["x"]! > 0)
        XCTAssertTrue(mem["y"]! > 0)
    }

    func testInfo() {
        let a = AnySeries.float([1.0, 2.0, 3.0], name: "x")
        let b = AnySeries.string(["a", "b", "c"], name: "y")
        let df = DataFrame(cols: [("x", a), ("y", b)])
        let info = df.info()
        XCTAssertTrue(info.contains("Rows: 3"))
        XCTAssertTrue(info.contains("Columns: 2"))
        XCTAssertTrue(info.contains("x"))
        XCTAssertTrue(info.contains("y"))
    }
}
