# PandaSwift Pandas-Parity Implementation Contract

Date: 2026-05-05  
Goal: make PandaSwift comparable to real pandas in semantics, API behavior, data correctness, and extensibility.

Primary references:

- pandas API reference: https://pandas.pydata.org/docs/reference/index.html
- pandas user guide: https://pandas.pydata.org/docs/user_guide/index.html
- pandas indexing guide: https://pandas.pydata.org/pandas-docs/stable/user_guide/indexing.html
- pandas missing-data guide: https://pandas.pydata.org/pandas-docs/stable/user_guide/missing_data.html
- pandas merge/join/concat guide: https://pandas.pydata.org/pandas-docs/stable/user_guide/merging.html

## Non-Negotiable Direction

If the goal is "on par with pandas", PandaSwift must prioritize pandas semantics before hardware acceleration.

Do not optimize the current model further until these foundations exist:

1. Real missing-value model.
2. Typed, duplicate-preserving indexes.
3. Label alignment for Series/DataFrame operations.
4. Stable ordered column/index axes.
5. Column storage that can represent nullable values without coercion.
6. Robust CSV/JSON I/O preserving schema and nulls.
7. A pandas-behavior test harness comparing against Python pandas.

## Phase 0: Freeze Compatibility Target

Implement this first.

### 0.1 Pin pandas version

Create:

```text
docs/pandas-compatibility.md
```

Content:

```text
PandaSwift compatibility target: pandas 3.0.x
Compatibility mode: pandas-like, not Python-compatible syntax
Default behavior: match pandas unless explicitly documented
```

Why: pandas behavior changes. Without a pinned target, "parity" is undefined.

### 0.2 Add parity test runner

Create:

```text
Tests/PandaSwiftParityTests/
  pandas_cases/
    series_alignment.py
    missing_values.py
    indexing.py
    merge.py
    groupby.py
    io_csv.py
  expected/
```

Workflow:

1. Python script creates pandas outputs as JSON fixtures.
2. Swift test runs equivalent PandaSwift code.
3. Swift compares values, dtypes, index, columns, shape, null positions, and ordering.

Acceptance:

- No feature is considered done unless it passes parity fixtures.

## Phase 1: Replace the Data Model

Current issue: `String.isEmpty` as NA, `Double.nan` as universal filler, and `Any` row values will not scale.

### 1.1 Implement `PandasScalar`

Create:

```swift
public enum PandasScalar: Equatable, Hashable, CustomStringConvertible {
    case int64(Int64)
    case int32(Int32)
    case float64(Double)
    case float32(Float)
    case bool(Bool)
    case string(String)
    case datetime(Date)
    case categorical(code: Int, categories: [String], ordered: Bool)
    case missing
}
```

Rules:

- Empty string is not missing.
- Missing is represented as `.missing`.
- `NaN` in float columns is considered missing-compatible but not the only missing representation.
- JSON `null`, CSV blank nullable field, failed outer join cells, and reindex-created holes become `.missing`.

### 1.2 Implement nullable typed storage

Create:

```swift
public struct ColumnStorage<T> {
    public var values: [T]
    public var validity: [Bool]
}
```

Rules:

- `values.count == validity.count`.
- `validity[i] == false` means missing.
- Missing integer/bool/string values do not become `0`, `false`, or `""`.
- Numeric kernels must skip or propagate missing according to pandas rules.

### 1.3 Replace dtype enum

Implement:

```swift
public enum DType: Equatable, Hashable {
    case int64(nullable: Bool)
    case int32(nullable: Bool)
    case float64(nullable: Bool)
    case float32(nullable: Bool)
    case bool(nullable: Bool)
    case string(nullable: Bool)
    case categorical(ordered: Bool)
    case datetime(unit: DateTimeUnit, timezone: String?)
    case object
}
```

Acceptance:

- `Series([1, nil, 3])` can exist as nullable integer.
- `Series(["", nil])` distinguishes empty string from missing.
- `df.isna()` matches pandas null positions.

## Phase 2: Build Real Indexes

Current issue: every index label is stringified.

### 2.1 Implement typed index hierarchy

Create:

