#!/usr/bin/env python3
"""stt_pipe Python usage example.

Usage:
    python3 transcribe.py --lang zh-CN < audio.pcm
    python3 transcribe.py --mic --lang en-US
    python3 transcribe.py --file recording.wav --lang zh-CN
"""

import argparse
import subprocess
import sys
import os


def find_stt_pipe():
    """Locate the stt_pipe binary."""
    if 'STT_PIPE' in os.environ:
        return os.environ['STT_PIPE']
    local = os.path.join(os.path.dirname(__file__), '..', '..', 'stt_pipe')
    if os.path.exists(local):
        return os.path.abspath(local)
    return 'stt_pipe'


def transcribe(audio_bytes: bytes | None, lang: str, mic: bool) -> str:
    """Transcribe audio, return text."""
    cmd = [find_stt_pipe(), '--lang', lang]
    if mic:
        cmd.append('--mic')
        proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        text, stderr = proc.communicate()
    else:
        proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        text, stderr = proc.communicate(input=audio_bytes)

    if proc.returncode != 0:
        print(stderr.decode(), file=sys.stderr)
        sys.exit(1)
    return text.decode().strip()


def main():
    parser = argparse.ArgumentParser(description='stt_pipe Python example')
    parser.add_argument('--lang', default='en-US', help='Language locale')
    parser.add_argument('--mic', action='store_true', help='Use microphone')
    parser.add_argument('--file', '-f', help='Audio file (any format ffmpeg supports)')
    args = parser.parse_args()

    if args.mic:
        text = transcribe(None, args.lang, mic=True)
        print(text)
    elif args.file:
        # Convert with ffmpeg → pipe to stt_pipe
        ffmpeg = subprocess.Popen(
            ['ffmpeg', '-i', args.file, '-f', 's16le', '-ar', '16000', '-ac', '1', 'pipe:1'],
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL
        )
        audio = ffmpeg.stdout.read()
        text = transcribe(audio, args.lang, mic=False)
        print(text)
    elif not sys.stdin.isatty():
        audio = sys.stdin.buffer.read()
        text = transcribe(audio, args.lang, mic=False)
        print(text)
    else:
        parser.print_help()
        sys.exit(1)


if __name__ == '__main__':
    main()
