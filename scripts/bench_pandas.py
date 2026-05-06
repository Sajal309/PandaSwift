#!/usr/bin/env python3
import argparse
import gc
import json
import math
import os
import statistics
import time

try:
    import pandas as pd
except ImportError as exc:
    raise SystemExit(
        "Python pandas is not installed. Install it with `python3 -m pip install pandas` "
        "or run this script from an environment that already has pandas."
    ) from exc


ALL_CASES = [
    "dataframe_construct",
    "series_sum",
    "series_arithmetic",
    "boolean_filter",
    "sort_values",
    "groupby_sum",
    "rolling_mean_64",
    "merge_inner",
    "corr_4cols",
    "csv_roundtrip",
]


def make_columns(rows: int, groups: int):
    ids = list(range(rows))
    keys = [f"k{i % groups}" for i in range(rows)]
    v1 = [((i * 37) % 10_000) / 10.0 for i in range(rows)]
    v2 = [((i * 91) % 7_000) / 7.0 for i in range(rows)]
    v3 = [((i * 17 + 13) % 5_000) / 5.0 for i in range(rows)]
    v4 = [v1[i] * 0.35 + v2[i] * 0.15 + float(i % 11) for i in range(rows)]
    flags = [i % 7 == 0 for i in range(rows)]
    return ids, keys, v1, v2, v3, v4, flags


def make_dataframe(ids, keys, v1, v2, v3, v4, flags):
    return pd.DataFrame(
        {
            "id": ids,
            "key": keys,
            "v1": v1,
            "v2": v2,
            "v3": v3,
            "v4": v4,
            "flag": flags,
        }
    )


def numeric_checksum(df: pd.DataFrame) -> float:
    numeric = df.select_dtypes(include="number")
    if numeric.empty:
        return float(df.shape[0] + df.shape[1])
    return float(df.shape[0] + df.shape[1] + numeric.to_numpy().sum())


def make_dataset(rows: int, groups: int):
    ids, keys, v1, v2, v3, v4, flags = make_columns(rows, groups)
    df = make_dataframe(ids, keys, v1, v2, v3, v4, flags)

    merge_rows = min(rows, 50_000)
    left_ids = list(range(merge_rows))
    right_ids = list(range(0, merge_rows, 2))
    merge_left = pd.DataFrame(
        {
            "id": left_ids,
            "left_value": [float((i * 29) % 10_000) for i in left_ids],
        }
    )
    merge_right = pd.DataFrame(
        {
            "id": right_ids,
            "right_value": [float((i * 31) % 10_000) for i in right_ids],
        }
    )

    return {
        "ids": ids,
        "keys": keys,
        "v1": v1,
        "v2": v2,
        "v3": v3,
        "v4": v4,
        "flags": flags,
        "series1": pd.Series(v1, name="v1"),
        "series2": pd.Series(v2, name="v2"),
        "df": df,
        "merge_left": merge_left,
        "merge_right": merge_right,
    }


def operation_for(name: str, dataset, csv_path: str):
    if name == "dataframe_construct":
        return lambda: float(
            sum(make_dataframe(dataset["ids"], dataset["keys"], dataset["v1"], dataset["v2"], dataset["v3"], dataset["v4"], dataset["flags"]).shape)
        )
    if name == "series_sum":
        return lambda: float(dataset["series1"].sum())
    if name == "series_arithmetic":
        return lambda: float((dataset["series1"] + dataset["series2"]).sum())
    if name == "boolean_filter":
        return lambda: numeric_checksum(dataset["df"][dataset["series1"] > 500.0])
    if name == "sort_values":
        def sort_values():
            sorted_df = dataset["df"].sort_values("v1", ascending=False)
            return float(len(sorted_df) + sorted_df["v1"].iloc[0])
        return sort_values
    if name == "groupby_sum":
        return lambda: numeric_checksum(dataset["df"].groupby("key", sort=True)[["v1"]].sum().reset_index())
    if name == "rolling_mean_64":
        def rolling():
            rolled = dataset["series1"].rolling(window=64).mean()
            return float(rolled.dropna().tail(32).sum())
        return rolling
    if name == "merge_inner":
        return lambda: numeric_checksum(dataset["merge_left"].merge(dataset["merge_right"], on="id", how="inner"))
    if name == "corr_4cols":
        return lambda: numeric_checksum(dataset["df"][["v1", "v2", "v3", "v4"]].corr())
    if name == "csv_roundtrip":
        def csv_roundtrip():
            dataset["df"].to_csv(csv_path, index=False)
            read_back = pd.read_csv(csv_path)
            return float(sum(read_back.shape))
        return csv_roundtrip
    raise SystemExit(f"Unknown benchmark case: {name}")


def run_case(name: str, args, dataset):
    op = operation_for(name, dataset, args.csv_path)
    for _ in range(args.warmups):
        op()

    samples = []
    checksum = math.nan
    for _ in range(args.iterations):
        gc.collect()
        start = time.perf_counter()
        checksum = op()
        samples.append(time.perf_counter() - start)

    return {
        "library": "pandas",
        "case": name,
        "rows": args.rows,
        "groups": args.groups,
        "iterations": args.iterations,
        "median_seconds": statistics.median(samples),
        "best_seconds": min(samples),
        "checksum": checksum,
    }


def parse_args():
    parser = argparse.ArgumentParser(description="pandas side of the PandaSwift performance benchmark suite.")
    parser.add_argument("--rows", type=int, default=100_000)
    parser.add_argument("--groups", type=int, default=100)
    parser.add_argument("--iterations", type=int, default=5)
    parser.add_argument("--warmups", type=int, default=1)
    parser.add_argument("--cases", default=",".join(ALL_CASES))
    parser.add_argument("--csv-path", default="/tmp/pandas_benchmark.csv")
    return parser.parse_args()


def main():
    args = parse_args()
    selected = [case for case in ALL_CASES if case in set(args.cases.split(","))]
    dataset = make_dataset(args.rows, args.groups)
    for case_name in selected:
        print(json.dumps(run_case(case_name, args, dataset), sort_keys=True), flush=True)
    if os.path.exists(args.csv_path):
        try:
            os.remove(args.csv_path)
        except OSError:
            pass


if __name__ == "__main__":
    main()
