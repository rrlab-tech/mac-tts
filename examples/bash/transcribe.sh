#!/bin/bash
# stt_pipe Bash example
#
# Usage:
#   bash transcribe.sh --lang zh-CN < audio.pcm
#   bash transcribe.sh --mic --lang en-US
#   bash transcribe.sh --file recording.mp3

set -e

# Locate stt_pipe
if [ -n "$STT_PIPE" ]; then
    PIPE="$STT_PIPE"
elif [ -f "$(dirname "$0")/../../stt_pipe" ]; then
    PIPE="$(cd "$(dirname "$0")/../.." && pwd)/stt_pipe"
else
    PIPE="stt_pipe"
fi

LANG="en-US"
MIC=false
FILE=""

while [ $# -gt 0 ]; do
    case "$1" in
        --lang) LANG="$2"; shift 2 ;;
        --mic) MIC=true; shift ;;
        --file|-f) FILE="$2"; shift 2 ;;
        -h|--help)
            echo "Usage: bash transcribe.sh [options]"
            echo "Options:"
            echo "  --lang LANG   Language locale (default: en-US)"
            echo "  --mic         Use microphone"
            echo "  --file FILE   Audio file (any format)"
            exit 0
            ;;
        *) echo "Unknown: $1"; exit 1 ;;
    esac
done

if $MIC; then
    "$PIPE" --mic --lang "$LANG"
elif [ -n "$FILE" ]; then
    ffmpeg -i "$FILE" -f s16le -ar 16000 -ac 1 pipe:1 2>/dev/null | "$PIPE" --lang "$LANG"
elif [ ! -t 0 ]; then
    "$PIPE" --lang "$LANG"
else
    echo "Error: no input. Use --file, --mic, or pipe audio to stdin." >&2
    exit 1
fi
