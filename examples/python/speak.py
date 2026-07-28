#!/usr/bin/env python3
"""tts_pipe Python usage example.

Usage:
    python3 speak.py "Hello world"
    python3 speak.py --voice com.apple.voice.premium.zh-CN.Han --rate 0.45 "Hello"
    echo "Hello\\nWorld" | python3 speak.py --stdin
"""

import argparse
import subprocess
import sys
import os


def find_tts_pipe():
    """Locate the tts_pipe binary."""
    if 'TTS_PIPE' in os.environ:
        return os.environ['TTS_PIPE']
    local = os.path.join(os.path.dirname(__file__), '..', '..', 'tts_pipe')
    if os.path.exists(local):
        return os.path.abspath(local)
    return 'tts_pipe'


def synthesize(text: str, voice: str, rate: float) -> bytes:
    """Synthesize text, return PCM bytes."""
    proc = subprocess.Popen(
        [find_tts_pipe(), '--stdin', voice, str(rate)],
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    pcm, stderr = proc.communicate(input=text.encode('utf-8'))
    if proc.returncode != 0:
        print(stderr.decode(), file=sys.stderr)
        sys.exit(1)
    return pcm


def main():
    parser = argparse.ArgumentParser(description='tts_pipe Python example')
    parser.add_argument('text', nargs='?', help='Text to synthesize')
    parser.add_argument('--voice', default='com.apple.voice.premium.zh-CN.Yun')
    parser.add_argument('--rate', type=float, default=0.5)
    parser.add_argument('--stdin', action='store_true', help='Read from stdin')
    parser.add_argument('--output', '-o', help='Output WAV file')
    args = parser.parse_args()

    if args.stdin:
        text = sys.stdin.read()
    elif args.text:
        text = args.text
    else:
        parser.print_help()
        sys.exit(1)

    pcm = synthesize(text, args.voice, args.rate)

    if args.output:
        # Simple WAV wrapper
        import struct
        data_size = len(pcm)
        with open(args.output, 'wb') as f:
            f.write(b'RIFF')
            f.write(struct.pack('<I', 36 + data_size))
            f.write(b'WAVE')
            f.write(b'fmt ')
            f.write(struct.pack('<IHHIIHH', 16, 1, 1, 22050, 44100, 2, 16))
            f.write(b'data')
            f.write(struct.pack('<I', data_size))
            # s16be → s16le
            le = bytearray(pcm)
            le[0::2], le[1::2] = le[1::2], le[0::2]
            f.write(le)
        print(f'Output: {args.output} ({data_size} bytes PCM)', file=sys.stderr)
    else:
        sys.stdout.buffer.write(pcm)


if __name__ == '__main__':
    main()
