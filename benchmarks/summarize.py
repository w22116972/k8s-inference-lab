#!/usr/bin/env python3
"""Summarize vllm bench serve result JSON files into a Markdown table.

    python3 benchmarks/summarize.py results/raw/20261215-baseline [--price-per-hour 0.80]

Groups files named in<input>-c<concurrency>-r<repeat>.json by (input, concurrency) and reports, for
each group, the median across repeats and the min-max range. With --price-per-hour (USD, one instance,
price source and date belong in the report) it adds a GPU-only cost per million output tokens at that
load. Missing keys are shown as "n/a" rather than guessed, because key names vary by vLLM version.
"""
import argparse
import json
import re
import statistics
import sys
from pathlib import Path

NAME = re.compile(r"in(\d+)-c(\d+)-r(\d+)\.json$")
# (column title, result key, scale)
COLUMNS = [
    ("p50 TTFT ms", "p50_ttft_ms", 1), ("p95 TTFT ms", "p95_ttft_ms", 1),
    ("p50 ITL ms", "p50_itl_ms", 1), ("p95 ITL ms", "p95_itl_ms", 1),
    ("p95 E2E s", "p95_e2el_ms", 0.001),
    ("output tok/s", "output_throughput", 1), ("req/s", "request_throughput", 1),
]


def load(directory: Path):
    groups = {}
    for f in sorted(directory.glob("*.json")):
        m = NAME.search(f.name)
        if not m:
            continue
        key = (int(m.group(1)), int(m.group(2)))
        groups.setdefault(key, []).append(json.loads(f.read_text()))
    return groups


def fmt(values):
    if not values:
        return "n/a"
    med = statistics.median(values)
    if len(values) == 1:
        return f"{med:.1f}"
    return f"{med:.1f} ({min(values):.1f}–{max(values):.1f})"


def errors(run):
    if "failed" in run:
        return int(run["failed"])
    if "num_prompts" in run and "completed" in run:
        return int(run["num_prompts"]) - int(run["completed"])
    return None


def cost_per_million(price_per_hour, output_tok_s):
    if not output_tok_s:
        return None
    return price_per_hour / (output_tok_s * 3600) * 1e6


def summarize(groups, price=None):
    head = ["input", "concurrency", "runs"] + [c[0] for c in COLUMNS] + ["errors"]
    if price is not None:
        head.append("USD / 1M out tok (GPU-only)")
    lines = ["| " + " | ".join(head) + " |", "|" + "---|" * len(head)]
    for (inp, conc), runs in sorted(groups.items()):
        row = [str(inp), str(conc), str(len(runs))]
        for _, key, scale in COLUMNS:
            row.append(fmt([r[key] * scale for r in runs if isinstance(r.get(key), (int, float))]))
        errs = [e for e in (errors(r) for r in runs) if e is not None]
        row.append(str(max(errs)) if errs else "n/a")
        if price is not None:
            row.append(fmt([c for c in (cost_per_million(price, r.get("output_throughput")) for r in runs) if c]))
        lines.append("| " + " | ".join(row) + " |")
    return "\n".join(lines)


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("directory", type=Path)
    ap.add_argument("--price-per-hour", type=float, default=None, help="USD per instance-hour (state source and date in the report)")
    args = ap.parse_args(argv)
    groups = load(args.directory)
    if not groups:
        print(f"no in<N>-c<N>-r<N>.json files in {args.directory}", file=sys.stderr)
        return 1
    print(summarize(groups, args.price_per_hour))
    print("\nMedian across repeats, (min–max) in brackets. Compare configurations only at equal workload and within the SLO.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
