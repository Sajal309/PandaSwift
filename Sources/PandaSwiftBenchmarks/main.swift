import Foundation
import PandaSwift

struct Config {
    var rows = 100_000
    var groups = 100
    var iterations = 5
    var warmups = 1
    var cases: Set<String>? = nil
    var csvPath = "/tmp/pandaswift_benchmark.csv"
}

struct BenchmarkResult: Encodable {
    let library: String
    let caseName: String
    let rows: Int
    let groups: Int
    let iterations: Int
    let medianSeconds: Double
    let bestSeconds: Double
    let checksum: Double

    enum CodingKeys: String, CodingKey {
        case library
        case caseName = "case"
        case rows
        case groups
        case iterations
        case medianSeconds = "median_seconds"
        case bestSeconds = "best_seconds"
        case checksum
    }
}

let allCases = [
    "dataframe_construct",
    "series_sum",
    "series_arithmetic",
    "boolean_filter",
    "sort_values",
    "groupby_sum",
    "rolling_mean_64",
    "merge_inner",
    "corr_4cols",
    "csv_roundtrip",
]

func parseConfig() -> Config {
    var config = Config()
    var args = Array(CommandLine.arguments.dropFirst())

    if args.first == "--" {
        args.removeFirst()
    }

    var index = 0
    while index < args.count {
        let arg = args[index]
        func nextValue() -> String? {
            guard index + 1 < args.count else { return nil }
            index += 1
            return args[index]
        }

        switch arg {
        case "--rows":
            if let value = nextValue(), let parsed = Int(value) { config.rows = parsed }
        case "--groups":
            if let value = nextValue(), let parsed = Int(value) { config.groups = parsed }
        case "--iterations":
            if let value = nextValue(), let parsed = Int(value) { config.iterations = parsed }
        case "--warmups":
            if let value = nextValue(), let parsed = Int(value) { config.warmups = parsed }
        case "--cases":
            if let value = nextValue() {
                config.cases = Set(value.split(separator: ",").map(String.init))
            }
        case "--csv-path":
            if let value = nextValue() { config.csvPath = value }
        case "--help", "-h":
            print("""
            Usage: swift run -c release PandaSwiftBenchmarks -- [options]

            Options:
              --rows N          Dataset rows. Default: 100000
              --groups N        Number of string group keys. Default: 100
              --iterations N    Timed iterations per case. Default: 5
              --warmups N       Untimed warmup iterations per case. Default: 1
              --cases A,B       Comma-separated case subset.
              --csv-path PATH   Temp CSV path for csv_roundtrip.
            """)
            Foundation.exit(0)
        default:
            fputs("Unknown argument: \(arg)\n", stderr)
            Foundation.exit(2)
        }
        index += 1
    }
    return config
}

struct Dataset {
    let ids: [Int]
    let keys: [String]
    let v1: [Double]
    let v2: [Double]
    let v3: [Double]
    let v4: [Double]
    let flags: [Bool]
    let series1: Series<Double>
    let series2: Series<Double>
    let df: DataFrame
    let mergeLeft: DataFrame
    let mergeRight: DataFrame
}

func makeColumns(rows: Int, groups: Int) -> (ids: [Int], keys: [String], v1: [Double], v2: [Double], v3: [Double], v4: [Double], flags: [Bool]) {
    let ids = Array(0..<rows)
    var keys: [String] = []
    var v1: [Double] = []
    var v2: [Double] = []
    var v3: [Double] = []
    var v4: [Double] = []
    var flags: [Bool] = []
    keys.reserveCapacity(rows)
    v1.reserveCapacity(rows)
    v2.reserveCapacity(rows)
    v3.reserveCapacity(rows)
    v4.reserveCapacity(rows)
    flags.reserveCapacity(rows)

    for i in 0..<rows {
        keys.append("k\(i % groups)")
        let d1 = Double((i * 37) % 10_000) / 10.0
        let d2 = Double((i * 91) % 7_000) / 7.0
        let d3 = Double((i * 17 + 13) % 5_000) / 5.0
        let d4 = d1 * 0.35 + d2 * 0.15 + Double(i % 11)
        v1.append(d1)
        v2.append(d2)
        v3.append(d3)
        v4.append(d4)
        flags.append(i % 7 == 0)
    }
    return (ids, keys, v1, v2, v3, v4, flags)
}

func makeDataFrame(ids: [Int], keys: [String], v1: [Double], v2: [Double], v3: [Double], v4: [Double], flags: [Bool]) -> DataFrame {
    DataFrame(cols: [
        ("id", AnySeries(Series(ids, name: "id"))),
        ("key", AnySeries(Series(keys, name: "key"))),
        ("v1", AnySeries(Series(v1, name: "v1"))),
        ("v2", AnySeries(Series(v2, name: "v2"))),
        ("v3", AnySeries(Series(v3, name: "v3"))),
        ("v4", AnySeries(Series(v4, name: "v4"))),
        ("flag", AnySeries(Series(flags, name: "flag"))),
    ])
}

