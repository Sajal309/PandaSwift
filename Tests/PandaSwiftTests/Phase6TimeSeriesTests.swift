import XCTest
@testable import PandaSwift

final class Phase6TimeSeriesTests: XCTestCase {

    func testDatetimeIndexCreation() {
        let dates = [Date(timeIntervalSince1970: 1700000000)]
        let idx = DatetimeIndex(dates)
        XCTAssertEqual(idx.count, 1)
    }

    func testDatetimeIndexDTMethods() {
        let cal = Calendar.current
        let d = cal.date(from: DateComponents(year: 2024, month: 6, day: 15))!
        let idx = DatetimeIndex([d])
        XCTAssertEqual(idx.dtYear(), [2024])
        XCTAssertEqual(idx.dtMonth(), [6])
        XCTAssertEqual(idx.dtDay(), [15])
    }

    func testDatetimeIndexWeekday() {
        let cal = Calendar.current
        let mon = cal.date(from: DateComponents(year: 2024, month: 6, day: 17))!
        let idx = DatetimeIndex([mon])
        XCTAssertEqual(idx.dtWeekday(), [2])
    }

    func testDatetimeIndexQuarter() {
        let cal = Calendar.current
        let dates = [
            cal.date(from: DateComponents(year: 2024, month: 2, day: 1))!,
            cal.date(from: DateComponents(year: 2024, month: 5, day: 1))!,
            cal.date(from: DateComponents(year: 2024, month: 8, day: 1))!,
            cal.date(from: DateComponents(year: 2024, month: 11, day: 1))!,
        ]
        let idx = DatetimeIndex(dates)
        XCTAssertEqual(idx.dtQuarter(), [1, 2, 3, 4])
    }

    func testDatetimeIndexFloor() {
        let cal = Calendar.current
        let d = cal.date(from: DateComponents(year: 2024, month: 6, day: 15, hour: 14, minute: 30))!
        let idx = DatetimeIndex([d])
        let f = idx.dtFloor(.day)
        let expected = cal.date(from: DateComponents(year: 2024, month: 6, day: 15))!
        XCTAssertEqual(f.dates[0], expected)
    }

    func testDatetimeIndexCeil() {
        let cal = Calendar.current
        let d = cal.date(from: DateComponents(year: 2024, month: 6, day: 15, hour: 14, minute: 30))!
        let idx = DatetimeIndex([d])
        let c = idx.dtCeil(.day)
        let expected = cal.date(from: DateComponents(year: 2024, month: 6, day: 16))!
        XCTAssertEqual(c.dates[0], expected)
    }

    func testDatetimeIndexStrftime() {
        let d = Date(timeIntervalSince1970: 1700000000)
        let idx = DatetimeIndex([d])
        let fmt = idx.strftime("yyyy")
        XCTAssertEqual(fmt, ["2023"])
    }

    func testDatetimeIndexSlice() {
        let dates = (0..<5).map { Date(timeIntervalSince1970: 1700000000 + Double($0) * 86400) }
        let idx = DatetimeIndex(dates)
        let s = idx.slice(1..<4)
        XCTAssertEqual(s.count, 3)
    }

    func testTimedeltaIndexCreation() {
        let idx = TimedeltaIndex([3600, 7200], unit: .second)
        XCTAssertEqual(idx.count, 2)
        XCTAssertEqual(idx.totalSeconds, [3600, 7200])
    }

    func testTimedeltaIndexFromStrings() {
        let idx = TimedeltaIndex(from: ["1 day", "2 days"], unit: .second)
        XCTAssertEqual(idx.count, 2)
        XCTAssertGreaterThan(idx.totalSeconds[0], 80000)
    }

    func testTimedeltaIndexSlice() {
        let idx = TimedeltaIndex([1, 2, 3, 4, 5], unit: .second)
        let s = idx.slice(1..<4)
        XCTAssertEqual(s.count, 3)
    }

    func testDateRange() {
        let dr = dateRange(start: "2024-01-01", end: "2024-01-05")
        XCTAssertEqual(dr?.count, 5)
    }

    func testDateRangePeriods() {
        let dr = dateRange(start: "2024-01-01", periods: 5)
        XCTAssertEqual(dr?.count, 5)
    }

