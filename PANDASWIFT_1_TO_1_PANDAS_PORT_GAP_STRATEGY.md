# PandaSwift 1:1 Pandas Port Gap Strategy

Date: 2026-05-07

Goal: identify what remains before PandaSwift can become a serious 1:1 Swift port of Python pandas.

Sources used:

- Official pandas dev API reference: https://pandas.pydata.org/pandas-docs/dev/reference/index.html
- Official pandas DataFrame API reference: https://pandas.pydata.org/pandas-docs/dev/reference/frame.html
- Official pandas GroupBy API reference: https://pandas.pydata.org/docs/reference/groupby.html
- Official pandas Index API reference: https://pandas.pydata.org/docs/reference/indexing.html
- Current PandaSwift repo verification baseline: `swift test` passes 596 tests, `PandaSwiftParityTests` passes 36 tests.

## Short Answer

PandaSwift is not yet comparable to pandas as a 1:1 library.

It is comparable only as an early pandas-like core:

- basic `Series` / `DataFrame`,
- selected indexing,
- selected missing-value handling,
- selected groupby/merge/reshape,
- selected CSV/JSON,
- some plotting/styling/export,
- some acceleration experiments.

Pandas is much larger. Its public API spans Series, DataFrame, typed Index objects, extension arrays, nullable dtypes, GroupBy, rolling/window/resample, plotting, styling, sparse data, Arrow interchange, many I/O formats, options, errors, testing helpers, and extension interfaces.

The path to a 1:1 port is possible, but only if PandaSwift becomes a compatibility project first and a performance project second.

## Current Comparability Estimate

| Area | PandaSwift Current State | Pandas Gap |
|---|---|---|
| Core `Series` / `DataFrame` | usable prototype | missing full constructor/data-model parity |
| Indexing | broad surface exists | not pandas-strict; no canonical typed index |
| Missing values | improved nullable storage | lossy `.values` still exists; nullable dtype parity incomplete |
| Arithmetic/alignment | partial | duplicate-label and axis/level/fill semantics incomplete |
| Reductions/stats | many methods exist | shape/dtype/axis semantics incomplete |
| GroupBy | useful subset | far from full `GroupBy` API and edge behavior |
| Merge/join/concat | useful subset | MultiIndex, null keys, validation, duplicate semantics incomplete |
| Reshape | useful subset | MultiIndex-heavy operations incomplete |
| I/O | CSV/JSON good start | Parquet/Feather are custom; Excel/HDF/SQL/ORC/Pickle/Stata missing |
| Time series | broad smoke surface | offsets, PeriodIndex, DST/timezone edge parity incomplete |
| Accessors | `.str`, `.dt`, `.cat` partial/broad | many methods/options and dtype semantics missing |
| Plot/style | minimal | far from pandas/matplotlib/styler breadth |
| Extension APIs | mostly absent | pandas extension ecosystem missing |
| Performance | some Accelerate/Metal | not yet semantic-safe enough to matter |

Practical estimate: PandaSwift is maybe 10-20% of pandas capability by API breadth, and less by edge-case parity. It is further along than a toy, but far from a direct port.

## Biggest Missing Pandas Families

### 1. Data Model And Dtypes

This is the foundation. Without it, everything else keeps leaking.

Missing or incomplete:

- canonical typed index model,
- nullable integer, boolean, string, float, datetime, categorical as first-class dtypes,
- pandas-like `NA` semantics,
- dtype inference and casting rules,
- object dtype behavior,
- extension arrays,
- Arrow-backed arrays,
- sparse arrays,
- interval arrays,
- period arrays,
- timezone-aware datetime arrays,
- copy/view semantics,
- metadata/attrs/flags.

Implement next:

1. `AnyIndex` as real public/storage index.
2. `AnyColumn` / `ColumnStorage` contract with null mask as non-negotiable.
3. `DType` parity matrix against pandas dtypes.
4. Internal ban on lossy `.values` for semantic code.

### 2. Index Objects

Pandas has an index system, not just row labels.

Need:

- `Index`,
- `RangeIndex`,
- typed integer/string/object index,
- `DatetimeIndex`,
- `TimedeltaIndex`,
- `PeriodIndex`,
- `CategoricalIndex`,
- `IntervalIndex`,
- `MultiIndex`,
- index names,
- levels/codes for MultiIndex,
- monotonicity, uniqueness, duplicates,
- set operations,
- sorting/searching,
- join/reindex engines,
- partial datetime slicing.

