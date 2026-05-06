#!/usr/bin/env python3
"""Generate parity test fixtures for CSV/JSON I/O behavior."""
import json
import pandas as pd
import numpy as np
import io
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

    # Basic CSV
    csv_data = "a,b,c\n1,2,3\n4,5,6\n7,8,9"
    df = pd.read_csv(io.StringIO(csv_data))
    to_json_fixture({
        "basic_csv": dataframe_to_dict(df)
    }, "io_csv_basic")

    # CSV with missing values
    csv_data = "a,b,c\n1,2,3\n4,,6\n7,8,"
    df = pd.read_csv(io.StringIO(csv_data))
    to_json_fixture({
        "csv_missing": dataframe_to_dict(df)
    }, "io_csv_missing")

    # CSV with quoted fields
    csv_data = 'a,b,c\n"hello, world",2,3\n"she said ""hi""",5,6'
    df = pd.read_csv(io.StringIO(csv_data))
    to_json_fixture({
        "csv_quoted": dataframe_to_dict(df)
    }, "io_csv_quoted")

    # CSV without header
    csv_data = "1,2,3\n4,5,6\n7,8,9"
    df = pd.read_csv(io.StringIO(csv_data), header=None, names=["x", "y", "z"])
    to_json_fixture({
        "csv_no_header": dataframe_to_dict(df)
    }, "io_csv_no_header")

    # JSON basic
    json_data = '[{"a": 1, "b": 2}, {"a": 3, "b": 4}, {"a": 5, "b": 6}]'
    df = pd.read_json(io.StringIO(json_data))
    to_json_fixture({
        "json_basic": dataframe_to_dict(df)
    }, "io_json_basic")

    # JSON with nulls
    json_data = '[{"a": 1, "b": null}, {"a": null, "b": 4}, {"a": 5, "b": null}]'
    df = pd.read_json(io.StringIO(json_data))
    to_json_fixture({
        "json_nulls": dataframe_to_dict(df)
    }, "io_json_nulls")

    # JSON with missing keys
    json_data = '[{"a": 1, "b": 2}, {"a": 3, "c": 4}, {"a": 5, "b": 6}]'
    df = pd.read_json(io.StringIO(json_data))
    to_json_fixture({
        "json_missing_keys": dataframe_to_dict(df)
    }, "io_json_missing_keys")

    # Type preservation
    csv_data = "int_col,float_col,str_col,bool_col\n1,1.5,hello,true\n2,2.5,world,false\n3,3.6,test,true"
    df = pd.read_csv(io.StringIO(csv_data))
    to_json_fixture({
        "csv_typed": dataframe_to_dict(df),
        "dtypes": {col: str(df[col].dtype) for col in df.columns}
    }, "io_csv_typed")

if __name__ == "__main__":
    main()
