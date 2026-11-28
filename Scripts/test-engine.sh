#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
mkdir -p build
SDK="$(xcrun --sdk macosx --show-sdk-path)"
swiftc -sdk "$SDK" \
  Sources/SCRATCHLIVE/TrackingScratchEngine.swift \
  Tests/EngineSmoke/main.swift \
  -o build/scratchlive-engine-smoke
./build/scratchlive-engine-smoke
