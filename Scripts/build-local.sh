#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
mkdir -p build

swiftc \
  -sdk "$SDK_PATH" \
  -target x86_64-apple-macosx13.0 \
  -framework Foundation \
  -framework CoreFoundation \
  -framework CoreMIDI \
  Sources/SCRATCHLIVE/MIDIEventClassifier.swift \
  Sources/SCRATCHLIVE/TrackingScratchEngine.swift \
  Sources/SCRATCHLIVE/MIDIController.swift \
  Sources/SCRATCHLIVE/main.swift \
  -o build/scratchlive

echo
echo "Build complete: $ROOT/build/scratchlive"
