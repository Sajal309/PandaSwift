import Foundation
import PandaSwift

func fmt(_ value: Double, digits: Int = 1) -> String {
    if value.isNaN { return "nan" }
    return String(format: "%.\(digits)f", value)
}

func scalarDouble(_ row: [String: PandasScalar], _ key: String) -> Double {
    row[key]?.doubleValue ?? .nan
}

func scalarString(_ row: [String: PandasScalar], _ key: String) -> String {
    row[key]?.stringValue ?? ""
}

func scoreBand(_ score: Double) -> String {
    switch score {
    case 950...:
        return "S"
    case 860..<950:
        return "A"
    case 760..<860:
        return "B"
    default:
        return "C"
    }
}

func heatBand(_ heat: Double) -> String {
    switch heat {
    case ..<55:
        return "cool"
    case 55..<72:
        return "warm"
    default:
        return "redline"
    }
}

func bar(_ value: Double, maxValue: Double, width: Int = 28) -> String {
    guard maxValue > 0, value.isFinite else { return "" }
    let filled = max(0, min(width, Int((value / maxValue * Double(width)).rounded())))
    return String(repeating: "#", count: filled) + String(repeating: ".", count: width - filled)
}

let pilots = Series([
    "Mira", "Byte", "Nova", "Axel", "Mira", "Byte", "Nova", "Axel",
    "Mira", "Byte", "Nova", "Axel", "Mira", "Byte", "Nova", "Axel",
], name: "pilot")
let guilds = Series([
    "Orbit", "BitForge", "Orbit", "Neon", "Orbit", "BitForge", "Orbit", "Neon",
    "Orbit", "BitForge", "Orbit", "Neon", "Orbit", "BitForge", "Orbit", "Neon",
], name: "guild")
let ships = Series([
    "Comet", "Pixel", "Comet", "Vortex", "Comet", "Pixel", "Comet", "Vortex",
    "Comet", "Pixel", "Comet", "Vortex", "Comet", "Pixel", "Comet", "Vortex",
], name: "ship")
let tracks = Series([
    "Moon Mall", "Moon Mall", "Moon Mall", "Moon Mall",
    "Solar Sewers", "Solar Sewers", "Solar Sewers", "Solar Sewers",
    "Asteroid Alley", "Asteroid Alley", "Asteroid Alley", "Asteroid Alley",
    "Cloud Castle", "Cloud Castle", "Cloud Castle", "Cloud Castle",
], name: "track")
let lap = Series([1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4], name: "lap")
let distance = Series([710.0, 685.0, 735.0, 690.0, 760.0, 742.0, 775.0, 720.0, 835.0, 805.0, 818.0, 790.0, 880.0, 848.0, 901.0, 812.0], name: "distance")
let coins = Series([18, 15, 12, 22, 24, 17, 20, 18, 21, 26, 19, 23, 27, 22, 25, 20], name: "coins")
let boost = Series([3, 4, 5, 2, 5, 3, 4, 4, 4, 6, 5, 3, 6, 5, 6, 4], name: "boost")
let heat = Series([44.0, 61.0, 58.0, 72.0, 63.0, 69.0, 54.0, 82.0, 71.0, 76.0, 67.0, 79.0, 68.0, 73.0, 65.0, 88.0], name: "heat")
let crashed = Series([false, false, false, true, false, false, false, true, false, false, false, false, false, false, false, true], name: "crashed")

let scoreValues = zip(zip(zip(distance.values, coins.values), boost.values), zip(heat.values, crashed.values)).map { left, right in
    let ((meters, coinCount), boosts) = left
    let (heatValue, didCrash) = right
    return meters + Double(coinCount * 12) + Double(boosts * 40) - heatValue * 1.5 - (didCrash ? 160.0 : 0.0)
}
let score = Series(scoreValues, name: "score")
let scoreBands = Series(scoreValues.map(scoreBand), name: "score_band")
let heatBands = Series(heat.values.map(heatBand), name: "heat_band")

var telemetry = DataFrame(cols: [
    ("pilot", AnySeries(pilots)),
    ("guild", AnySeries(guilds)),
    ("ship", AnySeries(ships)),
    ("track", AnySeries(tracks)),
    ("lap", AnySeries(lap)),
    ("distance", AnySeries(distance)),
    ("coins", AnySeries(coins)),
    ("boost", AnySeries(boost)),
    ("heat", AnySeries(heat)),
    ("crashed", AnySeries(crashed)),
    ("score", AnySeries(score)),
    ("score_band", AnySeries(scoreBands)),
    ("heat_band", AnySeries(heatBands)),
])

