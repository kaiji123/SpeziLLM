# SpeziLLM streaming performance proposals

**Status** — Implemented locally for review against `8f1578f366e4916c7cf26187a9d1de37eb18d852`. Apple validation is pending.

## Proposal 1 — Reduce copying during assistant text streaming

The main-actor helper [LLMContext.append](../../Sources/SpeziLLM/Helpers/LLMContext+Append.swift) constructs a new string from the previous reply and each incoming fragment. Repeated copying can make the total work grow quadratically with reply length. This is a shared Swift operation that can be measured without a model or an external service. Rewriting a server in Rust would leave this operation unchanged.

For an existing plain assistant message, save its ID and date, remove the last value, append to its text and immediately put the updated message back. This gives Swift a chance to reuse uniquely owned string storage. The synchronous operation has no suspension point. Other copies stay valid under Swift copy-on-write semantics. Overwrite replaces the text. A different role or an assistant tool call starts a new message.

The public API, immutable message fields and per-fragment visibility stay intact. There is no batching delay. [Four tests](../../Tests/SpeziLLMTests/AssistantStreamingTests.swift) check Unicode prefixes, completion, identity, timestamps, snapshot isolation, overwrite, role boundaries and long replies.

### Local evidence

Median time to assemble and complete one reply in milliseconds, Swift 6.0.3 on x86_64 Linux. The ratio divides the original time by the candidate time. Values below one indicate a slowdown.

| Previous message | Fragments | Original (ms) | Candidate (ms) | Original / candidate |
|---|---:|---:|---:|---:|
| unique | 512 | 0.0616 | 0.0340 | 1.81x |
| unique | 4096 | 0.9175 | 0.2850 | 3.22x |
| unique | 16384 | 13.3621 | 1.1767 | 11.36x |
| retained | 512 | 0.0668 | 0.0711 | 0.94x |
| retained | 4096 | 1.0136 | 1.0635 | 0.95x |
| retained | 16384 | 13.6413 | 13.5142 | 1.01x |

In the unique case no observer holds the previous message. At 16,384 fragments the helper saved about 12.19 ms **across the entire reply**. In the retained case the harness holds the previous message through every append. That prevents storage reuse. The two shorter retained cases took about 6% and 5% longer in this run. The longest was essentially unchanged. These measurements do not establish which case dominates in SwiftUI.

### Decision before merging

1. Run the full package tests on Apple platforms. Replay the same synthetic stream on the same phone with release builds of the base and candidate. Include normal chat, cancellation, overwrite and a tool-call transition. Compare visible output and final transcripts.
2. Use Instruments Time Profiler and Allocations to compare main-thread CPU time, allocated bytes and peak live memory. Check frame hitches and time to first visible text. Repeat with a view holding the previous message and with a long chat history.
3. Proceed if the app shows repeatable savings without worse responsiveness or correctness. If retained snapshots dominate and measurements show no benefit, restore the original helper and keep the tests. Investigate view updates separately before changing publication frequency.

No end-to-end speedup, lower peak memory, leak prevention or faster model inference has been demonstrated.

## Proposal 2 — Keep a reproducible streaming comparison in CI

Run the [workflow](../../.github/workflows/streaming-performance.yml) on macOS 15 for the feature branch, relevant pull requests and manual dispatch once available on the default branch. It uses read-only repository access. No model credentials, patient data, prompts or network model calls are needed. Only synthetic timings and sample metadata go into the 14-day CSV artifact.

### Reproduce from the repository root

Use Bash, Swift 6 with Swift Testing and Python 3. No third-party packages are required.

```bash
Benchmarks/Streaming/run.sh > samples.csv
python3 Benchmarks/Streaming/summary.py < samples.csv
```

The [runner](run.sh) tests a temporary package with the context types and append helper. macOS uses the original files. Linux omits the trailing Apple image extensions from a temporary copy. The runner compiles the [benchmark](Benchmark.swift) with `-O -whole-module-optimization`. It compares the frozen base logic and candidate in one binary, with prebuilt four-byte fragments, one warm-up pair and 31 measured pairs per case. Execution order alternates. Each timed loop includes completion. Byte equality, message count, role and completion checks run outside the timer.

The [summary](summary.py) checks for 372 valid measurements, including complete trial sets and positive durations. The provisional check requires at least 20% lower median time for the longest unique case. This compares with the frozen implementation and can miss regressions relative to a faster recent build. Other cases remain visible for review. Missing data, duplicated trials and an artificially slow candidate were each verified to fail locally.

### Adoption criteria

Run the workflow several times on macOS and check the spread before making it a required status check. Review both ownership scenarios and keep the reference fixed during evaluation. If the runner is noisy, keep correctness checks mandatory and publish timings for review until a stable threshold is established. If the original helper is restored, retire the improvement threshold at the same time.