```swift
public protocol IndexProtocol {
    associatedtype Label: Hashable
    var name: String? { get }
    var labels: [Label] { get }
    var count: Int { get }
    func positions(for label: Label) -> [Int]
}

public struct Index<Label: Hashable>: IndexProtocol { ... }
public struct RangeIndex: IndexProtocol { ... }
public struct DatetimeIndex: IndexProtocol { ... }
public struct MultiIndex: IndexProtocol { ... }
```

Use type erasure:

```swift
public struct AnyIndex { ... }
```

Rules:

- Duplicate labels are legal.
- Lookup returns all matching positions.
- Index is immutable from public API.
- `RangeIndex` is default.
- `.loc` is label-based.
- `.iloc` is integer-position-based.

Acceptance:

- Index label `1` and string label `"1"` are different.
- Duplicate-label selection returns multiple rows.
- Filtering preserves index labels.
- `resetIndex()` and `setIndex()` work.

## Phase 3: Implement Axis and Alignment Semantics

Current issue: operations align by position.

### 3.1 Add axis model

DataFrame must have two axes:

```swift
public var index: AnyIndex      // rows
public var columns: AnyIndex    // columns
```

Column names are not just dictionary keys. They are the column axis.

### 3.2 Implement alignment

Required APIs:

```swift
Series.align(_ other: Series, join: JoinType = .outer) -> (Series, Series)
DataFrame.align(_ other: DataFrame, join: JoinType = .outer, axis: Axis? = nil) -> (DataFrame, DataFrame)
Series.reindex(_ index: AnyIndex) -> Series
DataFrame.reindex(index: AnyIndex? = nil, columns: AnyIndex? = nil) -> DataFrame
```

Rules:

- Series arithmetic aligns by index labels.
- DataFrame arithmetic aligns by row index and column labels.
- Missing labels introduce missing values.
- Positional operations must be explicit through `.iloc`.

Acceptance:

- `Series([1], index:["a"]) + Series([2], index:["b"])` returns labels `a,b` with missing values.
- Assigning a Series to a DataFrame column aligns by index.
- Boolean masks with matching labels align like pandas; positional mask behavior is separate and explicit.

## Phase 4: Replace DataFrame Storage with a Column Manager

Current issue: `[String: AnySeries]` plus `_columnOrder` works for demos but not pandas parity.

### 4.1 Implement `ColumnProtocol`

```swift
public protocol ColumnProtocol {
    var name: String? { get }
    var dtype: DType { get }
    var count: Int { get }
    func scalar(at position: Int) -> PandasScalar
    func isna() -> Series<Bool>
    func take(_ positions: [Int], allowFill: Bool) -> AnySeries
    func filter(_ mask: Series<Bool>) -> AnySeries
    func astype(_ dtype: DType) throws -> AnySeries
}
```

### 4.2 Implement `AnySeries` as a column wrapper, not just cast storage

Rules:

- All dtype-specific behavior lives under storage/column types.
- DataFrame code should not switch on dtype for every operation.
- `take`, `filter`, `isna`, `fillna`, `dropna`, `sort`, and `valueCounts` should be column methods.

Acceptance:

- Adding datetime/categorical does not require editing every DataFrame operation file.

## Phase 5: Implement Pandas-Grade Selection

### 5.1 Required indexers

Implement:

```swift
df.iloc[rows, columns]
df.loc[rowLabels, columnLabels]
s.iloc[positions]
s.loc[labels]
df.at[rowLabel, columnLabel]
df.iat[rowPosition, columnPosition]
```

Swift syntax can differ, but semantics must match.

### 5.2 Required selection inputs

Support:

- Single position
- Position ranges
- Position arrays
- Single label
- Label arrays
- Label slices
- Boolean masks
- Callable/predicate helpers where Swift-appropriate

Acceptance:

- `.loc` is inclusive for label slices.
- `.iloc` is exclusive for Swift ranges unless clearly documented, with pandas-parity helpers for inclusive label behavior.
- Missing labels throw pandas-like errors where pandas would error.

## Phase 6: Missing Data and Cleaning

Implement exactly:

```swift
isna / notna
fillna
dropna
replace
where / mask
interpolate
dropDuplicates
duplicated
unique
nunique
astype
convertDtypes
```

Rules:

- Missing behavior depends on dtype.
- Nullable ints/bools/strings remain nullable after operations.
- `skipna` exists for reductions.
- Empty string is never NA by default.

