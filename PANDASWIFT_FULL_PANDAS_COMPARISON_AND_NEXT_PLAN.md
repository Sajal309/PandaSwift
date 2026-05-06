# PandaSwift Full 8-Batch Review vs pandas

Date: 2026-05-06  
Compatibility target in repo: pandas 3.0.x  
Local verification: `swift test` passes with `206 tests, 0 failures`.

References used:

- pandas User Guide: https://pandas.pydata.org/docs/user_guide/index.html
- pandas DataFrame API: https://pandas.pydata.org/docs/reference/frame.html
- pandas Series API: https://pandas.pydata.org/docs/reference/series.html
- pandas I/O API: https://pandas.pydata.org/docs/reference/io.html

## Executive Verdict

All 8 planned batches are represented in the codebase. PandaSwift now has a credible prototype surface:

- Core `Series` / `DataFrame`
- Nullable scalar and column storage
- CSV / JSON
- GroupBy / merge / concat / pivot
- Missing-value handling
- Rolling / expanding / EWMA / resample
- String, categorical, cumulative, rank, encode utilities
- Accelerate and Metal scaffolding
- pandas-generated fixture tests for selected cases

But it is **not yet close to pandas feature parity**. It is best described as:

```text
Pandas-like core prototype with selected parity-tested behavior.
Not a pandas-equivalent library yet.
```

Approximate comparability:

- For simple DataFrame/Series construction, basic selection, CSV/JSON, nullable values, simple groupby/merge, and basic rolling: **moderately comparable for small examples**.
- For full pandas workflows involving `.loc/.iloc`, MultiIndex, complete groupby/apply/transform, broad I/O, time zones, advanced reshaping, full dtype behavior, and extension arrays: **not comparable yet**.
- Overall pandas API coverage by breadth: roughly **15-25%**, depending on whether you count only common user workflows or the full pandas public API.

## Test State

Observed:

```text
206 tests, 0 failures
```

Important: there are still Swift compiler warnings in tests:

- `StringOpsTests.swift`: unnecessary cast from `Series<Int64>` to `Series<Int64>`
- `ParityTests.swift`: always-succeeding optional cast
- `ParityTests.swift`: unused `data` values

These are not correctness failures, but they contradict a "0 warnings" quality bar and should be cleaned.

## What Is Implemented Well

### Core data structures

Implemented:

- `DType`
- `PandasScalar`
- `ColumnStorage`
- `ColumnProtocol`
- typed columns for numeric, bool, string, datetime, categorical
- `AnySeries`
- `Series<T>`
- `DataFrame`

This is a good architecture direction.

### Missing values

Implemented:

- `.missing`
- validity bitmaps
- `isna`
- `dropna`
- `fillna`
- nullable int/bool/string examples

This is a major improvement over the earlier prototype.

### I/O

Implemented:

- CSV reader/writer
- JSON reader/writer
- quoted CSV fields
- CSV missing cells
- JSON nulls and missing keys

This is enough for basic files, not enough for pandas I/O parity.

### GroupBy / merge / concat / pivot

Implemented:

- simple groupby reductions
- typed group/merge keys
- duplicate key merge tests
- row/column concat
- pivot table

This is useful, but still much smaller than pandas.

### Time series / windows

Implemented:

- `shift`
- `diff`
- `pctChange`
- rolling mean/sum/std/min/max
- expanding
- EWMA
- basic resample by frequency

Good prototype coverage, but not pandas-grade semantics yet.

### Utility features

Implemented:

- string methods: lower, upper, contains, replace, strip, starts/ends, len, regex match
- cumulative functions
- rank / nlargest / nsmallest
- categorical type and category operations
- one-hot and label encoding
- corr / cov

These are useful additions beyond the original 8-batch baseline.

## Critical Issues Remaining

### 1. `Series.values` still hides missing values

`Series<T>.values` converts missing values into fake valid values:

- missing `Double` -> `NaN`
- missing `Int` / `Int64` / `Int32` -> `0`
- missing `String` -> `""`
- missing `Bool` -> `false`

This undermines the nullable storage model. Many methods still call `series.values`, so this can silently reintroduce invalid pandas behavior.

Fix:

- Add `Series.scalars` or `Series.toScalars()`.
- Add `Series.optionalValues: [T?]`.
- Keep `values` only for non-nullable series or document that it is a lossy compatibility view.
- Refactor rolling, string, categorical, cumulative, and numeric methods to use storage/scalars instead of `values`.