func makeDataset(config: Config) -> Dataset {
    let columns = makeColumns(rows: config.rows, groups: config.groups)
    let series1 = Series(columns.v1, name: "v1")
    let series2 = Series(columns.v2, name: "v2")
    let df = makeDataFrame(ids: columns.ids, keys: columns.keys, v1: columns.v1, v2: columns.v2, v3: columns.v3, v4: columns.v4, flags: columns.flags)

    let mergeRows = min(config.rows, 50_000)
    let leftIds = Array(0..<mergeRows)
    let rightIds = Array(stride(from: 0, to: mergeRows, by: 2))
    let mergeLeft = DataFrame(cols: [
        ("id", AnySeries(Series(leftIds, name: "id"))),
        ("left_value", AnySeries(Series(leftIds.map { Double(($0 * 29) % 10_000) }, name: "left_value"))),
    ])
    let mergeRight = DataFrame(cols: [
        ("id", AnySeries(Series(rightIds, name: "id"))),
        ("right_value", AnySeries(Series(rightIds.map { Double(($0 * 31) % 10_000) }, name: "right_value"))),
    ])

    return Dataset(
        ids: columns.ids,
        keys: columns.keys,
        v1: columns.v1,
        v2: columns.v2,
        v3: columns.v3,
        v4: columns.v4,
        flags: columns.flags,
        series1: series1,
        series2: series2,
        df: df,
        mergeLeft: mergeLeft,
        mergeRight: mergeRight
    )
}

func numericChecksum(_ df: DataFrame) -> Double {
    var total = Double(df.rowCount + df.colCount)
    for column in df.columnNames {
        guard let series = df[column] else { continue }
        for row in 0..<df.rowCount {
            if let value = series.scalar(at: row).doubleValue, value.isFinite {
                total += value
            }
        }
    }
    return total
}

func median(_ values: [Double]) -> Double {
    let sorted = values.sorted()
    let mid = sorted.count / 2
    if sorted.count % 2 == 0 {
        return (sorted[mid - 1] + sorted[mid]) / 2.0
    }
    return sorted[mid]
}

@discardableResult
func timeBlock(_ block: () throws -> Double) rethrows -> (seconds: Double, checksum: Double) {
    let start = DispatchTime.now().uptimeNanoseconds
    let checksum = try block()
    let end = DispatchTime.now().uptimeNanoseconds
    return (Double(end - start) / 1_000_000_000.0, checksum)
}

func runCase(name: String, config: Config, dataset: Dataset) throws -> BenchmarkResult {
    let operation: () throws -> Double
    switch name {
    case "dataframe_construct":
        operation = {
            let df = makeDataFrame(ids: dataset.ids, keys: dataset.keys, v1: dataset.v1, v2: dataset.v2, v3: dataset.v3, v4: dataset.v4, flags: dataset.flags)
            return Double(df.rowCount + df.colCount)
        }
    case "series_sum":
        operation = {
            dataset.series1.sum()
        }
    case "series_arithmetic":
        operation = {
            let result = dataset.series1 + dataset.series2
            return result.sum()
        }
    case "boolean_filter":
        operation = {
            let filtered = dataset.df[dataset.series1 > 500.0]
            return numericChecksum(filtered)
        }
    case "sort_values":
        operation = {
            let sorted = dataset.df.sortValues(by: "v1", ascending: false)
            let top: Series<Double> = sorted["v1"]!.cast()!
            return Double(sorted.rowCount) + (top.values.first ?? 0)
        }
    case "groupby_sum":
        operation = {
            let grouped = dataset.df.groupby("key").sum("v1")!
            return numericChecksum(grouped)
        }
    case "rolling_mean_64":
        operation = {
            let rolled = dataset.series1.rolling(window: 64).mean()
            return rolled.values.filter { $0.isFinite }.suffix(32).reduce(0, +)
        }
    case "merge_inner":
        operation = {
            let merged = dataset.mergeLeft.merge(dataset.mergeRight, on: "id", how: .inner)!
            return numericChecksum(merged)
        }
    case "corr_4cols":
        operation = {
            let corr = dataset.df[["v1", "v2", "v3", "v4"]].corr()!
            return numericChecksum(corr)
        }
    case "csv_roundtrip":
        operation = {
            try dataset.df.writeCSV(to: config.csvPath)
            let readBack = try DataFrame.readCSV(from: config.csvPath)
            return Double(readBack.rowCount + readBack.colCount)
        }
    default:
        fputs("Unknown benchmark case: \(name)\n", stderr)
        Foundation.exit(2)
    }

    for _ in 0..<config.warmups {
        _ = try operation()
    }

    var samples: [Double] = []
    var checksum = 0.0
    for _ in 0..<config.iterations {
        let timed = try timeBlock(operation)
        samples.append(timed.seconds)
        checksum = timed.checksum
    }

    return BenchmarkResult(
        library: "PandaSwift",
        caseName: name,
        rows: config.rows,
        groups: config.groups,
        iterations: config.iterations,
        medianSeconds: median(samples),
        bestSeconds: samples.min() ?? .nan,
        checksum: checksum
    )
}

let config = parseConfig()
let selectedCases = allCases.filter { config.cases?.contains($0) ?? true }
let dataset = makeDataset(config: config)
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys]

for caseName in selectedCases {
    let result = try runCase(name: caseName, config: config, dataset: dataset)
    let data = try encoder.encode(result)
    print(String(data: data, encoding: .utf8)!)
    fflush(stdout)
}