Acceptance:

- Parity tests cover float, nullable int, nullable bool, string, datetime, and categorical missing values.

## Phase 7: Arithmetic, Reductions, and Descriptive Stats

Implement:

```swift
sum, mean, median, min, max, std, var, count, size
quantile, describe, valueCounts
add, sub, mul, div, floordiv, mod, pow
abs, round, clip
rank, pctChange, diff, shift
```

Rules:

- Alignment first, compute second.
- `skipna` default matches pandas.
- `numericOnly` behavior must be explicit.
- Integer division and float promotion must match pandas target version.

Acceptance:

- Every reduction has tests for empty series, all-missing, mixed missing, nullable int, float NaN, and bool.

## Phase 8: GroupBy

Current groupby is a good demo but not pandas-grade.

Implement:

```swift
df.groupby(by, asIndex: Bool = true, sort: Bool = true, dropna: Bool = true)
agg
transform
filter
apply
size
count
sum / mean / min / max / std / var / median
first / last / nth
```

Rules:

- Group key ordering matches pandas.
- `asIndex` changes output shape.
- Missing keys follow `dropna`.
- Multiple group keys are supported.
- Multiple aggregations per column are supported.

Acceptance:

- Parity tests for single key, multiple keys, missing keys, categorical keys, `asIndex=false`, `sort=false`, and multi-aggregation.

## Phase 9: Merge, Join, Concat, Reshape

### 9.1 Merge/join

Implement:

```swift
merge(left, right, how, on, leftOn, rightOn, leftIndex, rightIndex, suffixes, indicator, validate)
DataFrame.join
mergeAsOf
mergeOrdered
```

Rules:

- Left/inner joins preserve left order where pandas does.
- Duplicate keys create cartesian matches.
- Null join behavior must match pandas target version.
- Dtypes survive unless pandas would promote.

### 9.2 Concat

Implement:

```swift
concat(objs, axis, join, ignoreIndex, keys, names, verifyIntegrity, sort)
```

### 9.3 Reshape

Implement:

```swift
pivot
pivotTable
melt
stack
unstack
crosstab
getDummies
```

Acceptance:

- Tests compare row order, column order, index, dtypes, nulls, suffixes, and duplicate keys against pandas.

## Phase 10: I/O Real Parity

Current Batch 5 must be upgraded.

### 10.1 CSV

Implement:

```swift
readCSV(
    pathOrBuffer,
    sep,
    delimiter,
    header,
    names,
    indexCol,
    usecols,
    dtype,
    parseDates,
    naValues,
    keepDefaultNA,
    skipRows,
    nrows,
    chunksize,
    encoding,
    quotechar,
    escapechar,
    comment
)
```

Required parser behavior:

- Quoted delimiters.
- Escaped quotes.
- Quoted newlines.
- Blank fields.
- Missing trailing fields.
- CRLF and LF.
- Schema inference without shrinking columns.
- Chunked reading.

### 10.2 JSON

Implement:

```swift
readJSON(orient, dtype, convertDates, lines, chunksize)
toJSON(orient, dateFormat, lines)
```

Rules:

- Union schema across all records.
- Preserve nulls.
- Preserve column order according to selected orientation.
- Support at least `records`, `split`, `columns`, and `index` orientations.

### 10.3 Next I/O targets

Implement in order:

1. CSV
2. JSON
3. Parquet via Arrow-compatible buffers
4. Feather/Arrow IPC

Acceptance:

- Roundtrip tests preserve shape, columns, index, dtypes where possible, and null masks.

## Phase 11: Time Series

Implement:

```swift
DatetimeIndex
TimedeltaIndex
PeriodIndex
toDatetime
dateRange
resample
rolling
expanding
ewm
shift
diff
pctChange
tzLocalize
tzConvert
```

Rules:

- Time zone handling must be explicit.
- Calendar frequency rules must be tested.
- Rolling window closed/label/minPeriods behavior must match pandas.

## Phase 12: String, Categorical, and Datetime Accessors

Implement accessors:

```swift
s.str.lower()
s.str.contains()
s.str.replace()
s.str.extract()
s.dt.year
s.dt.month
s.dt.floor()
s.cat.categories
s.cat.codes
s.cat.reorderCategories()
```