### 2. `DataFrame.index` and `Series.index` still use old string `Index`

`AnyIndex`, `LabelIndex`, and `RangeIndex` exist, but the main objects still expose:

```swift
public var index: Index
```

This means true typed index parity is incomplete. pandas has a rich index system: `RangeIndex`, `Index`, `DatetimeIndex`, `TimedeltaIndex`, `PeriodIndex`, `CategoricalIndex`, `MultiIndex`, and more.

Fix:

- Make `AnyIndex` the canonical public row index.
- Add a column axis index too.
- Stop treating labels only as strings in main APIs.
- Add real `DatetimeIndex` under `Index/`, not only the lightweight `DateTimeIndex` inside resample.

### 3. No real `.loc`, `.iloc`, `.at`, `.iat`

pandas exposes label and integer-location selection as major APIs. PandaSwift currently uses Swift subscripts and helper methods, but does not have equivalent indexer objects.

Fix:

Implement:

```swift
df.loc[...]
df.iloc[...]
df.at[row, column]
df.iat[row, column]
series.loc[...]
series.iloc[...]
```

Swift syntax can differ, but behavior should match pandas.

### 4. Duplicate index semantics are not pandas-grade

Some duplicate-label support exists, but selection and alignment often use first position or de-duplicate labels with `Set`.

Examples:

- `Series.subscript(label:)` returns only the first match.
- `Series.align()` builds a seen set, losing duplicate labels.

pandas behavior with duplicate indexes is subtle and important.

Fix:

- Label selection must return multiple rows when labels are duplicated.
- Alignment must preserve duplicate-index semantics.
- Add pandas fixtures for duplicate-index arithmetic, reindex, loc selection, groupby, and join.

### 5. `concat` does not preserve pandas semantics

Current row concat discards original row indexes unless default index happens to be acceptable. `ignoreIndex` is accepted but not fully meaningful because source indexes are not preserved in normal concat output.

Column concat pads by row position rather than aligning by index labels.

Fix:

- `concat(axis: .rows, ignoreIndex: false)` should preserve original indexes.
- `concat(axis: .columns)` should align by row index.
- Add `join: inner/outer`, `keys`, `names`, and `verifyIntegrity`.

### 6. Sorting can be wrong for numeric data

`DataFrame.sortValues` compares `PandasScalar.description`, which can sort numbers lexicographically.

Example risk:

```text
10 < 2
```

as strings.

Fix:

- Use typed scalar comparison.
- Define missing placement (`na_position`) like pandas.
- Add fixtures for numeric sort, string sort, bool sort, missing values, descending order.

### 7. Rolling min/max are semantically wrong for early windows

`Rolling.min()` and `Rolling.max()` fill pre-window positions with the first series value. pandas would emit missing/NaN unless `min_periods` permits otherwise.

Fix:

- Return nullable output where early windows are missing.
- Add `minPeriods`.
- Ensure rolling ops skip or propagate missing according to pandas rules.

### 8. GroupBy is still limited

Current GroupBy supports basic reductions. pandas GroupBy supports a much larger surface.

Missing or partial:

- `.agg()` with multiple functions and per-column function maps
- `.transform()`
- `.apply()`
- `.filter()`
- `.first()`, `.last()`, `.nth()`
- `.median()`, `.var()`, `.sem()`, `.quantile()`
- `observed`, `group_keys`, `level`, external grouper/mapper
- categorical group behavior

Fix:

Build a real `GroupByPlan` representation and add fixture-based behavior incrementally.

### 9. Merge/join is partial

Current merge handles simple `on` keys and `how`. pandas supports far more:

- `left_on`, `right_on`
- `left_index`, `right_index`
- `indicator`
- `validate`
- suffix edge cases
- multi-key with dtype preservation
- `merge_asof`
- `merge_ordered`
- `DataFrame.join`

Fix:

Implement merge options and join APIs before adding more advanced analytics.

### 10. I/O is far from pandas

pandas I/O includes CSV, table, fixed-width, clipboard, Excel, JSON, HTML, XML, HDF5, Feather, Parquet, Iceberg, ORC, SQL, Stata, SAS, SPSS, pickle, and many writer forms.

PandaSwift currently has CSV and JSON only.

Fix priority:

