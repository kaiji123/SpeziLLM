# SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
# SPDX-License-Identifier: MIT
"""Validate paired trials and compare median elapsed times on one runner."""
import csv
import statistics
import sys

samples = {}
for row in csv.DictReader(sys.stdin):
    key = (row["scenario"], int(row["fragments"]), row["implementation"])
    trial = int(row["trial"])
    value = int(row["elapsed_ns"])
    group = samples.setdefault(key, {})
    if trial in group or value <= 0 or int(row["bytes"]) != key[1] * 4:
        sys.exit(f"Invalid sample {key}, trial {trial}")
    group[trial] = value

print("| Previous message | Fragments | Original (ms) | Candidate (ms) | Original / candidate |")
print("|---|---:|---:|---:|---:|")
slow = False
for scenario in ("unique", "retained"):
    for size in (512, 4096, 16384):
        medians = []
        for name in ("reference", "candidate"):
            group = samples.pop((scenario, size, name), {})
            if set(group) != set(range(1, 32)):
                sys.exit(f"Missing or extra trials for {scenario} {size} {name}")
            medians.append(statistics.median(group.values()) / 1e6)
        old, new = medians
        print(f"| {scenario} | {size} | {old:.4f} | {new:.4f} | {old/new:.2f}x |")
        if scenario == "unique" and size == 16384 and new > old * 0.80:
            slow = True
if samples:
    sys.exit("Unexpected samples")
if slow:
    sys.exit("Long unshared stream missed the provisional 20% time reduction target")