This is probably the most important missing block for 1:1 behavior.

### 3. Constructors And Input Coercion

Pandas accepts many input shapes. PandaSwift needs a coherent Swift equivalent.

Need:

- DataFrame from dictionary, records, rows, columns, scalar, optional values,
- Series from sequences, dictionary, scalar, optional values,
- dtype forcing,
- column order rules,
- index/columns validation,
- duplicate column behavior,
- copy behavior,
- type inference matching pandas expectations where possible.

### 4. Indexing And Assignment

Current `.loc/.iloc/.at/.iat` is a start, not the destination.

Need:

- strict missing-label behavior,
- slice inclusivity rules,
- boolean nullable masks,
- callable indexers,
- scalar assignment,
- row/column block assignment,
- chained assignment policy,
- duplicate-label behavior,
- MultiIndex selection,
- `xs`,
- `take`,
- `filter`,
- `truncate`,
- `set_index`,
- `reset_index`,
- `rename_axis`.

### 5. Alignment Semantics

Pandas is alignment-first. SwiftPanda must be too.

Need:

- row and column alignment by typed labels,
- duplicate-label alignment,
- MultiIndex level alignment,
- arithmetic `fill_value`,
- flexible binary methods: `add`, `sub`, `mul`, `div`, `floordiv`, `mod`, `pow`, reverse ops,
- comparison methods: `eq`, `ne`, `lt`, `le`, `gt`, `ge`,
- `combine`,
- `combine_first`,
- `update`.

### 6. Missing Data

Need:

- `isna`, `notna`,
- `dropna` full parameters,
- `fillna` full parameters,
- `replace`,
- `interpolate`,
- `ffill`, `bfill`,
- nullable booleans,
- pandas `NA` three-valued logic,
- missing-aware sort/reduce/group/merge behavior.

The dangerous area is treating missing integers as `0`, missing strings as `""`, or missing bools as `false`.

### 7. GroupBy

Pandas GroupBy is a large subsystem.

Need:

- `groups`, `indices`, `get_group`,
- grouping by columns, arrays, functions, index levels, `Grouper`,
- `as_index`, `sort`, `observed`, `dropna`, `group_keys`,
- `agg`, named aggregation, multi-aggregation,
- `apply`, `transform`, `filter`, `pipe`,
- reductions: count, size, sum, mean, median, min, max, std, var, sem, prod, first, last, nth, quantile,
- cumulative group ops,
- rolling/resample per group,
- categorical and nullable group keys,
- duplicate/null key parity.

### 8. Merge, Join, Concat

Need:

- `merge` full pandas semantics,
- `join` full semantics,
- `concat` full semantics,
- `merge_asof`,
- `merge_ordered`,
- cross joins,
- MultiIndex joins,
- suffix rules,
- indicator,
- validate,
- null-key behavior,
- duplicate-key cartesian behavior,
- sort/copy behavior,
- `keys`, `levels`, `names`, `verify_integrity`.

### 9. Reshape

Need:

- `pivot`,
- `pivot_table`,
- `melt`,
- `wide_to_long`,
- `stack`,
- `unstack`,
- `explode`,
- `get_dummies`,
- `cut`,
- `qcut`,
- `crosstab`,
- MultiIndex-aware shape changes.

### 10. Window, Rolling, Expanding, EWM

Need:

- `rolling` with `window`, `min_periods`, `center`, `win_type`, `on`, `axis`, `closed`, `step`,
- time-based rolling windows,
- custom indexers,
- weighted windows,
- expanding windows,
- exponentially weighted windows,
- groupby rolling,
- correct edge behavior and missing behavior.

### 11. Time Series

Need:

- real frequency system,
- date offsets,
- business/custom business calendars,
- `date_range`, `bdate_range`, `period_range`, `timedelta_range`,
- `to_datetime`, `to_timedelta`,
- timezone localization/conversion,
- DST rules,
- resample full semantics,
- `asfreq`, `shift`, `tshift`-like behavior where relevant,
- `at_time`, `between_time`,
- PeriodIndex and TimedeltaIndex parity.

### 12. String / Datetime / Categorical Accessors

Need broad `.str`, `.dt`, `.cat` parity with options and null behavior.

