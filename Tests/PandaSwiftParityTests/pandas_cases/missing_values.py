#!/usr/bin/env python3
"""Generate parity test fixtures for missing value behavior."""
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

    # --- Nullable integer ---
    s = pd.Series([1, None, 3], dtype="Int64")
    to_json_fixture({
        "values": s.tolist(),
        "isna": s.isna().tolist(),
        "notna": s.notna().tolist(),
        "dtype": str(s.dtype)
    }, "missing_nullable_int")

    # --- Float with NaN ---
    s = pd.Series([1.5, np.nan, 3.2, np.nan, 5.0])
    to_json_fixture({
        "values": s.tolist(),
        "isna": s.isna().tolist(),
        "fillna_0": s.fillna(0).tolist(),
        "dropna": s.dropna().tolist(),
        "dropna_index": list(s.dropna().index)
    }, "missing_float_nan")

    # --- String with empty vs None ---
    s = pd.Series(["hello", "", None, "world", " "], dtype=str)
    to_json_fixture({
        "values": s.tolist(),
        "isna": s.isna().tolist()
    }, "missing_string_null")

    # --- Bool with None ---
    s = pd.Series([True, None, False, None], dtype="boolean")
    to_json_fixture({
        "values": s.tolist(),
        "isna": s.isna().tolist(),
        "dtype": str(s.dtype)
    }, "missing_nullable_bool")

    # --- DataFrame isna/notna ---
    df = pd.DataFrame({
        "A": [1, None, 3],
        "B": [np.nan, "x", None],
        "C": [True, False, None]
    })
    to_json_fixture({
        "isna": dataframe_to_dict(df.isna()),
        "notna": dataframe_to_dict(df.notna())
    }, "missing_dataframe_isna")

    # --- DataFrame fillna ---
    df = pd.DataFrame({
        "A": [1, None, 3],
        "B": [4.0, np.nan, 6.0]
    })
    to_json_fixture({
        "filled": dataframe_to_dict(df.fillna(0))
    }, "missing_dataframe_fillna")

    # --- DataFrame dropna ---
    df = pd.DataFrame({
        "A": [1, None, 3, 4],
        "B": [5, 6, None, 8]
    })
    to_json_fixture({
        "dropped": dataframe_to_dict(df.dropna())
    }, "missing_dataframe_dropna")

if __name__ == "__main__":
    main()
