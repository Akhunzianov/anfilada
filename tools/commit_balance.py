#!/usr/bin/env python3
"""Report per-author commit and line counts, so an imbalance surfaces early.

The course requires all six members to contribute roughly equally. An imbalance found in
week 4 can be fixed by redistributing work; the same imbalance found in week 13 cannot.
Run this weekly in the clean repo.

Usage:
    python3 tools/commit_balance.py [--since 2026-09-01] [--max-ratio 2.0]

Exits 1 if the busiest author has more than --max-ratio times the commits of the quietest,
which makes it usable as a CI warning gate. Counts are a proxy, not a measure of value —
use them to start a conversation about who needs more to own, not to pad history.
"""

from __future__ import annotations

import argparse
import subprocess
import sys
from collections import defaultdict


def git(*args: str) -> str:
    result = subprocess.run(
        ["git", *args], capture_output=True, text=True, check=False, encoding="utf-8"
    )
    if result.returncode != 0:
        sys.exit(f"git {' '.join(args)} failed:\n{result.stderr.strip()}")
    return result.stdout


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--since", default="", help="e.g. 2026-09-01")
    parser.add_argument(
        "--max-ratio",
        type=float,
        default=0.0,
        help="exit 1 if busiest/quietest commit ratio exceeds this (0 disables)",
    )
    args = parser.parse_args()

    head = subprocess.run(
        ["git", "rev-parse", "--verify", "HEAD"], capture_output=True, text=True, check=False
    )
    if head.returncode != 0:
        print("No commits yet — nothing to balance.")
        return 0

    since = ["--since", args.since] if args.since else []

    commits: dict[str, int] = defaultdict(int)
    for line in git("log", "--pretty=format:%aN", *since).splitlines():
        if line.strip():
            commits[line.strip()] += 1

    if not commits:
        print("No commits found for that range.")
        return 0

    added: dict[str, int] = defaultdict(int)
    removed: dict[str, int] = defaultdict(int)
    author = ""
    for line in git("log", "--numstat", "--pretty=format:@%aN", *since).splitlines():
        if line.startswith("@"):
            author = line[1:].strip()
        elif line.strip() and author:
            parts = line.split("\t")
            if len(parts) == 3 and parts[0].isdigit() and parts[1].isdigit():
                added[author] += int(parts[0])
                removed[author] += int(parts[1])

    total = sum(commits.values())
    width = max(len(a) for a in commits)

    print(f"{'author'.ljust(width)}  commits    share      +lines    -lines")
    print("-" * (width + 40))
    for name, count in sorted(commits.items(), key=lambda kv: -kv[1]):
        share = 100 * count / total
        print(
            f"{name.ljust(width)}  {count:>7}  {share:>5.1f}%  {added[name]:>10}  "
            f"{removed[name]:>8}"
        )
    print("-" * (width + 40))
    print(f"{'total'.ljust(width)}  {total:>7}   100.0%")

    counts = sorted(commits.values())
    ratio = counts[-1] / counts[0] if counts[0] else float("inf")
    print(f"\n{len(commits)} author(s); busiest/quietest commit ratio: {ratio:.2f}")

    if len(commits) < 6:
        print(
            f"warning: only {len(commits)} author(s) have committed. The course expects "
            "six contributors."
        )

    if args.max_ratio and ratio > args.max_ratio:
        print(f"\nFAIL: ratio {ratio:.2f} exceeds the allowed {args.max_ratio}.")
        print("Rebalance the work — do not pad commit history.")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
