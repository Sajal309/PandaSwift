# PandaSwift New Implementation Slate

Date: 2026-05-07

Baseline:

- `swift build`: passing, no warnings observed.
- `swift test`: 596 tests, 0 failures.
- `swift test --filter PandaSwiftParityTests`: 36 tests, 0 failures.
- Current priority: do not add broad new API surface until the remaining foundation risks are closed.

## North Star

Move PandaSwift from a broad pandas-like prototype to a correctness-first pandas-compatible core.

The next work should focus on:

1. typed indexes,
2. nullable/missing fidelity,
3. duplicate-label correctness,
4. pandas-backed parity fixtures,
5. real external I/O compatibility,
6. clean deterministic acceleration.

## Phase A: Test And Runtime Cleanliness

Goal: make the current green suite operationally clean, silent, and reproducible.

| Task | Priority | Target |
|---|---:|---|
| Fix Metal shader compile stderr from `atomic_add_explicit` | Critical | `Sources/PandaSwift/Acceleration/MetalBackend.swift` |
| Split Metal shader sources or remove unused broken `sumReduce` kernel | Critical | `MetalBackend.swift` |
| Add a test/CI guard that fails on Metal shader compiler errors | High | `Tests/PandaSwiftTests/AccelerationCorrectnessTests.swift` |
| Add a single verification script for build + full tests + parity tests + fixture count | High | `scripts/verify_correctness.sh` |
| Add documented baseline command output expectations | Medium | `docs/verification.md` |

Acceptance:

- `swift test` passes with no crash and no Metal shader compiler stderr.
- One command verifies the current correctness baseline.

## Phase B: Make `AnyIndex` Canonical

Goal: retire the old string-only `Index` as the core index model.

| Task | Priority | Target |
|---|---:|---|
| Change `Series._index` and `Series.index` from `Index` to `AnyIndex` | Critical | `Sources/PandaSwift/Series/Series.swift` |
| Change `DataFrame.index` from `Index` to `AnyIndex` | Critical | `Sources/PandaSwift/DataFrame.swift` |
| Keep `Index` as a compatibility typealias/facade only if needed | High | `Sources/PandaSwift/Core/Index.swift` |
| Add typed label support for int/string/date index labels without string conflation | Critical | `Sources/PandaSwift/Index/` |
| Audit all `.labels`, `label(at:)`, `position(for:)`, and `allPositions(for:)` call sites | Critical | all sources |
| Preserve source compatibility with common `Index(["a", "b"])` construction where practical | Medium | public API |

Acceptance:

- `Series([1,2], index: [1,2])` and `Series([1,2], index: ["1","2"])` are distinguishable.
- `DataFrame.index` and `Series.index` expose the canonical index abstraction.
- Existing 596 tests still pass after migration.
- New parity fixtures cover integer-vs-string labels.

## Phase C: Remove Lossy `.values` From Internals

Goal: `.values` can remain as a convenience API, but internal correctness must use scalars/null masks.

| Task | Priority | Target |
|---|---:|---|
| Audit every internal use of `.values` | Critical | `Sources/PandaSwift/` |
| Convert missing-sensitive operations to `scalars`, `optionalValues`, or storage-level null masks | Critical | multiple |
| Add tests proving missing `Int`, `String`, and `Bool` are not treated as `0`, `""`, or `false` internally | Critical | `Tests/PandaSwiftParityTests` |
| Add `Series.values` documentation warning that it is lossy for nullable non-float types | High | docs/API comments |
| Add `Series.requiredValues` or similar throwing API if a strict non-null view is useful | Medium | `Series.swift` |

High-risk call sites:

- comparisons,
- reductions,
- rolling/expanding,
- `where` / `mask`,
- boolean filtering,
- groupby aggregations,
- merge/group keys,
- CSV/JSON export paths.

Acceptance:

