# PandaSwift vs pandas Performance Benchmarks

This repo includes a small side-by-side benchmark harness for comparing PandaSwift with Python pandas on the same deterministic dataset.

Run the full benchmark suite:

```bash
python3 scripts/run_benchmarks.py --rows 100000 --iterations 5
```

Run a smaller smoke test:

```bash
python3 scripts/run_benchmarks.py --rows 10000 --iterations 2
```

Run selected cases:

```bash
python3 scripts/run_benchmarks.py --cases series_sum,groupby_sum,rolling_mean_64 --rows 250000
```

The wrapper builds `PandaSwiftBenchmarks` in release mode, runs the Swift executable, runs the pandas peer script, and prints a Markdown table with median timings and checksum parity.

## Cases

- `dataframe_construct`: construct a 7-column dataframe from prebuilt columns.
- `series_sum`: sum one numeric series.
- `series_arithmetic`: add two numeric series and sum the result.
- `boolean_filter`: filter rows with a numeric mask.
- `sort_values`: sort by a numeric column.
- `groupby_sum`: group by a string key and sum a numeric column.
- `rolling_mean_64`: compute a rolling mean with a 64-row window.
- `merge_inner`: inner join on an integer key.
- `corr_4cols`: correlation matrix across four numeric columns.
- `csv_roundtrip`: write and read the full dataframe as CSV.

## Notes

- Use release builds for Swift. Debug builds are not representative.
- pandas must be available in the `python3` environment used to run the wrapper.
- Checksums are coarse sanity checks. A `diff` marker means the operation shape or numeric total diverged enough to inspect before trusting the timing.
- `merge_inner` is capped at 50,000 rows internally so large stress runs do not let join cost dominate every run.
