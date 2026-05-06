#!/usr/bin/env python3
"""Generate parity test fixtures for index and selection behavior."""
import json
import pandas as pd
import numpy as np
import sys
import os

OUTPUT_DIR = os.path.join(os.path.dirname(__file__), '..', 'expected')

def ensure_dir(path):
    os.makedirs(path, exist_ok=True)

def to_json_fixture(obj, name: str):
    path = os.path.join(OUTPUT_DIR, f"{name}.json")
    with open(path, 'w') as f:
        json.dump(obj, f, indent=2, default=str)
    print(f"  wrote {name}.json")

def series_to_dict(s):
    return {
        "values": s.tolist(),
        "index": list(s.index),
        "name": s.name if s.name is not None else None,
        "dtype": str(s.dtype)
    }

def dataframe_to_dict(df):
    return {
        "columns": list(df.columns),
        "index": list(df.index),
        "data": {col: df[col].tolist() for col in df.columns},
        "dtypes": {col: str(df[col].dtype) for col in df.columns}
    }

def main():
    ensure_dir(OUTPUT_DIR)

    # --- Duplicate index labels ---
    s = pd.Series([10, 20, 30, 40], index=["a", "b", "a", "c"])
    to_json_fixture({
        "loc_a": s.loc["a"].tolist(),
        "iloc_0": s.iloc[0],
        "iloc_slice": s.iloc[0:3].tolist(),
        "values": s.tolist(),
        "index": list(s.index)
    }, "index_duplicate_labels")

    # --- Integer index vs string index ---
    s_int = pd.Series([1, 2, 3], index=[10, 20, 30])
    s_str = pd.Series([4, 5, 6], index=["10", "20", "30"])
    to_json_fixture({
        "int_iloc_0": s_int.iloc[0],
        "str_iloc_0": s_str.iloc[0]
    }, "index_int_vs_string")

    # --- DataFrame iloc ---
    df = pd.DataFrame({
        "A": [1, 2, 3, 4, 5],
        "B": [6, 7, 8, 9, 10],
        "C": [11, 12, 13, 14, 15]
    }, index=["x", "y", "z", "w", "v"])
    to_json_fixture({
        "iloc_row_0": dataframe_to_dict(df.iloc[[0]]),
        "iloc_row_1_3": dataframe_to_dict(df.iloc[1:3]),
        "iloc_row_last": dataframe_to_dict(df.iloc[[-1]]),
        "iloc_rows_cols": dataframe_to_dict(df.iloc[0:2, 0:2]),
        "iloc_scalar": df.iloc[2, 1]
    }, "index_iloc")

    # --- DataFrame loc ---
    df = pd.DataFrame({
        "A": [1, 2, 3],
        "B": [4, 5, 6]
    }, index=["a", "b", "c"])
    to_json_fixture({
        "loc_label": dataframe_to_dict(df.loc[["a", "c"]]),
        "loc_slice": dataframe_to_dict(df.loc["a":"b"]),
        "loc_label_col": dataframe_to_dict(df.loc[["b"], ["B"]])
    }, "index_loc")

    # --- Filtering preserves index ---
    df = pd.DataFrame({
        "A": [1, 2, 3, 4],
        "B": [1, 0, 1, 0]
    }, index=["w", "x", "y", "z"])
    filtered = df[df["B"] == 1]
    to_json_fixture({
        "filtered": dataframe_to_dict(filtered),
        "filtered_index": list(filtered.index)
    }, "index_filter_preserves")

    # --- reset_index ---
    df = pd.DataFrame({"A": [1, 2, 3]}, index=["a", "b", "c"])
    r = df.reset_index()
    to_json_fixture({
        "reset_index": dataframe_to_dict(r)
    }, "index_reset")

    # --- set_index ---
    df = pd.DataFrame({"A": [1, 2, 3], "B": ["x", "y", "z"]})
    r = df.set_index("B")
    to_json_fixture({
        "set_index": dataframe_to_dict(r)
    }, "index_set")

if __name__ == "__main__":
    main()
