# PandaSwift Compatibility Matrix

Target: pandas 3.0.x | Mode: pandas-like (not Python-syntax)

## Status Legend
| Mark | Meaning |
|---|---|
| `parity-tested` | Verified against pandas fixtures |
| `smoke-tested` | Basic functional tests pass |
| `prototype` | API exists but edge cases not verified |
| `PandaSwift-specific` | Deliberately different from pandas |
| `not-implemented` | Not yet available |

---

## Core Types

| API | Status | Notes |
|---|---|---|
| `Series<T>` | parity-tested | Typed generic Series |
| `DataFrame` | parity-tested | Columnar DataFrame |
| `AnySeries` | parity-tested | Type-erased column |
| `PandasScalar` | parity-tested | Sum type for all dtypes |

## Index Types

| API | Status | Notes |
|---|---|---|
| `AnyIndex` | parity-tested | Canonical index (wraps LabelIndex, RangeIndex) |
| `LabelIndex` | parity-tested | String label index |
| `RangeIndex` | parity-tested | Integer range index |
| `DatetimeIndex` | smoke-tested | Datetime type index |
| `TimedeltaIndex` | smoke-tested | Time delta index |
| `Index` (typealias) | parity-tested | Compatibility alias for `AnyIndex` |
| `MultiIndex` | not-implemented | Planned |
| `PeriodIndex` | not-implemented | Planned |

## Selection / Indexing

| API | Status | Notes |
|---|---|---|
| `df[column]` | parity-tested | Column accessor |
| `series[position]` | parity-tested | Positional subscript |
| `series[label]` | parity-tested | Label subscript (optional return) |
| `series[range]` | parity-tested | Range slice |
| `series[labels]` | parity-tested | Multi-label selection |
| `df[mask]` | parity-tested | Boolean mask filtering |
| `.loc` | prototype | Label-based selection |
| `.iloc` | prototype | Position-based selection |
| `.at` | prototype | Scalar label accessor |
| `.iat` | prototype | Scalar position accessor |
| `.isin` | prototype | Membership test |
| `reindex` | parity-tested | Index alignment |
| `drop` / `rename` | smoke-tested | Column/row removal |

## Missing Values

| API | Status | Notes |
|---|---|---|
| `.isna()` | parity-tested | Null detection |
| `.dropna()` | parity-tested | Drop missing |
| `.fillna()` | parity-tested | Fill missing |
| `.optionalValues` | parity-tested | Nullable accessor (recommended over `.values`) |
| `.scalars` | parity-tested | PandasScalar array |
| `.values` | prototype | **Lossy** for non-float nullable types (Int→0, String→"", Bool→false) |

## I/O

| API | Status | Notes |
|---|---|---|
| CSV read/write | parity-tested | With options, date parsing |
| JSON read/write | parity-tested | All orientations supported |
| NDJSON | parity-tested | Newline-delimited JSON |
| Parquet | PandaSwift-specific | Internal "PSWP" format — NOT Apache Parquet |
| Feather | PandaSwift-specific | Internal "FEA1" format — NOT Apache Arrow |
| Apache Parquet | not-implemented | Planned |
| Apache Arrow | not-implemented | Planned |

## Operations

| API | Status | Notes |
|---|---|---|
| Arithmetic (+, -, *, /) | parity-tested | Series/Series, Series/scalar |
| Comparisons (==, !=, <, >) | smoke-tested | Uses `.values` internally (lossy for missing) |
| Concat (rows) | parity-tested | With/without ignoreIndex |
| Concat (columns) | parity-tested | |
| Merge (inner, outer, left, right) | parity-tested | On key columns |
| Merge (on index) | prototype | Pending AnyIndex migration |
| GroupBy (sum, mean, min, max, std, count) | parity-tested | Basic aggregations |
| GroupBy (duplicate keys, null keys) | prototype | Edge cases not fully verified |
| GroupBy (transform) | smoke-tested | |
| Rolling (mean, sum, min, max, std) | parity-tested | |
| Rolling (time window) | smoke-tested | |
| Expanding | smoke-tested | |
| EWMA | smoke-tested | |
| Resample | smoke-tested | |
| Pivot / crosstab | smoke-tested | |
| Melt / stack / unstack | prototype | |
| Shift | smoke-tested | |
| Diff / pctChange | smoke-tested | |

## Reductions

| API | Status | Notes |
|---|---|---|
| sum, mean, min, max | parity-tested | skipna support |
| std, var | parity-tested | ddof support |
| median | smoke-tested | |
| count | parity-tested | |
| idxmin / idxmax | prototype | Index label edge cases |
| quantile | prototype | |
| skew / kurtosis | not-implemented | |

## Statistical

| API | Status | Notes |
|---|---|---|
| correlation (pearson) | parity-tested | Accelerate-backed |
| covariance | smoke-tested | |
| describe | smoke-tested | |

## Time Series

| API | Status | Notes |
|---|---|---|
| date_range | smoke-tested | Monthly, weekly, daily |
| bdate_range | smoke-tested | Business days |
| to_datetime | smoke-tested | ISO, custom format, unix |
| DatetimeAccessor (.dt) | smoke-tested | year, month, day, weekday, etc. |
| Timezone (localize/convert) | smoke-tested | DST not fully covered |

## Categorical

| API | Status | Notes |
|---|---|---|
| Categorical creation | smoke-tested | |
| CatAccessor (.cat) | smoke-tested | categories, ordered, value_counts |
| Ordered comparison | prototype | |

## String Accessor

| API | Status | Notes |
|---|---|---|
| .str accessor | smoke-tested | Common string operations |
| Regex (extract, match, findall) | smoke-tested | |

## Display / Export

| API | Status | Notes |
|---|---|---|
| Pretty print | parity-tested | |
| Markdown | parity-tested | |
| HTML | parity-tested | |
| LaTeX | parity-tested | |
| to_dict / to_records | parity-tested | All orientations |
| to_clipboard | smoke-tested | macOS only |
| ASCII charts | smoke-tested | |
| Styling (.style) | smoke-tested | Background gradient, highlights |

## Acceleration

| API | Status | Notes |
|---|---|---|
| Accelerate (Apple) | parity-tested | SIMD-accelerated ops |
| Metal GPU | parity-tested | Float ops only, threshold 1M+ elements |
| Concurrent dispatch | parity-tested | Parallel map/groupBy/sort |

---

*Last updated: 2026-05-07*
*Parity fixture count: 58*