1. Harden CSV options: separator, quotechar, escapechar, comment, skip rows, nrows, usecols, dtype, parse dates, chunksize.
2. Expand JSON orientations: records, split, columns, index, table, lines.
3. Add Parquet/Arrow/Feather next.
4. Consider Excel after Arrow formats.

### 11. Time series is prototype-level

pandas time series includes:

- real `DatetimeIndex`
- offsets and frequency aliases
- time zones
- `date_range`
- `to_datetime`
- `asfreq`
- `at_time`
- `between_time`
- `tz_localize`
- `tz_convert`
- resample labels/closed/origin/offset
- rolling by time windows
- period/timedelta indexes

PandaSwift has a useful beginning but not full behavior.

### 12. String, datetime, categorical accessors are tiny subsets

pandas `Series.str` exposes dozens of methods. PandaSwift has a handful.

pandas `Series.dt` exposes many date/time fields and transformations. PandaSwift has very little accessor-style datetime support.

pandas categorical supports category setting, ordering, comparison, sorting, category dtype behavior, and categorical indexes. PandaSwift has a basic categorical model.

### 13. DataFrame API coverage is still small

pandas DataFrame includes broad families:

- attributes: dtypes, axes, ndim, size, empty, memory usage
- indexing/iteration: at, iat, loc, iloc, items, iterrows, itertuples, xs, get, isin, where, mask, query
- binary ops: add/sub/mul/div/mod/pow and reverse versions
- reductions/statistics: all, any, count, quantile, mode, skew, kurt, sem, prod, var, idxmin, idxmax
- label manipulation: drop, rename, rename_axis, set_axis, reindex_like, sample, take, truncate
- missing handling: notna, ffill, bfill, interpolate, replace
- reshaping: pivot, pivot_table, stack, unstack, melt, explode, transpose
- combine/update/assign/compare/join
- plotting/style/export formats

PandaSwift implements a selected subset only.

## Comparison Matrix

| Area | PandaSwift status | pandas parity status |
|---|---:|---:|
| Series/DataFrame basics | Implemented | Partial |
| Nullable scalar/storage | Implemented | Partial |
| Index system | Basic/string-heavy | Low |
| `.loc/.iloc/.at/.iat` | Missing | Low |
| Arithmetic alignment | Series partial | Medium-low |
| DataFrame arithmetic | Limited | Low |
| Missing data | isna/dropna/fillna | Medium-low |
| CSV/JSON | Basic | Medium-low |
| Broader I/O | Missing | Very low |
| GroupBy | Basic reductions | Low |
| Merge/join | Basic merge | Low |
| Concat | Basic | Low |
| Pivot | Basic pivot table | Low |
| Rolling/expanding/EWM | Basic | Low-medium |
| Resample/time series | Basic | Low |
| String methods | Small subset | Low |
| Datetime accessors | Minimal | Very low |
| Categorical | Basic | Low |
| Correlation/covariance | Basic | Low-medium |
| Acceleration | Prototype | N/A for pandas parity |
| Test parity fixtures | 22 fixtures | Good start, too small |

## Recommended Build Plan

Do not keep adding random pandas methods yet. The next work should be organized around parity layers.

### Phase 1: Correctness Hardening

Goal: remove semantic traps in existing features.

Tasks:

- Remove test warnings.
- Replace `Series.values` internals with scalar/nullable-safe logic.
- Add `optionalValues` and `scalars`.
- Make `AnyIndex` canonical for `Series` and `DataFrame`.
- Add column axis object instead of only `_columnOrder`.
- Implement typed scalar comparison.
- Fix `sortValues`.
- Fix rolling early-window output.
- Fix concat index alignment.
- Expand duplicate-index parity tests.

Acceptance:

- No Swift warnings.
- Existing 206 tests pass.
- At least 50 pandas fixture tests focused on existing features.

### Phase 2: Indexing Parity

Goal: make selection behave like pandas.

Tasks:

- Implement `.loc`, `.iloc`, `.at`, `.iat`.
- Add row/column label slices.
- Add boolean masks with label alignment.
- Add `where`, `mask`, `isin`, `take`, `sample`.
- Add duplicate label behavior.
- Add `drop`, `rename`, `set_axis`, `reindex_like`.

Acceptance:

- pandas fixtures for scalar selection, slicing, duplicate labels, masks, missing labels, and column selection.

### Phase 3: DataFrame Arithmetic and Reductions

Goal: make numeric/statistical workflows comparable.

Tasks:

