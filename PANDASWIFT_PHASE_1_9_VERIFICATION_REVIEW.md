# PandaSwift Phase 1-9 Verification Review

Date: 2026-05-07

Scope: verification of the claimed Phase 1-9 implementation after the latest blocking-fix pass. This is analysis-only; source code was not changed in this review, except this Markdown report.

## Executive Status

The previously blocking Phase 1 / Phase 9 issues are resolved in this checkout.

- `swift build`: passes, no Swift compiler warnings observed.
- `swift test --filter PandaSwiftParityTests`: passes, 36 tests, 0 failures.
- `swift test`: passes on rerun, 596 tests, 0 failures.
- `swift test list`: reports 596 test entries.
- Parity fixture count: 53 JSON expected fixture files under `Tests/PandaSwiftParityTests/expected`.

Important caveat: the full test command still prints Metal shader compilation errors after the test suite passes. These do not currently fail tests, but they mean the Metal backend is not operationally clean.

## Commands Run

```bash
swift build
swift test --filter PandaSwiftParityTests
swift test
swift test list
find Tests/PandaSwiftParityTests/expected -type f | wc -l
rg -n "PSWP|FEA1|_testParquet|_testFeather|public var index: Index|private var _index: Index|atomic_add_explicit" Sources Tests
```

## Verified Fixes

### ASCII chart crash

Resolved. The unsafe C `%s` formatting path is gone from `ASCIIChart.line`; x-axis labels are now built with Swift string padding. `Phase9VizExportTests/testASCIIChartLine` no longer crashes, and the full test suite completes.

### Parity suite failures

Resolved. `PandaSwiftParityTests` now passes:

- duplicate-label DataFrame lookup passes.
- rolling min/max fixtures pass.
- numeric DataFrame sort fixture passes.
- Series `sortValues(naPosition:)` behavior passes.

### Index propagation from Series into DataFrame

Improved. `AnySeries` now carries `index: Index?`, `Series.toAnySeries()` preserves the Series index, and `DataFrame` initializers infer the first column index when no explicit DataFrame index is passed.

This fixes the immediate duplicate-label failure, but it is still not the same as making `AnyIndex` the canonical DataFrame/Series index model.

### Missing-sensitive Series sort

Improved. `Series.sortValues(ascending:naPosition:)` now uses `scalars` and `PandasScalar.compare`, preserves sorted labels, and avoids the old lossy `.values` sort path.

### Broken `SeriesAt` setter

Resolved by removal. That is better than keeping a setter that silently did nothing.

### `DataFrame.drop(labels:)`

Improved. Unknown labels no longer cause an early return of the unchanged DataFrame.

## Remaining Work

### 1. `AnyIndex` is still not canonical

This remains the largest Phase 1 contract gap.

- `Series` still stores `_index: Index`.
- `Series.index` still returns `Index`.
- `DataFrame.index` is still `Index`.
- `Core/Index.swift` is still a string-label container.

`AnyIndex` exists, but the public and storage-facing model has not moved to it. The current fixes preserve string labels better; they do not provide typed integer/string/datetime index parity.

### 2. Lossy `.values` is still a public semantic trap

`Series.values` still maps missing values to fake concrete values for non-floating types:

- missing `Int` -> `0`
- missing `String` -> `""`
- missing `Bool` -> `false`

The most urgent sort path is fixed, but `.values` remains dangerous for any missing-sensitive operation that still uses it. Continue moving internals to `scalars` / nullable storage and treat `.optionalValues` as the safe user-facing nullable escape hatch.

### 3. Metal backend emits shader compile errors

`swift test` passes, but stderr includes repeated failures from `MetalBackend`:

```text
use of undeclared identifier 'atomic_add_explicit'
```

The source is `Sources/PandaSwift/Acceleration/MetalBackend.swift:50-51`, where the shared shader source includes `sumReduce` using `atomic_add_explicit`. Because the whole shader library is compiled from one source string, this can pollute otherwise unrelated Metal operations.

Recommended fix: remove or rewrite `sumReduce`, split kernels so unused broken code does not affect all pipelines, and add an assertion that Metal tests do not print shader compiler errors.

### 4. Parquet and Feather are still custom formats

Phase 5 is still not pandas-compatible for these formats:

- Parquet uses custom magic `PSWP`, not Apache Parquet.
- Feather uses custom magic `FEA1`, not Arrow Feather.
- Parquet/Feather tests are disabled by underscore-prefixed names.

This is acceptable only if explicitly documented as internal binary roundtrip, not pandas/Arrow I/O parity.

### 5. Index operations are still first-position based in several paths

The duplicate-label row lookup fixture now passes, but a lot of alignment logic still calls `position(for:)`, which returns the first matching label. This remains risky for:

- column-wise concat with duplicate row labels.
- reindex with duplicate labels.
- joins/merges involving index labels.
- `.loc` scalar and mixed row/column access.

The next parity expansion should include duplicate-label fixtures across concat, reindex, arithmetic alignment, join, and loc/iloc mixed selection.

### 6. `.at` / `.iat` behavior is Swift-friendly, not pandas-strict

Many accessors return `.missing` or `nil` for absent labels/out-of-range positions. Pandas usually raises. Decide whether PandaSwift wants a Swift-optional API contract or a pandas-strict throwing API, then encode that consistently.

### 7. Later phases are broad but still smoke-tested

Phases 2-9 have many APIs and tests, but much of the coverage is API-surface and happy-path. Remaining high-value parity areas:

- real typed indexes and possibly MultiIndex.
- boolean masks with nullable booleans.
- duplicate-key groupby/merge/null-key behavior.
- axis=0/1 reduction shape and dtype behavior.
- timezone/DST and real PeriodIndex semantics.
- categorical sort/ordered comparison parity.
- I/O roundtrips against pandas-generated files, not just PandaSwift self-roundtrip.

## Recommended Next Plan

1. Clean Metal stderr so `swift test` is operationally silent and deterministic.
2. Make a decision on `Index` vs `AnyIndex`: either migrate public storage to `AnyIndex`, or explicitly redefine Phase 1.3 as postponed.
3. Add a "no lossy values in internals" audit: sort, rolling, reductions, masks, where/mask, concat/reindex, groupby, merge.
4. Expand parity fixtures around duplicate labels beyond the now-fixed row lookup case.
5. Replace Parquet/Feather with real Arrow-compatible I/O, or rename/document current code as internal binary format.

## Bottom Line

The blocking correctness gate is now green: build passes, parity tests pass, and the full 596-test suite passes. The repo is ready for the next hardening pass, but not yet pandas-equivalent. The remaining work is less about adding more API names and more about making the foundation typed, nullable, duplicate-label-safe, and externally interoperable.
