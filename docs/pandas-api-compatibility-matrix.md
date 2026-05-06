# PandaSwift Pandas API Compatibility Matrix

| API Family | Component | Status | Notes |
|---|---|---|---|
| **Data Model** | | | |
| | `PandasScalar` | parity-tested | Enum with int64, int32, float64, float32, bool, string, datetime, categorical, missing |
| | `DType` | parity-tested | Nullable int/float/bool/string, categorical(ordered), datetime(unit, tz), object |
| | `ColumnStorage<T>` | parity-tested | Values + validity bitmap; null mask is non-negotiable |
| | `ColumnProtocol` | parity-tested | scalar, isna, take, filter, fillna, dropna, reorder, astype, toValues |
| | `NumericColumn<T>` | parity-tested | Typed numeric with validity |
| | `StringColumn` | parity-tested | String storage with nullable |
| | `BooleanColumn` | parity-tested | Bool storage with nullable |
| | `DatetimeColumn` | parity-tested | Date storage with validity |
| | `CategoricalColumn` | parity-tested | Codes + categories + ordered + validity |
| **Index Objects** | | | |
| | `AnyIndex` | parity-tested | Type-erased index; supports RangeIndex and LabelIndex |
| | `Index` | parity-tested | Typealias for `AnyIndex` |
| | `RangeIndex` | parity-tested | Default index; O(1) label generation |
| | `LabelIndex` | parity-tested | String-labeled index; duplicate labels supported |
| | `DatetimeIndex` | smoke-tested | Datetime labels; basic operations |
| | `TimedeltaIndex` | smoke-tested | Timedelta labels; basic operations |
| | `IndexProtocol` | parity-tested | Core protocol: label, positions, count, slice, reorder, appendLabel |
| | `MultiIndex` | missing | Not yet implemented |
| | `PeriodIndex` | missing | Not yet implemented |
| | `CategoricalIndex` | missing | Not yet implemented |
| | `IntervalIndex` | missing | Not yet implemented |
| | Duplicate labels | parity-tested | allPositions returns all matches; .loc select all rows |
| | Int vs String labels | parity-tested | `1` and `"1"` are distinct labels |
| | Label lookup | parity-tested | position(for:) returns first match; allPositions returns all |
| **Series** | | | |
| | `Series<T>` | parity-tested | Generic with PandasScalar-backed `AnySeries` storage |
| | Constructor from values | parity-tested | `Series([1, 2, 3])` |
| | Constructor with index | parity-tested | `Series([1, 2], index: ["a", "b"])` |
| | `values` | smoke-tested | Documented as lossy for nullable non-float types |
| | `scalars` | parity-tested | Full `[PandasScalar]` access without loss |
| | `optionalValues` | parity-tested | `[T?]` access preserving missing |
| | `count`, `name`, `dtype` | parity-tested | |
| | `index` | parity-tested | Returns `AnyIndex` |
| | Subscript by position | parity-tested | `series[0]` returns lossy T; uses sentinels for missing |
| | Subscript by range | parity-tested | `series[0..<5]` preserves index |
| | Subscript by label | parity-tested | `series["a"]` returns T? |
| | Subscript by labels | parity-tested | `series[["a", "b"]]` returns new Series |
| | `values(forLabel:)` | parity-tested | Returns all values for duplicate label |
| | `positions(forLabel:)` | parity-tested | Returns all positions for duplicate label |
| | `head`, `tail` | parity-tested | |
| **DataFrame** | | | |
| | Core struct | parity-tested | Column-major storage; `AnyIndex` rows |
| | Constructor from dict | parity-tested | `DataFrame(["a": seriesA, "b": seriesB])` |
| | Constructor from tuples | parity-tested | `DataFrame(cols: [("a", seriesA)])` |
| | `columnNames`, `colCount`, `rowCount`, `shape` | parity-tested | |
| | Subscript by column name | parity-tested | `df["col"]` returns AnySeries? |
| | Subscript by column names | parity-tested | `df[["a", "b"]]` returns DataFrame |
| | Subscript by boolean mask | parity-tested | `df[[true, false, true]]` |
| | `addColumn` | parity-tested | |
| | `index` | parity-tested | Returns `AnyIndex` |
| | `rows(forLabel:)` | parity-tested | Returns DataFrame with matching rows |
| | `head`, `tail`, `slice` | parity-tested | |
| **Indexing** | | | |
| | `.loc` | parity-tested | Label-based; duplicate-aware |
| | `.iloc` | parity-tested | Integer-position-based |
| | `.at` | smoke-tested | Scalar label accessor |
| | `.iat` | smoke-tested | Scalar position accessor |
| | Boolean mask on DataFrame | parity-tested | Column/row filtering preserves index |
| | `setIndex` | parity-tested | Throws `columnNotFound` |
| | `resetIndex` | parity-tested | drop: true/false; preserves column order |
| | `reindex` (Series) | parity-tested | First-match for duplicate labels |
| | `reindex` (DataFrame) | smoke-tested | Basic index/columns reindex; MultiIndex not supported |
| | `where` / `mask` | smoke-tested | Basic where/mask with value replacement |
| | `sample` | smoke-tested | Random row sampling |
| | `isIn` | smoke-tested | Membership testing |
| | `drop` / `rename` | smoke-tested | Column drop and rename |
| **Alignment** | | | |
| | `Series.align` | parity-tested | outer/inner/left/right join types |
| | `DataFrame.align` | parity-tested | Row and column alignment |
| | `Series+Series` arithmetic | parity-tested | Aligns by label; returns missing for unmatched |
| | `Series+scalar` arithmetic | parity-tested | Broadcast with missing propagation |
| | `DataFrame+DataFrame` arithmetic | smoke-tested | Basic alignment arithmetic |
| **Missing Data** | | | |
| | `isna` (Series) | parity-tested | Valid for all dtypes |
| | `notna` (Series) | smoke-tested | |
| | `fillna` (Series/DF) | parity-tested | |
| | `dropna` (Series/DF) | parity-tested | |
| | `replace` (DataFrame) | smoke-tested | Basic replacement |
| | `interpolate` | smoke-tested | Linear interpolation |
| | `ffill` / `bfill` | smoke-tested | Forward/backward fill |
| | Nullable int/bool/string | parity-tested | Missing ≠ 0/false/"" |
| | Empty string vs missing | parity-tested | `""` is valid, not NA |
| **Arithmetic & Comparison** | | | |
| | `+`, `-`, `*`, `/` (Series) | parity-tested | Aligned by label |
| | `<`, `<=`, `>`, `>=` (Series) | parity-tested | Element-wise comparison |
| | `==`, `!=` (Series) | parity-tested | |
| | `abs`, `round`, `clip` | smoke-tested | |
| | `sum`, `mean`, `median`, `std` | parity-tested | skipna support |
| | `min`, `max` | parity-tested | |
| | `quantile`, `describe` | smoke-tested | |
| | `sortValues` (Series) | parity-tested | Numeric, naPosition support |
| | `sortValues` (DataFrame) | parity-tested | By column, naPosition support |
| | `rank` | parity-tested | average, min, max, first, dense methods |
| | `nlargest`, `nsmallest` | parity-tested | |
| | `valueCounts` | smoke-tested | |
| | `diff`, `shift`, `pctChange` | smoke-tested | |
| | `cumsum`, `cummax`, `cummin` | smoke-tested | |
| **GroupBy** | | | |
| | Core GroupBy struct | parity-tested | sort, dropna, asIndex parameters |
| | `groups()` | parity-tested | Typed scalar keys (prefixed: I:, F:, S:, etc.) |
| | `count`, `size` | parity-tested | |
| | `sum`, `mean`, `min`, `max`, `std` | parity-tested | |
| | `agg` (single column) | smoke-tested | |
| | Multiple group keys | parity-tested | joined with `\0` separator |
| | `asIndex` behavior | parity-tested | True: keys as index; False: RangeIndex |
| | `dropna` behavior | parity-tested | Drops NA-keyed groups |
| | `transform` | smoke-tested | Basic transform |
| | `filter` | smoke-tested | Group-level predicate filtering |
| | Multi-aggregation | missing | Named aggregation not yet implemented |
| | `apply` | missing | Not yet implemented |
| | `get_group` | missing | Not yet implemented |
| **Merge / Join / Concat** | | | |
| | `merge` (inner/left/right/outer) | parity-tested | Basic merge; duplicate keys produce cartesian |
| | `join` (DataFrame) | smoke-tested | Basic index join |
| | `concat` (DataFrame, rows) | parity-tested | ignoreIndex, index preservation |
| | `concat` (DataFrame, columns) | parity-tested | Column dedup, label alignment |
| | `concat` (Series) | parity-tested | ignoreIndex, index preservation |
| | `concat` advanced (keys, verifyIntegrity) | smoke-tested | join="outer"/"inner" |
| | `merge_asof` | missing | Not yet implemented |
| | `merge_ordered` | missing | Not yet implemented |
| | Null key behavior | smoke-tested | Basic null handling |
| | Suffix rules | smoke-tested | Default `_x`/`_y` suffixes |
| **Reshape** | | | |
| | `pivot` | smoke-tested | Basic pivot |
| | `pivot_table` | smoke-tested | Basic aggregation |
| | `melt` | smoke-tested | Basic melt |
| | `stack` / `unstack` | missing | Not yet implemented |
| | `explode` | missing | Not yet implemented |
| | `get_dummies` | missing | Not yet implemented |
| | `crosstab` | smoke-tested | Basic cross-tabulation |
| | `cut` / `qcut` | missing | Not yet implemented |
| **Window / Rolling / Expanding / EWM** | | | |
| | `rolling` window | parity-tested | Pre-window NaN; min/max/mean/sum |
| | Time-based rolling | smoke-tested | Basic datetime window |
| | `expanding` | parity-tested | min/max/mean/sum |
| | `ewm` | smoke-tested | EWMA with alpha parameter |
| | Custom window types | missing | Not yet implemented |
| **I/O** | | | |
| | `readCSV` from file | parity-tested | Quoted fields, escaped quotes, delimiter |
| | `readCSVString` | parity-tested | Header inference, dtype forcing, naValues |
| | `writeCSV` | parity-tested | Header, index, quoting, encoding |
| | `toCSVString` | parity-tested | String output for testing |
| | `toJSON` | parity-tested | records/split/columns/index orientations |
| | `readJSON` (string) | parity-tested | Union schema, null preservation |
| | `readJSON` (data) | parity-tested | |
| | `toJSONData` | parity-tested | |
| | Parquet (`.pswp`) | intentional-deviation | Custom internal format; not Apache Parquet |
| | Feather (`.fea1`) | intentional-deviation | Custom internal format; not Apache Arrow Feather |
| | Excel | missing | Not yet implemented |
| | SQL | missing | Not yet implemented |
| | CSV quoted newlines | smoke-tested | Basic parsing; quoted newlines may break |
| | CSV whitespace preservation | smoke-tested | trimWhitespace option default true |
| | CSV chunked reading | missing | Not yet implemented |
| **Time Series** | | | |
| | `DatetimeIndex` | smoke-tested | Basic index with Date labels |
| | `TimedeltaIndex` | smoke-tested | Basic timedelta support |
| | `date_range` | smoke-tested | start/end/periods/freq |
| | `resample` | smoke-tested | Basic frequency resampling |
| | Frequency system | smoke-tested | Basic frequency strings |
| | Timezone handling | smoke-tested | Localization/conversion |
| | Date parsing (CSV) | parity-tested | ISO8601, common formats, dayFirst/yearFirst |
| | `asfreq` | missing | Not yet implemented |
| | Business calendars | missing | Not yet implemented |
| | `PeriodIndex` | missing | Not yet implemented |
| | DST edge cases | missing | Not yet tested |
| **Accessors** | | | |
| | `.str` accessor | smoke-tested | lower, upper, contains, replace, strip, split, len |
| | `.dt` accessor | smoke-tested | year, month, day, hour, minute, second, weekday |
| | `.cat` accessor | smoke-tested | categories, codes, ordered, reorder |
| | Regex support | smoke-tested | Basic `.str.contains` with regex |
| | Missing propagation | smoke-tested | Missing values handled in accessors |
| **Plotting / Styling** | | | |
| | `plot` accessor | smoke-tested | line, bar, scatter, hist, box |
| | ASCII charts | smoke-tested | Basic terminal visualization |
| | `style` accessor | smoke-tested | Basic CSS styling |
| | Backend abstraction | missing | Minimal native only |
| **Acceleration** | | | |
| | Accelerate (CPU) | smoke-tested | BLAS/LAPACK via Accelerate framework |
| | Metal (GPU) | smoke-tested | Float32 element-wise ops only; threshold: 1M+ elements |
| | Concurrent operations | smoke-tested | Basic parallelism |
| | Column kernels | smoke-tested | take, filter, sort at storage level |
| | Backend correctness | smoke-tested | Acceleration preserves semantics |
| **Query** | | | |
| | Query parser | smoke-tested | Basic expression parsing |
| | Query evaluator | smoke-tested | Column reference evaluation |
| **Utilities** | | | |
| | `corr`, `cov` | smoke-tested | Pearson correlation, covariance |
| | `dtypes` inspection | smoke-tested | DataFrame dtype summary |
| | `info` | smoke-tested | DataFrame summary info |
| | Pretty print | parity-tested | DataFrame/Series description |
| **Testing** | | | |
| | Parity test harness | parity-tested | JSON fixture-based; Bundle.module resource loading |
| | Python fixture generation | parity-tested | 7 Python scripts in pandas_cases/ |
| | Parity fixture count | 53 | JSON expected/ files |
| | Core test suite | 603 tests | 0 failures in PandaSwiftTests + ParityTests |

## Legend

| Status | Meaning |
|---|---|
| `parity-tested` | Fixture-backed; matches pandas output for dtype, index, missing, duplicates |
| `smoke-tested` | API exists; tests pass; not yet fixture-backed for edge cases |
| `stub` | API declared; minimal or placeholder implementation |
| `missing` | Not yet implemented |
| `intentional-deviation` | PandaSwift-specific design; not aiming for pandas parity |

## Compatibility Target

- pandas 3.0.x semantics
- pandas-like behavior, not Python-compatible syntax
- Default: match pandas unless explicitly documented