Current broad method names are not enough. Every accessor method needs fixtures for:

- missing values,
- dtype preservation,
- regex behavior,
- locale/timezone edge cases,
- categorical ordered/unordered behavior.

### 13. I/O

Pandas has a huge I/O layer.

Need:

- CSV full option coverage,
- JSON full orient coverage,
- Excel read/write,
- Parquet real Arrow-compatible,
- Feather real Arrow-compatible,
- ORC,
- HDF5,
- SQL,
- Pickle-equivalent decision for Swift,
- Stata/SAS/SPSS if strict 1:1 is desired,
- HTML tables,
- clipboard,
- compression,
- URLs/filesystems,
- chunked readers,
- dtype/schema preservation.

Current custom `PSWP`/`FEA1` formats are not pandas-compatible Parquet/Feather.

### 14. Plotting And Styling

Pandas delegates heavily to plotting/style ecosystems. A Swift port needs a design decision:

- minimal native plotting only,
- Swift Charts backend,
- Vega/Altair-like JSON output,
- or true broad pandas plotting compatibility.

Need:

- more plot kinds,
- backend abstraction,
- Styler table CSS parity,
- formatting, highlighting, gradients, captions, tooltips,
- export to HTML/LaTeX/Excel styling.

### 15. Extension And Utility APIs

Need if 1:1 means ecosystem compatibility:

- `pandas.api.types`,
- `pandas.api.extensions`,
- extension arrays/dtypes,
- testing helpers,
- options/settings,
- error/warning types,
- dataframe interchange protocol,
- hashing utilities.

## What To Build First

Do not chase every pandas method one by one yet. The next 6 months should be foundation-first.

### Stage 1: Compatibility Kernel

Build these before adding more surface:

1. canonical typed `AnyIndex`,
2. nullable column engine,
3. pandas scalar/NA semantics,
4. alignment engine,
5. duplicate-label engine,
6. fixture harness that generates expected results from real pandas.

Acceptance:

- pandas-generated fixtures are the source of truth.
- every operation can preserve typed labels and missing masks.
- no operation is allowed to silently fall back to string labels or lossy values.

### Stage 2: Core API Parity

Implement the heavily used 20%:

1. constructors,
2. indexing,
3. arithmetic/comparison,
4. missing-data ops,
5. sort/rank/nlargest/nsmallest,
6. reductions,
7. groupby basics,
8. merge/join/concat basics,
9. reshape basics,
10. CSV/JSON/Parquet.

Acceptance:

- at least 300 pandas parity fixtures.
- duplicate labels and missing values covered in every family.

### Stage 3: Business Workflow Parity

Implement:

1. advanced groupby,
2. advanced merge,
3. pivot/pivot_table/crosstab,
4. time-series/resample,
5. real Arrow I/O,
6. Excel/SQL.

Acceptance:

- common analytics notebooks can be translated to Swift with mostly mechanical changes.

### Stage 4: Long Tail

Implement:

1. full accessors,
2. full plotting/styling,
3. sparse/interval/period/categorical edge cases,
4. extension APIs,
5. options/testing utilities.

## How To Achieve 1:1 Without Drowning

Use pandas itself as the spec.

Recommended workflow:

1. Scrape the official pandas API reference into a machine-readable checklist.
2. Build a `pandas_compat.yaml` registry:
   - API name,
   - status,
   - source file,
   - pandas fixture file,
   - edge cases covered,
   - known deviations.
3. For each API, generate expected outputs with Python pandas.
4. Run Swift output against those fixtures.
5. Only mark an API `parity-tested` when dtype, index, missing, duplicate-label, and shape semantics match.

Statuses:

- `missing`
- `stub`
- `smoke-tested`
- `partial`
- `parity-tested`
- `intentional-deviation`

## Honest Product Position Today

Today PandaSwift is:

- a promising pandas-inspired Swift dataframe library,
- with a green test suite,
- with many API names already present,
- but not yet close to pandas by semantic breadth.

To become a 1:1 pandas port, the project must become spec-driven. The next big win is not adding 100 more method names. The next big win is making index/dtype/missing/alignment behavior correct enough that every future API can be built on top without being rewritten.

## Immediate Next File To Build

Create:

```text
docs/pandas-api-compatibility-matrix.md
```

It should list every pandas family and mark PandaSwift status. That matrix should become the project map for the full port.

