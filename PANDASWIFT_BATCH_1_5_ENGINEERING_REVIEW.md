# PandaSwift Batch 1-5 Engineering Review

Date: 2026-05-05  
Reviewer stance: senior engineering review for pandas semantics, Swift API shape, and long-term hardware acceleration readiness.

## Executive Summary

The implementation is a solid prototype and the test suite currently passes:

```text
swift test
135 tests, 0 failures
```

The main risk is not compile correctness. The main risk is that several foundational choices will make pandas parity, missing values, indexing, joins, I/O correctness, and future GPU/Accelerate work harder if they are not corrected before Batch 6+ and before more public API is built.

The project is implemented through Batch 5. It also includes acceleration scaffolding, which belongs to a later batch. That is acceptable for experimentation, but the Batch 1-5 foundation should be stabilized before treating joins, I/O, or hardware acceleration as product features.

## Current State

Implemented surfaces observed:

- Core: `DType`, `PandasType`, `Index`, `Series<T>`, `AnySeries`, `DataFrame`
- Selection basics: column access, row access, head/tail, slicing
- Batch 2/3-like operations: boolean masks, comparisons, arithmetic, describe, sort
- Batch 4-like operations: missing values, duplicates, cast, groupby, merge, concat, pivot
- Batch 5 I/O: CSV and JSON read/write
- Later-batch work already present: Accelerate and Metal scaffold

## Verdict

Directionally sound as a learning/prototype implementation.

Not yet sound as the foundation of a pandas-like Swift library. The biggest missing foundation is a real scalar/null model and typed column storage abstraction. Without that, CSV, JSON, join, groupby, missing value handling, and later hardware execution will keep accumulating special cases.

## High Priority Issues

### 1. Missing values need a real representation

Current behavior:

- `Double.nan` is treated as missing.
- `String.isEmpty` is treated as missing.
- `Int`, `Int32`, and `Bool` cannot be missing.
- Merge fills unmatched integer/string/bool cells with `Double.nan`, then later coerces them to `0`, `false`, or `"nan"` depending on inferred type.

This is the largest correctness risk.

Pandas makes a clear distinction between:

- Empty string: valid string value
- Missing value: `NaN`, `None`, `NA`, `NaT`
- Nullable integer/bool/string columns

Swift should not use `""` as NA. It will break real datasets immediately.

Recommended direction:

Introduce a scalar-level nullable model before expanding I/O and joins:

```swift
public enum PandasScalar: Equatable, Hashable {
    case int64(Int)
    case int32(Int32)
    case float64(Double)
    case float32(Float)
    case bool(Bool)
    case string(String)
    case missing
}
```

Or keep typed arrays but add a validity bitmap:

```swift
struct ColumnStorage<T> {
    var values: [T]
    var validity: [Bool] // true = valid, false = missing
}
```

The validity bitmap is the better long-term direction for Arrow, Parquet, SIMD, and GPU work.

### 2. `Index` is currently string-only

The plan says `Index<T>` with `IntIndex`, `StringIndex`, and later `DatetimeIndex`, but implementation stores every label as `String`.

This causes correctness problems:

- `1` and `"1"` collapse to the same label.
- Join/groupby keys are stringified.
- Datetime semantics cannot be layered cleanly later.
- Label-based lookup becomes O(n) through `firstIndex`.

Recommended direction:

Replace string-only `Index` with either:

```swift
public struct Index<Label: Hashable> {
    var labels: [Label]
    private var positions: [Label: [Int]]
}
```

Or use a type-erased `AnyIndex` with typed concrete indexes internally:

```swift
public enum AnyIndex {
    case int(Index<Int>)
    case string(Index<String>)
    case datetime(Index<Date>)
}
```

For pandas parity, duplicate labels must be allowed. Therefore index lookup should return `[Int]`, not only `Int?`.

### 3. Column order is not stable enough

`DataFrame` stores `_columnOrder`, but initialization takes a Swift dictionary and uses `Array(columns.keys)`. Dictionary order should not be treated as a public API contract.

This impacts:

- Pretty printing
- CSV output
- Tests that use `Set(...)` instead of exact order
- User expectations from `DataFrame(["a": ..., "b": ...])`

Recommended direction:

Add an ordered initializer and make it the internal base:

```swift
public init(_ columns: [(String, AnySeries)], index: Index? = nil)
```

Then keep the dictionary initializer as convenience only, with documented non-guaranteed order or explicit sorting.

### 4. Type erasure works, but it is too weak for the next phases

`AnySeries` can expose `dtype`, `count`, `value(at:)`, `slice`, and `cast`. That is fine for Batch 1. It becomes insufficient for Batch 3-6 because DataFrame operations repeatedly switch on `dtype`, cast manually, and rebuild columns.

