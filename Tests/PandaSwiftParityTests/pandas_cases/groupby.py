#!/usr/bin/env python3
"""Generate parity test fixtures for groupby behavior."""
import json
import pandas as pd
import numpy as np
import sys
import os

OUTPUT_DIR = os.path.join(os.path.dirname(__file__), '..', 'expected')

def ensure_dir(path):
    os.makedirs(path, exist_ok=True)

import math
def clean_nan(obj):
    if isinstance(obj, float) and math.isnan(obj): return None
    if isinstance(obj, list): return [clean_nan(x) for x in obj]
    if isinstance(obj, dict): return {k: clean_nan(v) for k, v in obj.items()}
    return obj

def to_json_fixture(obj, name: str):
    path = os.path.join(OUTPUT_DIR, f"{name}.json")
    with open(path, 'w') as f:
        json.dump(clean_nan(obj), f, indent=2)
    print(f"  wrote {name}.json")

def dataframe_to_dict(df):
    if isinstance(df, pd.DataFrame):
        return {
            "columns": [str(c) for c in df.columns],
            "index": [str(i) for i in df.index],
            "data": {str(col): df[col].tolist() for col in df.columns},
            "dtypes": {str(col): str(df[col].dtype) for col in df.columns}
        }

def main():
    ensure_dir(OUTPUT_DIR)

    df = pd.DataFrame({
        "group": ["a", "a", "b", "b", "a"],
        "val1": [1, 2, 3, 4, 5],
        "val2": [10, 20, 30, 40, 50]
    })

    # sum
    g_sum = df.groupby("group").sum().reset_index()
    to_json_fixture({"sum": dataframe_to_dict(g_sum)}, "groupby_sum")

    # mean
    g_mean = df.groupby("group").mean().reset_index()
    to_json_fixture({"mean": dataframe_to_dict(g_mean)}, "groupby_mean")

    # count
    g_count = df.groupby("group").count().reset_index()
    to_json_fixture({"count": dataframe_to_dict(g_count)}, "groupby_count")

    # size
    g_size = df.groupby("group").size().reset_index(name="size")
    to_json_fixture({"size": dataframe_to_dict(g_size)}, "groupby_size")

    # min/max
    g_min = df.groupby("group").min().reset_index()
    to_json_fixture({"min": dataframe_to_dict(g_min)}, "groupby_min")

    # groupby with NaN group key
    df_nan = pd.DataFrame({
        "group": ["a", None, "b", None, "a"],
        "val": [1, 2, 3, 4, 5]
    })
    g_nan = df_nan.groupby("group", dropna=True).sum().reset_index()
    to_json_fixture({"dropna_true": dataframe_to_dict(g_nan)}, "groupby_dropna_true")

    # as_index=False
    g_asindex = df.groupby("group", as_index=False).sum()
    to_json_fixture({"as_index_false": dataframe_to_dict(g_asindex)}, "groupby_as_index_false")

if __name__ == "__main__":
    main()