print("PandaSwift Arcade Telemetry")
print("===========================")
print("Rows x columns:", telemetry.shape)
print()

print("Raw race telemetry")
print(telemetry)
print()

print("Score describe()")
if let summary = telemetry[["score", "distance", "coins", "boost", "heat"]].describe() {
    print(summary)
}
print()

print("Podium: groupby(pilot).sum(score).sortValues(desc)")
let leaderboard = telemetry.groupby("pilot").sum("score")!.sortValues(by: "score", ascending: false)
print(leaderboard)
let champion = scalarString(leaderboard[row: 0], "pilot")
let championScore = scalarDouble(leaderboard[row: 0], "score")
print("Champion:", champion, "with", fmt(championScore), "points")
print()

print("Guild power bars: groupby(guild).mean(score)")
let guildScores = telemetry.groupby("guild").mean("score")!.sortValues(by: "score", ascending: false)
let guildNames: Series<String> = guildScores["guild"]!.cast()!
let guildMeans: Series<Double> = guildScores["score"]!.cast()!
let maxGuildMean = guildMeans.values.max() ?? 1
for (name, value) in zip(guildNames.values, guildMeans.values) {
    print(String(format: "%-8@ %@ %@", name as NSString, bar(value, maxValue: maxGuildMean), fmt(value)))
}
print()

print("Hot-but-clean runs: boolean masks with score > 900, heat < 75, crashed == false")
let eliteMask = zip(zip(score.values, heat.values), crashed.values).map { left, didCrash in
    let (scoreValue, heatValue) = left
    return scoreValue > 900 && heatValue < 75 && !didCrash
}
print(telemetry[Series(eliteMask, name: "elite_mask")].sortValues(by: "score", ascending: false))
print()

print("Pilot x track heatmap: pivotTable(mean score)")
if let pivot = telemetry.pivotTable(values: "score", index: "pilot", columns: "track", aggFunc: .mean) {
    print(pivot)
}
print()

print("Ship categories and one-hot features")
let (_, shipCategory) = ships.categorize()
print("Categories:", shipCategory.categories)
print("Codes:", shipCategory.codes)
print("Value counts:", shipCategory.valueCounts())
if let encoded = telemetry[["ship", "score", "heat"]].oneHotEncode("ship", prefix: "ship") {
    print(encoded.head(6))
}
print()

print("Champion momentum: rolling(3).mean(score)")
let championRuns = telemetry[pilots == champion]
let championScores: Series<Double> = championRuns["score"]!.cast()!
let rolling = championScores.rolling(window: 3).mean()
print("Scores:", championScores.values.map { fmt($0) })
print("Rolling:", rolling.values.map { fmt($0) })
print("Diffs:", championScores.diff().values.map { fmt($0) })
print()

print("Merge with garage metadata")
let garage = DataFrame(cols: [
    ("pilot", AnySeries(Series(["Mira", "Byte", "Nova", "Axel"]))),
    ("home_base", AnySeries(Series(["Luna Pier", "Kernel Bay", "Star Orchard", "Neon Depot"]))),
    ("rival", AnySeries(Series(["Nova", "Axel", "Mira", "Byte"]))),
])
if let enriched = leaderboard.merge(garage, on: "pilot", how: .left) {
    print(enriched)
}
print()

print("Correlation matrix for arcade tuning knobs")
if let corr = telemetry[["distance", "coins", "boost", "heat", "score"]].corr() {
    print(corr)
}
print()

let csvPath = "/tmp/pandaswift_arcade_telemetry.csv"
let jsonPath = "/tmp/pandaswift_arcade_telemetry.json"
try telemetry.writeCSV(to: csvPath)
try telemetry.writeJSON(to: jsonPath, pretty: true)
let csvRoundTrip = try DataFrame.readCSV(from: csvPath)
let jsonRoundTrip = try DataFrame.readJSON(from: jsonPath)
print("Round trips")
print("CSV:", csvRoundTrip.shape, csvPath)
print("JSON:", jsonRoundTrip.shape, jsonPath)
