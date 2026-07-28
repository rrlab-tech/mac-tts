#!/bin/bash
# tts_pipe Bash example
#
# Usage:
#   bash speak.sh "Hello world"
#   bash speak.sh --voice com.apple.voice.premium.zh-CN.Han "Hello"
#   bash speak.sh --output out.pcm "Hello"

set -e

# Locate tts_pipe binary
if [ -n "$TTS_PIPE" ]; then
    PIPE="$TTS_PIPE"
elif [ -f "$(dirname "$0")/../../tts_pipe" ]; then
    PIPE="$(cd "$(dirname "$0")/../.." && pwd)/tts_pipe"
else
    PIPE="tts_pipe"
fi

VOICE="com.apple.voice.premium.zh-CN.Yun"
RATE="0.5"
OUTPUT=""
TEXT=""
MODE="stdin"

while [ $# -gt 0 ]; do
    case "$1" in
        --voice) VOICE="$2"; shift 2 ;;
        --rate)  RATE="$2";  shift 2 ;;
        --output|-o) OUTPUT="$2"; shift 2 ;;
        -h|--help)
            echo "Usage: bash speak.sh [options] [text]"
            echo "Options:"
            echo "  --voice ID    Voice identifier (default: Yun)"
            echo "  --rate RATE   Speech rate 0.0-1.0 (default: 0.5)"
            echo "  --output FILE Output WAV file"
            exit 0
            ;;
        *) TEXT="$1"; MODE="single"; shift ;;
    esac
done

# Read from stdin if no text argument
if [ -z "$TEXT" ]; then
    if [ ! -t 0 ]; then
        TEXT=$(cat)
    else
        echo "Error: no input text" >&2
        exit 1
    fi
fi

if [ "$MODE" = "single" ]; then
    if [ -n "$OUTPUT" ]; then
        "$PIPE" "$VOICE" "$TEXT" "$RATE" > "$OUTPUT" 2>/dev/null
        echo "Output: $OUTPUT" >&2
    else
        # Play directly
        "$PIPE" "$VOICE" "$TEXT" "$RATE" 2>/dev/null | ffplay -f s16be -ar 22050 -ac 1 -nodisp -autoexit -loglevel quiet pipe:0 -
    fi
else
    echo "$TEXT" | "$PIPE" --stdin "$VOICE" "$RATE" 2>/dev/null > "${OUTPUT:-/dev/stdout}"
fi
