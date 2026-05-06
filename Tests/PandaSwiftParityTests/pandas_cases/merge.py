#!/usr/bin/env python3
"""Generate parity test fixtures for merge/join behavior."""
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
    return {
        "columns": [str(c) for c in df.columns],
        "index": [str(i) for i in df.index],
        "data": {str(col): df[col].tolist() for col in df.columns},
        "dtypes": {str(col): str(df[col].dtype) for col in df.columns}
    }

def main():
    ensure_dir(OUTPUT_DIR)

    left = pd.DataFrame({
        "key": ["a", "b", "c", "d"],
        "value": [1, 2, 3, 4]
    })
    right = pd.DataFrame({
        "key": ["b", "c", "d", "e"],
        "value": [20, 30, 40, 50]
    })

    # Inner join
    inner = pd.merge(left, right, on="key", how="inner", suffixes=("_left", "_right"))
    to_json_fixture({"inner": dataframe_to_dict(inner)}, "merge_inner")

    # Left join
    left_join = pd.merge(left, right, on="key", how="left", suffixes=("_left", "_right"))
    to_json_fixture({"left": dataframe_to_dict(left_join)}, "merge_left")

    # Right join
    right_join = pd.merge(left, right, on="key", how="right", suffixes=("_left", "_right"))
    to_json_fixture({"right": dataframe_to_dict(right_join)}, "merge_right")

    # Outer join
    outer = pd.merge(left, right, on="key", how="outer", suffixes=("_left", "_right"))
    to_json_fixture({"outer": dataframe_to_dict(outer)}, "merge_outer")

    # Duplicate keys
    left_dup = pd.DataFrame({"key": ["a", "a", "b"], "val": [1, 2, 3]})
    right_dup = pd.DataFrame({"key": ["a", "a", "c"], "val": [10, 20, 30]})
    dup = pd.merge(left_dup, right_dup, on="key", suffixes=("_l", "_r"))
    to_json_fixture({"duplicate_keys": dataframe_to_dict(dup)}, "merge_duplicate_keys")

    # concat rows
    df1 = pd.DataFrame({"A": [1, 2], "B": [3, 4]})
    df2 = pd.DataFrame({"A": [5, 6], "B": [7, 8]})
    concat = pd.concat([df1, df2], axis=0, ignore_index=True)
    to_json_fixture({"concat_rows": dataframe_to_dict(concat)}, "concat_rows")

    # concat rows with different columns
    df3 = pd.DataFrame({"A": [1, 2], "C": [3, 4]})
    concat_mixed = pd.concat([df1, df3], axis=0)
    to_json_fixture({"concat_mixed_cols": dataframe_to_dict(concat_mixed)}, "concat_mixed_cols")

if __name__ == "__main__":
    main()