- Missing-sensitive parity fixtures fail if internals accidentally use fake values.
- `.values` is not used in implementation paths where missingness changes output.

## Phase D: Duplicate-Label Semantics Everywhere

Goal: duplicate labels should behave predictably and pandas-like across the library, not just in one lookup path.

| Task | Priority | Target |
|---|---:|---|
| Add duplicate-label parity fixtures for `.loc` row selection | Critical | `Tests/PandaSwiftParityTests` |
| Add duplicate-label fixtures for `reindex` | Critical | `Indexing/Reindex.swift` |
| Add duplicate-label fixtures for `concat(axis: .columns)` | Critical | `Operations/Concat.swift`, `Concat+Advanced.swift` |
| Add duplicate-label fixtures for arithmetic alignment | Critical | `Operations/DataFrame+Arithmetic.swift`, `Series+Numeric.swift` |
| Add duplicate-label fixtures for joins/merges on index | High | `Operations/Merge+Advanced.swift`, `DataFrame+Join.swift` |
| Replace first-position-only alignment where pandas requires multi-match behavior | Critical | multiple |

Acceptance:

- Any operation using labels has an explicit behavior for duplicates.
- No accidental `position(for:)` first-match behavior in alignment paths unless documented and tested.

## Phase E: Indexing API Contract

Goal: decide and enforce whether PandaSwift indexing is pandas-strict or Swift-optional.

| Task | Priority | Target |
|---|---:|---|
| Decide `.loc/.iloc/.at/.iat` error contract | Critical | `Indexing/` |
| Add throwing variants or strict behavior for missing labels/out-of-range positions | High | `Loc.swift`, `ILoc.swift`, `AtIat.swift` |
| Add fixtures for scalar selection, duplicate labels, missing labels, boolean masks, and slicing bounds | Critical | `Tests/PandaSwiftParityTests` |
| Support nullable boolean masks explicitly | High | `Loc.swift`, `ILoc.swift`, `WhereMask.swift` |
| Confirm callable indexing behavior against pandas fixtures | Medium | `Loc.swift`, `ILoc.swift` |

Acceptance:

- Missing label behavior is consistent and documented.
- `.at/.iat` no longer silently hide errors unless that is explicitly the chosen Swift API.

## Phase F: Real I/O Compatibility

Goal: distinguish internal binary roundtrip from actual pandas/Arrow-compatible file formats.

| Task | Priority | Target |
|---|---:|---|
| Rename/document current `PSWP` Parquet implementation as internal format, or remove it | Critical | `IO/Parquet.swift` |
| Rename/document current `FEA1` Feather implementation as internal format, or remove it | Critical | `IO/Feather.swift` |
| Implement real Parquet via Arrow-compatible library/bindings | High | `IO/Parquet.swift` |
| Implement real Feather/Arrow IPC support | Medium | `IO/Feather.swift` |
| Enable currently disabled Parquet/Feather tests only after real compatibility is present | High | `Tests/PandaSwiftTests/Phase5IOTests.swift` |
| Add pandas-generated file fixtures for CSV, JSON, Parquet, Feather | High | `Tests/PandaSwiftParityTests/Resources` |

Acceptance:

- Files written by pandas can be read by PandaSwift.
- Files written by PandaSwift can be read by pandas.
- Disabled `_testParquet*` and `_testFeather*` are either enabled or removed.

## Phase G: GroupBy / Merge / Reshape Deep Parity

Goal: move business-data workflows from smoke coverage to serious parity.

| Task | Priority | Target |
|---|---:|---|
| GroupBy duplicate keys + null keys fixtures | Critical | `Operations/GroupBy*.swift` |
| GroupBy `as_index`, `sort`, `dropna`, categorical groups | Critical | `GroupBy.swift`, `GroupBy+Advanced.swift` |
| Multi-aggregation output shape parity | High | `GroupBy+Agg.swift` |
| Merge null-key behavior and duplicate-key cartesian behavior | Critical | `Merge.swift`, `Merge+Advanced.swift` |
| `left_index/right_index` merge parity after `AnyIndex` migration | High | `Merge+Advanced.swift` |
| Real `concat(keys:)` design: MultiIndex or documented flat-label compromise | High | `Concat+Advanced.swift` |
| `melt/stack/unstack/explode` fixtures with nulls and duplicate columns/indexes | Medium | `DataFrame+Reshape.swift` |

