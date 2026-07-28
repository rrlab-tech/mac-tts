# mac-tts — macOS Native TTS Pipe Tool

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: macOS](https://img.shields.io/badge/platform-macOS-lightgrey)]()

Turn every built-in Mac voice into a Unix pipe filter. Zero disk I/O. Pipe from any language.

```
echo "Hello" | tts_pipe com.apple.voice.compact.en-US.Samantha 0.5 > out.pcm
echo "你好" | tts_pipe com.apple.voice.premium.zh-CN.Yun 0.5 | ffplay -f s16be -ar 22050 -ac 1 pipe:0 -
```

## Why not `say`?

`say` writes AIFF **files** (must seek, so pipes are impossible). `tts_pipe` calls `AVSpeechSynthesizer.write(toBuffer:)` to get PCM buffers directly in memory — a true Unix filter with zero disk I/O.

## vs. Other Local TTS

Mac Premium voices (Yun, Han, Samantha, Kyoko, etc.) come from Apple's decades of speech synthesis R&D. **Quality surpasses most open-source local TTS solutions**. No GPU needed — pure CPU inference delivers natural, fluid speech. `tts_pipe` lets you use them from any script or code, with zero lines of Swift.

## Quick Start

```bash
# Build
make build

# Play directly
./tts_pipe com.apple.voice.premium.zh-CN.Yun "Hello world" 0.5 | ffplay -f s16be -ar 22050 -ac 1 pipe:0 -

# English voice
./tts_pipe com.apple.voice.premium.en-US.Samantha "Hello world" 0.5 | ffplay -f s16be -ar 22050 -ac 1 pipe:0 -

# Install globally
sudo make install
```

## Usage

```bash
# Single sentence
tts_pipe <voice-identifier> <text> [rate]

# Stream mode (stdin, one sentence per line — for long text)
tts_pipe --stdin <voice-identifier> [rate]
```

| Parameter | Description |
|-----------|-------------|
| `voice-identifier` | AVSpeechSynthesisVoice identifier |
| `text` | Text to synthesize |
| `rate` | Speed 0.0–1.0, default 0.5 |

## Recommended Voices

### Chinese
| Voice | Identifier | Notes |
|-------|-----------|-------|
| **Yun** ★ | `com.apple.voice.premium.zh-CN.Yun` | Female - warm & natural |
| **Yue** ★ | `com.apple.voice.premium.zh-CN.Yue` | Female - clear & soft |
| **Han** ★ | `com.apple.voice.premium.zh-CN.Han` | Male - deep & steady |
| **Lili** ★ | `com.apple.voice.premium.zh-CN.Lili` | Female - sweet |
| **Lilian** ★ | `com.apple.voice.premium.zh-CN.Lilian` | Female - elegant |
| Tingting | `com.apple.voice.compact.zh-CN.Tingting` | Female - built-in default |

### English
| Voice | Identifier | Notes |
|-------|-----------|-------|
| **Samantha** ★ | `com.apple.voice.premium.en-US.Samantha` | Female - classic |
| **Alex** ★ | `com.apple.voice.premium.en-US.Alex` | Male - natural |
| **Ava** ★ | `com.apple.voice.premium.en-US.Ava` | Female - warm |

### Japanese
| Voice | Identifier | Notes |
|-------|-----------|-------|
| **Kyoko** ★ | `com.apple.voice.premium.ja-JP.Kyoko` | Female - standard |

★ = Premium high-quality (download in System Settings → Accessibility → Spoken Content, ~50MB each)

### List all installed voices

```bash
swift -e 'import AVFoundation; AVSpeechSynthesisVoice.speechVoices().forEach { print($0.identifier, "|", $0.name, "|", $0.language) }'
```

## Output Format

```
Sample rate: 22050 Hz    Bit depth: 16-bit signed integer
Channels: mono           Byte order: Big Endian
```

Stdout outputs raw PCM. Post-processing examples:

```bash
# PCM → WAV
ffmpeg -f s16be -ar 22050 -ac 1 -i input.pcm output.wav

# PCM → MP3
tts_pipe com.apple.voice.premium.zh-CN.Yun "Hello" 0.5 | ffmpeg -f s16be -ar 22050 -ac 1 -i pipe:0 -codec:a libmp3lame out.mp3
```

## How It Works

```
Text → AVSpeechSynthesizer.write(toBuffer:)
     → Float32 PCM buffer (in memory)
     → Int16 conversion
     → stdout (pipe)
     → consumed by any language
```

## Language Examples

### Python
```python
import subprocess

p = subprocess.Popen(
    ['tts_pipe', '--stdin', 'com.apple.voice.premium.zh-CN.Yun', '0.5'],
    stdin=subprocess.PIPE, stdout=subprocess.PIPE
)
p.stdin.write(b"Hello\\nWorld\\n")
p.stdin.close()
pcm = p.stdout.read()
```

### Node.js
```javascript
const { spawn } = require('child_process');
const tts = spawn('tts_pipe', ['--stdin', 'com.apple.voice.premium.zh-CN.Yun', '0.5']);
tts.stdin.write('Hello\\n');
tts.stdin.end();
tts.stdout.pipe(fs.createWriteStream('out.pcm'));
```

Full examples in `examples/`.

## rrtts: Dart CLI Example

`rrtts` is a Dart CLI consumer built on top of `tts_pipe`. Compared to raw `tts_pipe`, it adds:
- Smart sentence splitting (Chinese/English punctuation + short sentence merging)
- Automatic WAV header wrapping
- Progress display

```bash
cd rrtts && dart pub get
dart run bin/rrtts.dart -f README.md --voice=Yun
```

## Install

```bash
git clone https://github.com/rrlab/mac-tts.git
cd mac-tts
make build
sudo make install
```

## License

MIT.

## Origin

Extracted from [Juhoushu](https://github.com/rrlab/juhoushu) macOS TTS module.