    func testDateRangeMonthly() {
        let dr = dateRange(start: "2024-01-01", end: "2024-06-01", freq: .month(1))
        XCTAssertEqual(dr?.count, 6)
    }

    func testBdateRange() {
        let start = Date(timeIntervalSince1970: 1701388800)
        let dr = bdateRange(start: start, periods: 5)
        XCTAssertEqual(dr.count, 5)
    }

    func testToDatetimeISO() {
        let dates = toDatetime(["2024-01-15T08:30:00Z"])
        XCTAssertNotNil(dates[0])
    }

    func testToDatetimeCustomFormat() {
        let dates = toDatetime(["15/01/2024"], format: "dd/MM/yyyy")
        XCTAssertNotNil(dates[0])
    }

    func testToDatetimeUnix() {
        let dates = toDatetime(["1700000000"])
        XCTAssertNotNil(dates[0])
    }

    func testTzLocalize() {
        let d = Date(timeIntervalSince1970: 1700000000)
        let idx = DatetimeIndex([d])
        let loc = idx.tzLocalize("America/New_York")
        XCTAssertNotNil(loc)
        XCTAssertEqual(loc?.timezone?.identifier, "America/New_York")
    }

    func testResampleAggregate() {
        let df = makeTSDF()
        let r = df.resample(by: "date", frequency: .month)
        let result = r.aggregate(operation: .mean)
        XCTAssertNotNil(result)
    }

    func testResampleOhlc() {
        let df = makeTSDF()
        let r = df.resample(by: "date", frequency: .month)
        let result = r.ohlc()
        XCTAssertNotNil(result)
    }

    func testRollingTimeWindow() {
        let s = Series<Double>([1, 2, 3, 4, 5])
        let dates = (0..<5).map { Date(timeIntervalSince1970: 1700000000 + Double($0) * 86400) }
        let r = s.rolling(window: "3D", on: dates)
        let mean = r.mean()
        XCTAssertEqual(mean.count, 5)
    }

    func testDtYear() {
        let s = AnySeries.string(["2024-01-15T08:30:00Z", "2023-06-20T12:00:00Z"])
        if let dt = s.dt { XCTAssertEqual(dt.year.values, [2024, 2023]) }
        else { XCTFail() }
    }

    func testDtMonth() {
        let s = AnySeries.string(["2024-03-15", "2024-07-20"])
        if let dt = s.dt { XCTAssertEqual(dt.month.values, [3, 7]) }
        else { XCTFail() }
    }

    func testDtWeekday() {
        let cal = Calendar.current
        let mon = cal.date(from: DateComponents(year: 2024, month: 6, day: 17))!
        let sun = cal.date(from: DateComponents(year: 2024, month: 6, day: 16))!
        let s = AnySeries.datetime([mon, sun])
        if let dt = s.dt { XCTAssertEqual(dt.weekday.values, [2, 1]) }
        else { XCTFail() }
    }

    func testDtQuarter() {
        let s = AnySeries.string(["2024-02-15", "2024-05-20", "2024-08-10", "2024-11-01"])
        if let dt = s.dt { XCTAssertEqual(dt.quarter.values, [1, 2, 3, 4]) }
        else { XCTFail() }
    }

    func testDtIsLeapYear() {
        let s = AnySeries.string(["2024-01-01", "2023-01-01"])
        if let dt = s.dt { XCTAssertEqual(dt.isLeapYear.values, [true, false]) }
        else { XCTFail() }
    }

    func testDtStrftime() {
        let s = AnySeries.string(["2024-06-15"])
        if let dt = s.dt { XCTAssertEqual(dt.strftime("yyyy-MM").values, ["2024-06"]) }
        else { XCTFail() }
    }

    func testDtFloor() {
        let s = AnySeries.string(["2024-06-15T14:30:00Z"])
        if let dt = s.dt {
            let f = dt.floor("D")
            XCTAssertTrue(f.values[0].contains("2024-06-15"))
        } else { XCTFail() }
    }

    func testDateConformsPandasType() {
        let s = Series<Date>([Date()])
        XCTAssertEqual(s.count, 1)
    }

    private func makeTSDF() -> DataFrame {
        DataFrame([
            "date": AnySeries(Series(["2024-01-01", "2024-02-01"])),
            "value": AnySeries(Series([10.0, 20.0])),
        ])
    }
}