Acceptance:

- Core groupby/merge/reshape outputs match pandas fixtures for nulls, duplicates, ordering, and output labels.

## Phase H: Reduction And Statistical Semantics

Goal: make reductions pandas-shaped and dtype-aware.

| Task | Priority | Target |
|---|---:|---|
| Audit Series/DataFrame reductions for return shape parity | High | `DataFrame+Reductions.swift`, `Series+Stats.swift` |
| Expand `numericOnly`, `skipna`, and `ddof` coverage | High | multiple |
| Add all-missing column fixtures | High | parity tests |
| Add mixed dtype fixtures | High | parity tests |
| Add nullable integer/boolean reduction fixtures | Critical | parity tests |
| Align `idxmin/idxmax` semantics with index labels and missing values | Medium | `DataFrame+Reductions.swift` |

Acceptance:

- Reductions return pandas-compatible shape, label, and missing behavior for mixed and nullable data.

## Phase I: Time Series And Categorical Correctness

Goal: move time/categorical features from broad API coverage to edge-case correctness.

| Task | Priority | Target |
|---|---:|---|
| Add real `PeriodIndex` or explicitly postpone | High | `Sources/PandaSwift/Index/` |
| Add DST/timezone fixtures | High | `TimeSeries/Timezone.swift` |
| Add month-end, business-day, weekly, yearly frequency fixtures | High | `TimeSeries/DateRange.swift` |
| Expand `DatetimeIndex` slicing and comparison fixtures | Medium | `Index/DatetimeIndex.swift` |
| Categorical ordered comparison parity | High | `Accessors/CategoricalAccessor.swift` |
| Categorical sort and `CategoricalIndex` design | Medium | `Accessors/CategoricalAccessor.swift`, `Index/` |

Acceptance:

- Time-series and categorical behavior is proven against pandas fixtures in edge cases, not only simple examples.

## Phase J: Documentation And API Truth

Goal: make docs reflect what is truly pandas-compatible and what is intentionally PandaSwift-specific.

| Task | Priority | Target |
|---|---:|---|
| Create a compatibility matrix by API | High | `docs/pandas-compatibility.md` |
| Mark APIs as `parity-tested`, `smoke-tested`, `prototype`, or `PandaSwift-specific` | High | docs |
| Document nullable behavior and `.values` caveats | Critical | docs/API comments |
| Document index model after `AnyIndex` decision | Critical | docs |
| Document I/O truth: real external format vs internal roundtrip | Critical | docs |

Acceptance:

- A user can tell which APIs are safe for pandas-like work and which are still experimental.

## Suggested Immediate Sprint

Do this before any new feature phase:

1. Fix Metal shader stderr.
2. Decide `AnyIndex` migration strategy.
3. Audit `.values` call sites and convert the riskiest internals.
4. Add duplicate-label parity fixtures for concat, reindex, arithmetic, and loc.
5. Mark Parquet/Feather honestly as custom/internal or start real Arrow work.

## Definition Of Done For The Next Hardening Pass

- `swift build` passes with no warnings.
- `swift test` passes with no failures and no unexpected stderr errors.
- `swift test --filter PandaSwiftParityTests` passes.
- Parity fixture count increases from 53 to at least 80.
- `Series.index` and `DataFrame.index` either use `AnyIndex`, or the migration is explicitly documented as not done.
- No disabled Parquet/Feather tests remain without an explicit issue note.
- The compatibility matrix states what is actually pandas-compatible.
