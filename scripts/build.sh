#!/bin/bash
# Build and verify tts_pipe
set -e
cd "$(dirname "$0")/.."

echo "Building tts_pipe..."
swiftc -o tts_pipe tts_pipe.swift -framework AVFoundation
echo "  → $(ls -lh tts_pipe | awk '{print $5}')"

# Smoke test
echo "Testing..."
./tts_pipe com.apple.voice.compact.zh-CN.Tingting "test" 0.5 > /dev/null 2>&1
echo "PASS"
