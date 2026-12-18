#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Stanford University and the project authors (see CONTRIBUTORS.md)
# SPDX-License-Identifier: MIT
set -euo pipefail
cd "$(dirname "$0")/../.."
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
sources="$work/Sources/SpeziLLM"
mkdir -p "$sources" "$work/Tests/SpeziLLMTests"
cp Sources/SpeziLLM/{Models/LLMContext,Helpers/LLMContext+Append}.swift "$sources"
entity=Sources/SpeziLLM/Models/LLMContextEntity.swift
if [[ "$(uname -s)" == Linux ]]; then
    # Only the trailing image extension requires UIKit or AppKit.
    grep -q '^extension LLMContextEntity {' "$entity"
    sed '/^extension LLMContextEntity {/,$d' "$entity" > "$sources/LLMContextEntity.swift"
else
    cp "$entity" "$sources"
fi
cp Tests/SpeziLLMTests/AssistantStreamingTests.swift "$work/Tests/SpeziLLMTests/"
cat > "$work/Package.swift" <<'SWIFT'
// swift-tools-version:6.0
import PackageDescription
let package = Package(name: "Streaming", platforms: [.macOS(.v14)], targets: [
    .target(name: "SpeziLLM"),
    .testTarget(name: "SpeziLLMTests", dependencies: ["SpeziLLM"])
])
SWIFT
swiftc --version >&2
swift test --package-path "$work" >&2
swiftc -O -whole-module-optimization -swift-version 6 -package-name Streaming \
    -module-cache-path "$work/cache" "$sources"/*.swift Benchmarks/Streaming/Benchmark.swift -o "$work/benchmark"
"$work/benchmark"
