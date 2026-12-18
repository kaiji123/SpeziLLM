#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")"
root="${1:?Pass the absolute path to a SpeziLLM checkout}"
build="$(mktemp -d)"
trap 'rm -rf "$build"' EXIT
# Compile only the upstream protocol, without downloading provider dependencies.
swiftc -swift-version 6 -module-cache-path "$build/cache" -emit-module -emit-library -static \
  -module-name SpeziLLMOpenAI "$root/Sources/SpeziLLMOpenAI/FunctionCalling/LLMFunction.swift" \
  -o "$build/libSpeziLLMOpenAI.a"
swiftc -swift-version 6 -module-cache-path "$build/cache" -I "$build" -L "$build" \
  -lSpeziLLMOpenAI ShareReview.swift OfflineChecks.swift -o "$build/check"
"$build/check"