Symptoms already visible:

- `DataFrame.isna`, `filterColumn`, `reorderColumn`, `describe`, `merge`, and `groupby` all duplicate dtype-switch logic.
- Adding `.datetime` or `.categorical` will require touching many files.
- Hardware acceleration cannot dispatch cleanly through `AnySeries`.

Recommended direction:

Create a real column protocol with typed storage behind it:

```swift
protocol ColumnProtocol {
    var name: String? { get }
    var count: Int { get }
    var dtype: DType { get }
    func value(at: Int) -> PandasScalar
    func take(_ indices: [Int]) -> AnySeries
    func isna() -> Series<Bool>
}
```

Then `DataFrame` operations can call column-level methods instead of maintaining a giant dtype switch everywhere.

### 5. Public API currently uses `precondition` too much

Length mismatches, bad indexes, mask size mismatches, and invalid joins currently crash the process. That is tolerable in a prototype. It is not good library behavior.

Recommended direction:

For public APIs, prefer `throws` or optional-return APIs with explicit errors:

```swift
public enum PandaSwiftError: Error {
    case lengthMismatch(expected: Int, actual: Int)
    case missingColumn(String)
    case dtypeMismatch(expected: DType, actual: DType)
    case invalidIndex
}
```

Keep `precondition` only for internal impossible states.

## Semantics Gaps Against Pandas

### Index alignment is missing

Arithmetic currently aligns by position. Pandas aligns by index labels for Series operations. This is a major semantic difference.

Example pandas behavior:

```python
pd.Series([1], index=["a"]) + pd.Series([2], index=["b"])
# a NaN
# b NaN
```

PandaSwift currently behaves more like vector arithmetic.

Recommendation: Decide explicitly:

- If mirroring pandas names, implement pandas alignment semantics.
- If keeping positional operations for speed, name/document them differently.

### Boolean mask should preserve row index

Filtering currently rebuilds default index in several paths. Pandas keeps the original row labels after filtering unless reset explicitly.

Recommendation: `DataFrame[mask]`, `Series.dropna`, and `Series.dropDuplicates` should preserve the filtered index labels.

### GroupBy ordering is inconsistent

`groups()` appears to try preserving encounter order, but returns a dictionary, then aggregation sorts keys. Pandas defaults to sorted group keys in many cases, but also supports `sort=False`.

Recommendation:

Add `sort: Bool = true` to `groupby`, and make ordering explicit.

### Merge order is not pandas-like

Merge sorts keys. Pandas left joins preserve left key order. Inner joins generally preserve left order too.

Recommendation:

For `left` and `inner`, emit rows in left order. For `right`, emit right order. For `outer`, define and test the order explicitly.

## Batch 5 I/O Review

Batch 5 is implemented in `Sources/PandaSwift/IO/CSV.swift` and `Sources/PandaSwift/IO/JSON.swift`. It is useful as a demo-quality reader/writer, but it is not yet pandas-grade and can silently corrupt real data.

### CSV

- Quoted delimiters are not parsed.
- Quoted newlines are not parsed.
- Empty rows are dropped.
- Missing numeric cells are dropped via `compactMap`, shrinking columns.
- Type inference samples only first 20 rows.
- The parser trims whitespace globally, which can alter string data.
- Rows with missing trailing fields can create shorter typed columns.

This can silently corrupt data.

### JSON

JSON read/write is cleaner than CSV, but it has similar semantic risks:

- Column names are sorted from the first object, so input object/key order is not preserved.
- Keys not present in the first object are ignored for later records.
- Missing fields become `""`, then may become `0`, `false`, or empty string depending on inferred dtype.
- `NSNull` is treated as missing during inference, but there is no nullable column model to preserve it.
- `JSONSerialization` returns Foundation numeric types in ways that can differ from plain `Int`/`Double`; type inference should be hardened.

### I/O Recommendation

Do not present Batch 5 I/O as reliable yet. Mark it experimental until tests include:

- `"a,b",2`
- escaped quotes
- blank numeric cells
- blank string cells
- rows with missing trailing columns
- CRLF line endings
- JSON records where later objects contain fields missing from the first object
- JSON `null` in int, bool, string, and float columns
- JSON object order and output column order expectations

For CSV, either write a proper state-machine parser or use a vetted parser. Do not continue with `line.split(separator:)` for anything beyond a toy reader.

For JSON, define a schema union across all records before building columns, and preserve missingness through the nullable storage model.

## Hardware Acceleration Readiness

The Accelerate path is a useful proof of concept, but hardware acceleration is not ready to be a central design claim yet.

