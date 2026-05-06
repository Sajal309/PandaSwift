#!/usr/bin/env python3
import argparse
import json
import subprocess
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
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


def run_command(command):
    process = subprocess.run(
        command,
        cwd=ROOT,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    if process.returncode != 0:
        sys.stderr.write(process.stderr)
        sys.stderr.write(process.stdout)
        raise SystemExit(process.returncode)
    return process.stdout


def parse_json_lines(output):
    rows = []
    for line in output.splitlines():
        line = line.strip()
        if not line or not line.startswith("{"):
            continue
        rows.append(json.loads(line))
    return rows


def format_seconds(value):
    if value < 0.001:
        return f"{value * 1_000_000:.0f} us"
    if value < 1:
        return f"{value * 1_000:.2f} ms"
    return f"{value:.3f} s"


def checksum_note(swift_checksum, pandas_checksum):
    scale = max(abs(swift_checksum), abs(pandas_checksum), 1.0)
    if abs(swift_checksum - pandas_checksum) / scale < 1e-9:
        return "ok"
    return "diff"


def print_table(swift_rows, pandas_rows):
    swift_by_case = {row["case"]: row for row in swift_rows}
    pandas_by_case = {row["case"]: row for row in pandas_rows}
    print("| case | PandaSwift median | pandas median | pandas / Swift | checksum |")
    print("|---|---:|---:|---:|---|")
    for case in ALL_CASES:
        swift = swift_by_case.get(case)
        pandas = pandas_by_case.get(case)
        if not swift or not pandas:
            continue
        ratio = pandas["median_seconds"] / swift["median_seconds"] if swift["median_seconds"] else float("inf")
        print(
            f"| {case} | {format_seconds(swift['median_seconds'])} | "
            f"{format_seconds(pandas['median_seconds'])} | {ratio:.2f}x | "
            f"{checksum_note(swift['checksum'], pandas['checksum'])} |"
        )


def parse_args():
    parser = argparse.ArgumentParser(description="Run PandaSwift and pandas performance benchmarks side by side.")
    parser.add_argument("--rows", type=int, default=100_000)
    parser.add_argument("--groups", type=int, default=100)
    parser.add_argument("--iterations", type=int, default=5)
    parser.add_argument("--warmups", type=int, default=1)
    parser.add_argument("--cases", default=",".join(ALL_CASES))
    parser.add_argument("--skip-build", action="store_true")
    parser.add_argument("--json-out", default="")
    return parser.parse_args()


def main():
    args = parse_args()
    case_arg = args.cases

    if not args.skip_build:
        print("Building PandaSwiftBenchmarks in release mode...", file=sys.stderr)
        run_command(["swift", "build", "-c", "release", "--product", "PandaSwiftBenchmarks"])

    common = [
        "--rows", str(args.rows),
        "--groups", str(args.groups),
        "--iterations", str(args.iterations),
        "--warmups", str(args.warmups),
        "--cases", case_arg,
    ]

    print("Running PandaSwift benchmarks...", file=sys.stderr)
    swift_output = run_command(["swift", "run", "-c", "release", "PandaSwiftBenchmarks", "--", *common])
    print("Running pandas benchmarks...", file=sys.stderr)
    pandas_output = run_command(["python3", "scripts/bench_pandas.py", *common])

    swift_rows = parse_json_lines(swift_output)
    pandas_rows = parse_json_lines(pandas_output)
    print_table(swift_rows, pandas_rows)

    if args.json_out:
        payload = {"swift": swift_rows, "pandas": pandas_rows}
        Path(args.json_out).write_text(json.dumps(payload, indent=2, sort_keys=True) + "\n")
        print(f"\nWrote JSON results to {args.json_out}")


if __name__ == "__main__":
    main()