- DataFrame `+`, `-`, `*`, `/`, `add`, `sub`, `mul`, `div` with row/column alignment.
- `count`, `size`, `all`, `any`, `prod`, `var`, `sem`, `quantile`, `mode`, `skew`, `kurt`, `idxmin`, `idxmax`, `round`, `clip`.
- `numericOnly` and `skipna` parameters where relevant.

Acceptance:

- fixtures for mixed dtypes, nullable numbers, all-missing columns, axis=0/1 behavior.

### Phase 4: GroupBy/Merge/Reshape Completion

Goal: close the biggest business-data workflow gap.

Tasks:

- GroupBy `agg` with multiple functions and columns.
- GroupBy `transform`, `apply`, `filter`, `first`, `last`, `nth`, `median`, `var`, `quantile`.
- `merge(leftOn:rightOn:)`, `leftIndex`, `rightIndex`, `indicator`, `validate`.
- `join`, `merge_asof`, `merge_ordered`.
- `concat(join:, keys:, names:, verifyIntegrity:)`.
- `melt`, `stack`, `unstack`, `explode`, `crosstab`.

Acceptance:

- fixtures for duplicate keys, null keys, multi-key groups, categorical groups, asIndex/sort/dropna combinations.

### Phase 5: I/O Expansion

Goal: become useful beyond toy files.

Tasks:

- CSV option surface: delimiter/sep, header, names, indexCol, usecols, dtype, naValues, keepDefaultNA, parseDates, skipRows, nrows, chunksize, encoding, quotechar, escapechar, comment.
- JSON orientations and line-delimited JSON.
- Parquet and Feather through Arrow-compatible buffers.
- Excel read/write if project scope needs it.
- SQL optional integration.

Acceptance:

- roundtrip fixtures preserving values, dtypes, indexes, column order, and null masks.

### Phase 6: Time Series

Goal: make Batch 8 real.

Tasks:

- Real `DatetimeIndex`, `TimedeltaIndex`, `PeriodIndex`.
- `dateRange`, `toDatetime`, `asfreq`.
- `tzLocalize`, `tzConvert`.
- `atTime`, `betweenTime`.
- resample `closed`, `label`, `origin`, `offset`.
- rolling by time windows.
- Date/time accessors: year, month, day, weekday, quarter, floor, ceil, round, strftime.

Acceptance:

- pandas fixtures across daily/monthly/weekly/yearly, DST/timezone cases, missing datetimes.

### Phase 7: Accessor and dtype completeness

Goal: close common Series convenience APIs.

Tasks:

- Expand `str` methods: split, extract, findall, fullmatch, get, join, pad, repeat, slice, wrap, zfill, character class checks.
- Expand `dt` methods.
- Expand categorical methods: set/reorder/remove categories, ordered comparisons, categorical sort, categorical index.
- Add dtype inspection helpers and `select_dtypes`.

### Phase 8: Performance and Apple Hardware

Goal: accelerate stable semantics only.

Tasks:

- Benchmark current scalar/column paths.
- Add column-kernel interfaces for reductions, arithmetic, filtering, take/reorder.
- Use Accelerate for contiguous numeric kernels.
- Add concurrency for independent columns/group partitions.
- Use Metal only for large contiguous numeric workloads where transfer overhead is justified.
- Add performance tests with correctness cross-checks.

Acceptance:

- backend dispatch never changes output compared to scalar reference backend.
- benchmarks include data transfer and null-mask handling.

## Current Priority List

If doing only the next 10 tasks, do these:

1. Remove all Swift test warnings.
2. Stop using `Series.values` inside operations that must preserve missingness.
3. Make `AnyIndex` canonical in `Series` and `DataFrame`.
4. Implement `.loc` / `.iloc`.
5. Fix duplicate-index alignment.
6. Fix typed sorting.
7. Fix rolling min/max early missing values.
8. Fix concat index preservation/alignment.
9. Add 30 more pandas fixtures for current behavior.
10. Implement GroupBy multi-agg and transform.

## Bottom Line

PandaSwift has successfully completed the intended 8-batch prototype. The next phase should not be called "more batches"; it should be called **pandas parity hardening**.

The library is already useful as a Swift-native DataFrame experiment. It is not yet comparable to pandas as a production analytical library. To become comparable, prioritize index semantics, selection APIs, missing-value fidelity, DataFrame arithmetic/reductions, richer groupby/merge/reshape, and many more pandas fixture tests before investing further in Metal or broad marketing claims.
