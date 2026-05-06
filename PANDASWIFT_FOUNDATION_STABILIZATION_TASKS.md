# PandaSwift Foundation Stabilization Tasks

Date: 2026-05-05  
Purpose: stop feature expansion temporarily and stabilize pandas-critical semantics before continuing the 8-batch plan.

## Decision

Do not continue directly to the next feature batch yet.

The repo has useful work through Batch 5 and some Batch 8/acceleration work, but pandas parity depends on foundations that are still split between old and new models.

Next milestone:

```text
Foundation Stabilization Batch
```

After this passes, continue:

```text
Batch 6 GroupBy/Merge depth -> Batch 8 Time Series -> Batch 7 Acceleration
```

Acceleration should stay last because faster wrong semantics are still wrong.

## Current Test State

```text
swift test
189 tests, 0 failures
```

Important warning:

SwiftPM reports the pandas parity fixture files under `Tests/PandaSwiftParityTests/expected/` and `pandas_cases/` as unhandled resources. That means the current parity tests are not fully proving pandas parity from generated fixtures.

## Critical Issues To Fix

### 1. Make Parity Tests Real

Problem:

`Tests/PandaSwiftParityTests/ParityTests.swift` mostly uses hand-written assertions. The generated pandas JSON fixtures exist, but SwiftPM warns they are unhandled resources.

Implement:

- Add resources to `Package.swift`:

```swift
.testTarget(
    name: "PandaSwiftParityTests",
    dependencies: ["PandaSwift"],
    resources: [
        .process("expected")
    ]
)
```

- Add a fixture loader using `Bundle.module`.
- Make parity tests compare Swift outputs against `expected/*.json`.
- Keep the Python scripts as source/reference, but do not rely on them being bundled unless needed.

Acceptance:

- `swift test` has no unhandled-resource warnings for parity fixtures.
- At least these dimensions are compared: values, missing mask, index labels, column order, row count, column count, dtype where possible.

### 2. Make `AnyIndex` The Real Index

Problem:

`AnyIndex`, `LabelIndex`, and `RangeIndex` exist, but `Series` and `DataFrame` still use old string-only `Index`.

Implement:

- Replace `public var index: Index` with `public var index: AnyIndex` in `DataFrame`.
- Replace `Series<T>.index: Index` or rebuild `Series` on the new index model.
- Keep compatibility helpers only at edges.
- Ensure duplicate labels are supported.
- Stop treating every label as a plain string if true pandas parity is the goal.

Acceptance:

- `RangeIndex` is the default.
- Duplicate labels can be selected and preserved.
- Filtering preserves original labels.
- `1` and `"1"` are not treated as the same label in the final public API.

### 3. Retire Or Rebuild Old `Series<T>`

Problem:

Old `Series<T>` still uses `[T]`, string index, positional arithmetic, and fake missing values during reindex.

Implement one of these:

Preferred:

- Rebuild `Series` as a public typed facade over `AnySeries`/`ColumnProtocol`.

Acceptable short-term:

- Mark old `Series<T>` as compatibility/demo API.
- Move all pandas-like operations to `AnySeries`.

Acceptance:

- There is only one canonical implementation path for missing values, alignment, filtering, and reductions.
- New features do not add logic to both `Series<T>` and `AnySeries`.

### 4. Make Arithmetic Align By Label

Problem:

`Series + Series`, `-`, `*`, `/` still align by position. Pandas aligns by labels.

Implement:

- Add aligned arithmetic at canonical Series/AnySeries layer.
- For labels missing on either side, output missing.
- Keep explicit positional arithmetic only if named clearly.

Acceptance:

Example equivalent:

```python
pd.Series([1], index=["a"]) + pd.Series([2], index=["b"])
```

PandaSwift should return labels `["a", "b"]` with missing values for both positions.

### 5. Remove Fake Missing Conversions

Problem:

Missing values still become:

- `0` for ints
- `false` for bools
- `""` for strings
- `Double.nan` for generic row access

Implement:

- `AnySeries.cast()` must not silently coerce missing to fake values.
- Add nullable cast APIs or return `[T?]` where needed.
- `DataFrame[row:]` should return `[String: PandasScalar]` or a proper row object, not `[String: Any]` with fake missing.
- Reindex, merge, JSON, and CSV should preserve `.missing`.

Acceptance:

- Missing nullable int does not become `0`.
- Missing nullable bool does not become `false`.
- Missing nullable string does not become `""`.
- Empty string remains a valid non-missing string.

### 6. Fix `resetIndex(drop:)`

Problem:

`resetIndex(drop: true)` currently uses:

```swift
Array(zip(_columnOrder, _columns.values.map { $0 }))
```

Dictionary values are not guaranteed to match `_columnOrder`.

Implement:

Build columns by iterating `_columnOrder` and looking up `_columns[name]`.

Acceptance:

- Column names and data remain paired correctly after `resetIndex(drop: true)`.
- Add a test with intentionally ordered columns and distinct values.

### 7. Fix CSV Parser Semantics

Problem:

CSV parser now handles quoted commas and escaped quotes, but it splits by newline before parsing, so quoted newlines break. It also trims field whitespace.

Implement:

- Parse the entire CSV content with a state machine.
- Respect quoted newlines.
- Preserve whitespace inside fields.
- Only trim if an explicit option requests it.
- Keep blank fields as missing, not dropped.

Acceptance:

- CSV with quoted newline parses correctly.
- `"  hello  "` stays `"  hello  "`.
- Missing trailing fields preserve row width and null mask.

### 8. Tighten GroupBy/Merge Semantics

Problem:

GroupBy and merge are improved but still string-key based internally.

Implement:

- Group keys should use typed scalar identity, not only `.description`.
- Merge keys should use typed scalar identity.
- Missing-key behavior should match the pinned pandas version.
- Preserve expected order for `left`, `right`, `inner`, and define `outer`.

Acceptance:

- `1` and `"1"` do not collide as group/merge keys.
- Duplicate keys produce cartesian join matches.
- Left join preserves left order.

## Required New Tests

Add tests before or during implementation:

- Parity fixture loading via `Bundle.module`
- `resetIndex(drop: true)` preserves column-name/data pairing
- Missing int cast does not become `0`
- Missing bool cast does not become `false`
- Missing string cast does not become `""`
- Empty string is not missing
- Series arithmetic aligns by label
- Duplicate index label selection returns all rows
- CSV quoted newline
- CSV whitespace preservation
- JSON null roundtrip preserves null mask
- GroupBy key `1` distinct from `"1"`
- Merge key `1` distinct from `"1"`

## Stop Conditions

Do not continue to larger feature batches until:

- `swift test` passes.
- SwiftPM has no unhandled parity-resource warnings.
- Old and new index/series paths are not competing for canonical behavior.
- Missing values are never silently coerced into valid values.
- Arithmetic alignment matches pandas for basic Series/DataFrame cases.

## Next Feature Order After Stabilization

After this stabilization batch:

1. Continue Batch 6: deeper groupby, merge, join, concat, pivot.
2. Then Batch 8: time series, rolling, resample, datetime index.
3. Then Batch 7: Accelerate/Metal optimization.

Reason:

GroupBy/merge and time series depend heavily on index, null, and alignment semantics. Acceleration depends on stable storage and should not drive public API design.

## Bottom Line

The implementation is progressing fast, but the next task is not more feature surface. The next task is to make the new pandas-parity foundation the only real foundation: `AnyIndex`, nullable column storage, scalar missing values, aligned arithmetic, fixture-backed parity tests, and robust I/O semantics.
