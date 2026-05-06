#!/usr/bin/env python3
"""Generate parity test fixtures for Series alignment behavior."""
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

    # --- Series alignment tests ---
    s1 = pd.Series([1, 2, 3], index=["a", "b", "c"])
    s2 = pd.Series([4, 5, 6], index=["b", "c", "d"])
    a1, a2 = s1.align(s2, join="outer")
    to_json_fixture({
        "left": series_to_dict(a1),
        "right": series_to_dict(a2)
    }, "series_align_outer")

    a1, a2 = s1.align(s2, join="inner")
    to_json_fixture({
        "left": series_to_dict(a1),
        "right": series_to_dict(a2)
    }, "series_align_inner")

    a1, a2 = s1.align(s2, join="left")
    to_json_fixture({
        "left": series_to_dict(a1),
        "right": series_to_dict(a2)
    }, "series_align_left")

    # --- Series arithmetic with alignment ---
    a1, a2 = s1.align(s2, join="outer")
    result = a1.add(a2)

    to_json_fixture({
        "result": series_to_dict(result)
    }, "series_add_aligned_outer")

    # --- Series reindex ---
    s = pd.Series([10, 20, 30], index=["x", "y", "z"])
    r = s.reindex(["x", "z", "w"])
    to_json_fixture({
        "result": series_to_dict(r)
    }, "series_reindex")

    # --- DataFrame alignment ---
    df1 = pd.DataFrame({"A": [1, 2, 3], "B": [4, 5, 6]}, index=["a", "b", "c"])
    df2 = pd.DataFrame({"A": [7, 8, 9], "C": [10, 11, 12]}, index=["b", "c", "d"])
    a1, a2 = df1.align(df2, join="outer")
    to_json_fixture({
        "left": dataframe_to_dict(a1),
        "right": dataframe_to_dict(a2)
    }, "dataframe_align_outer")

    # --- DataFrame reindex ---
    df = pd.DataFrame({"A": [1, 2], "B": [3, 4]}, index=["x", "y"])
    r = df.reindex(index=["x", "z"], columns=["A", "B", "C"])
    to_json_fixture({
        "result": dataframe_to_dict(r)
    }, "dataframe_reindex")

if __name__ == "__main__":
    main()