Main blockers:

- Storage is plain `[T]` copied often through slicing, filtering, sorting, merge, and groupby.
- `AnySeries.value(at:) -> Any` boxes scalar values and blocks vectorized execution.
- Operations rebuild arrays repeatedly.
- Metal backend compiles one hardcoded Float add kernel and is not connected to a column execution model.

Recommended sequence:

1. Stabilize typed column storage plus validity bitmap.
2. Add `take(indices:)`, `filter(mask:)`, and numeric kernels at column level.
3. Benchmark scalar vs Accelerate on realistic sizes.
4. Only then add automatic backend selection.
5. Treat Metal as a later large-array path, not a default path. CPU memory bandwidth plus Accelerate will beat GPU transfer overhead for many DataFrame workloads.

## API Shape Improvements

### Add pandas-like named accessors

Swift cannot literally support `df.iloc[]`, but you can get close:

```swift
df.iloc[0..<5]
df.loc["rowA"]
df.columns(["a", "b"])
df.column("age", as: Int.self)
```

Avoid overloading subscripts too heavily. Typed Swift APIs should be readable and safe.

### Make row access less central

`df[row: 1] -> [String: Any]` is useful for demos but should not become the main internal mechanism. Row dictionaries are expensive and erase types.

Prefer columnar operations internally.

### Separate internal and public API

Right now many internals are module-visible, which is okay under `@testable`, but the library should deliberately mark public API. Avoid accidentally making prototype surfaces permanent.

## Test Improvements Needed

The tests are broad, but many verify happy paths only. Add tests that catch semantic bugs:

- Exact column order from construction, selection, merge, concat, CSV roundtrip
- Filter preserves index
- Dropna preserves index
- Empty string is not missing once a real missing model exists
- Left merge preserves left order
- Inner merge with duplicate keys creates cartesian matches in left order
- Join with missing values does not coerce missing string to `"nan"` or missing int to `0`
- Series arithmetic with mismatched indexes follows the chosen alignment policy
- CSV quoted delimiters and blank numeric cells

## Recommended Immediate Refactor Before Batch 6

Do this before investing more in groupby/merge depth, Parquet, or acceleration.

### Step 1: Define data validity

Pick one:

- Short-term: `Series<T?>` support for nullable columns.
- Better: typed `ColumnStorage<T>` with validity bitmap.

I recommend validity bitmap.

### Step 2: Replace string-only index

At minimum, add `Index<Int>` and `Index<String>` with lookup maps. If that is too large, rename current `Index` to `StringIndex` and avoid pretending it is generic.

### Step 3: Move dtype switches into column methods

Add methods to `AnySeries` / storage:

- `isna()`
- `take(_ indices: [Int])`
- `filter(_ mask: Series<Bool>)`
- `castedValues`
- `toScalars()`

This will reduce duplication and make future dtypes feasible.

### Step 4: Lock public semantics

Write a short `docs/semantics.md` answering:

- Does Series arithmetic align by index or by position?
- Are empty strings missing?
- Are ints nullable?
- Does filtering preserve index?
- Does merge preserve left order?
- What dtypes are stable in v0?

This document will prevent accidental drift.

## What Is Good

- The basic project structure is clean.
- The library builds and tests pass.
- The generic `Series<T>` is a good starting point.
- Type-erased `AnySeries` is the right category of solution for heterogeneous DataFrame columns.
- Columnar orientation is correct.
- The demo is useful for smoke testing user-facing ergonomics.
- Tests already cover more than Batch 1 and give a base for refactoring.

## Suggested Batch Boundary Reset

Treat current code as:

- Batch 1-5 prototype: done enough to evaluate.
- Batch 1-5 stabilization: not done.
- Batch 5 I/O: implemented, but experimental until null/schema/CSV parser issues are fixed.
- Batch 7 acceleration: keep as experimental until storage semantics are fixed.

Proposed next milestone:

```text
Milestone: Batch 1-5 Foundation Freeze

Must have:
- Stable nullable column model
- Typed or explicitly string-only index decision
- Column order guarantee
- Filter/dropna/merge index and order semantics
- No silent coercion of missing values to 0/false/"nan"
- CSV parser handles quoted fields and missing trailing cells
- JSON reader unions schema across all records and preserves nulls
- Tests for the above
```

## Bottom Line

The implementation is moving fast and is technically promising, but it is currently building advanced pandas features on top of weak scalar/index/null foundations. Fix missing values, index typing, column ordering, I/O missingness, and column protocol responsibilities now. Those are cheaper to fix before Batch 6 than after groupby, merge, Parquet, and acceleration become more deeply coupled to the current model.