Acceptance:

- Missing values propagate like pandas.
- Categorical ordering affects sort/min/max as pandas does.

## Phase 13: Performance Architecture

Only after semantic parity foundations.

### 13.1 Column kernels

Implement kernels at column level:

```swift
NumericColumn.sum(skipna:)
NumericColumn.addAligned(...)
BooleanColumn.filter(...)
StringColumn.take(...)
```

### 13.2 Backends

Backend order:

1. Scalar Swift correctness backend.
2. Accelerate backend for contiguous numeric columns.
3. Parallel CPU backend for groupby/join/sort where useful.
4. Metal backend only for large contiguous numeric kernels.

Rules:

- Backend dispatch must never change semantics.
- Backend dispatch must be benchmarked.
- GPU transfer cost must be included.

## Required File/Module Layout

Refactor toward:

```text
Sources/PandaSwift/
  Core/
    DType.swift
    PandasScalar.swift
    PandaSwiftError.swift
    Axis.swift
  Index/
    IndexProtocol.swift
    Index.swift
    RangeIndex.swift
    DatetimeIndex.swift
    MultiIndex.swift
    AnyIndex.swift
  Storage/
    ColumnStorage.swift
    ColumnProtocol.swift
    NumericColumn.swift
    BooleanColumn.swift
    StringColumn.swift
    DatetimeColumn.swift
    CategoricalColumn.swift
    AnySeries.swift
  Series/
    Series.swift
    SeriesAlignment.swift
    SeriesIndexing.swift
    SeriesMissing.swift
    SeriesReductions.swift
  DataFrame/
    DataFrame.swift
    DataFrameIndexing.swift
    DataFrameAlignment.swift
    DataFrameMissing.swift
    DataFrameReductions.swift
  Reshape/
  GroupBy/
  Join/
  IO/
  Acceleration/
Tests/
  PandaSwiftTests/
  PandaSwiftParityTests/
```

## Exact Immediate Worklist

Do this next, in this order.

### Task 1: Add `PandasScalar` and `PandaSwiftError`

Acceptance:

- Scalars can represent typed values and missing.
- Public APIs can throw typed errors instead of crashing.

### Task 2: Add nullable `ColumnStorage<T>`

Acceptance:

- Nullable int, bool, string, float columns work.
- `isna`, `fillna`, `dropna`, and `take` preserve null masks.

### Task 3: Rebuild `AnySeries` around `ColumnProtocol`

Acceptance:

- `DataFrame` no longer needs dtype switches for `isna`, `filter`, `take`, `reorder`, or scalar access.

### Task 4: Replace `Index` with typed `AnyIndex`

Acceptance:

- `RangeIndex`, `Index<String>`, and duplicate labels work.
- Lookup returns multiple positions.
- Filtering and dropna preserve original labels.

### Task 5: Implement `align` and `reindex`

Acceptance:

- Series/DataFrame arithmetic aligns like pandas.
- Assignment aligns by index.
- Missing introduced by alignment is represented correctly.

### Task 6: Fix I/O on top of nullable storage

Acceptance:

- CSV does not shrink columns with blanks.
- JSON unions schema across all records.
- Nulls remain nulls.
- Empty strings remain empty strings.

### Task 7: Add pandas parity tests

Acceptance:

- At least 100 parity cases generated from Python pandas.
- Cases cover Series, DataFrame, index, missing data, arithmetic, selection, groupby, merge, concat, CSV, JSON.

## Definition of "Comparable to Pandas"

PandaSwift is comparable to pandas only when:

- Same operation returns same shape.
- Same row index and column index.
- Same values.
- Same missing-value mask.
- Same dtype or documented Swift-equivalent dtype.
- Same ordering.
- Same error behavior category.
- Same behavior under duplicate indexes.
- Same behavior under nulls.
- Same behavior under mixed dtypes.

Performance is secondary until these pass.

## Hard Truth

The current implementation is a good prototype through Batch 5. It is not a pandas-equivalent foundation yet. To become comparable to real pandas, the next work should not be Batch 6 features. It should be a foundation refactor around nullable typed storage, real indexes, alignment, and parity tests. Once those are correct, groupby, merge, I/O, and acceleration can be made serious instead of accumulating special cases.
