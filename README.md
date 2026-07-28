# macOS Voice Toolkit — Pipe-based TTS + STT

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Platform: macOS](https://img.shields.io/badge/platform-macOS-lightgrey)]()

Turn every built-in Mac voice into a Unix pipe filter. **Zero disk I/O. Zero GPU. Pure CPU inference.**

```
echo "Hello" | tts_pipe com.apple.voice.premium.en-US.Samantha 0.5 > out.pcm
echo "你好" | tts_pipe com.apple.voice.premium.zh-CN.Yun 0.5 | ffplay -f s16be -ar 22050 -ac 1 pipe:0 -

rec -t raw -r 16000 -c 1 -b 16 -e signed - | stt_pipe --lang zh-CN
```

## `tts_pipe` — Text to Speech

### Why not `say`?

`say` writes AIFF **files** (must seek, so pipes are impossible). `tts_pipe` calls `AVSpeechSynthesizer.write(toBuffer:)` to get PCM buffers directly in memory — a true Unix filter.

### vs. Other Local TTS

Mac Premium voices (Yun, Han, Samantha, Kyoko, etc.) come from Apple's decades of speech synthesis R&D. **Quality surpasses most open-source local TTS solutions**. No GPU needed — pure CPU inference delivers natural, fluid speech.

### Quick Start

```bash
make build-tts

# Play
./tts_pipe com.apple.voice.premium.zh-CN.Yun "Hello" 0.5 | ffplay -f s16be -ar 22050 -ac 1 pipe:0 -

# Install
sudo make install
```

### Usage

```bash
# Single sentence
tts_pipe <voice-identifier> <text> [rate]

# Stream mode (stdin, one sentence per line)
tts_pipe --stdin <voice-identifier> [rate]
```

### Recommended Voices

**Chinese**: Yun ★ Yue ★ Han ★ Lili ★ Lilian ★ Tingting
**English**: Samantha ★ Alex ★ Ava ★
**Japanese**: Kyoko ★

★ = Premium (download in System Settings → Accessibility → Spoken Content)

List all installed:
```bash
swift -e 'import AVFoundation; AVSpeechSynthesisVoice.speechVoices().forEach { print($0.identifier, "|", $0.name, "|", $0.language) }'
```

### Output Format

Sample rate 22050 Hz · 16-bit signed integer · mono · Big Endian

### Usage from other languages

Python: `subprocess.Popen(['tts_pipe', '--stdin', voice, rate], stdin=..., stdout=...)`
Node: `spawn('tts_pipe', ['--stdin', voice, rate])`

Full examples in `examples/`.

---

## `stt_pipe` — Speech to Text

### Why not use cloud APIs?

`stt_pipe` uses Apple's on-device `SFSpeechRecognizer`. **All processing is local — no network, no API keys, no per-minute billing.** On Apple Silicon, recognition runs on the Neural Engine.

### Quick Start

```bash
make build-stt

# Pipe audio from a file
sox input.wav -t raw -r 16000 -c 1 -b 16 -e signed - | ./stt_pipe --lang zh-CN

# Record from microphone
./stt_pipe --mic --lang en-US

# With ffmpeg (any format)
ffmpeg -i recording.mp3 -f s16le -ar 16000 -ac 1 pipe:1 | ./stt_pipe --lang zh-CN

# Install
sudo make install
```

### Usage

```bash
# Pipe mode (stdin → raw PCM)
stt_pipe --lang <locale> < audio.pcm

# Microphone mode
stt_pipe --mic --lang <locale>
```

| Parameter | Description |
|-----------|-------------|
| `--lang` | Language locale (default: `en-US`). e.g. `zh-CN`, `ja-JP`, `de-DE` |
| `--mic` | Record from microphone instead of stdin |

### Supported Languages

60+ locales. Common ones:

| Locale | Language |
|--------|----------|
| `en-US` | English (US) |
| `zh-CN` | Chinese (Simplified) |
| `ja-JP` | Japanese |
| `ko-KR` | Korean |
| `de-DE` | German |
| `fr-FR` | French |
| `es-ES` | Spanish |

For the full list:
```bash
swift -e 'import Speech; SFSpeechRecognizer.supportedLocales().forEach { print($0.identifier) }' | sort
```

### Audio Format (Pipe Mode)

Sample rate 16000 Hz · 16-bit signed integer · mono · **Little Endian**

Convert anything to this format with ffmpeg:
```bash
ffmpeg -i input.mp3 -f s16le -ar 16000 -ac 1 pipe:1 | stt_pipe --lang en-US
```

---

## End-to-End: TTS → STT

Just for fun — synthesize with one voice and transcribe with another:

```bash
tts_pipe com.apple.voice.premium.zh-CN.Yun "你好世界" 0.5 2>/dev/null \
  | ffmpeg -f s16be -ar 22050 -ac 1 -i pipe:0 -f s16le -ar 16000 -ac 1 pipe:1 2>/dev/null \
  | stt_pipe --lang zh-CN 2>/dev/null
# → 你好世界
```

---

## Install

```bash
git clone https://github.com/rrlab-tech/mac-tts.git
cd mac-tts
make build
sudo make install
```

This installs both `tts_pipe` and `stt_pipe` to `/usr/local/bin/`.

---

## rrtts: Dart CLI Example

A higher-level Dart CLI that wraps `tts_pipe` with sentence splitting and WAV output:

```bash
cd rrtts && dart pub get
dart run bin/rrtts.dart -f README.md --voice=Yun
```

---

## License

MIT.

## Multi-Role Audiobook Dubbing (Juhoushu)

`mac-tts` provides the **system-level TTS pipe** for macOS. But the real magic happens one layer up — in the [Juhoushu](https://github.com/rrlab-tech/juhoushu) (剧后书) app, which adds **AI-powered multi-role dubbing**:

### How It Works

1. **DeepSeek reads the novel** — first 1–3 chapters for character detection, then each chapter for sentence-level annotation
2. **Voice assignment** — DeepSeek matches characters to voices from a **multi-engine voice pool**:
   - **Qwen3-TTS-Flash**: 41 voices covering female/male/elderly/children/dialect
   - **火山引擎** (Volcano Engine): 弯弯小何, 阿彬, 爽快思思, 温暖阿虎
   - **科大讯飞** (iFlytek): 小燕, 小露, 许久, 小婧
   - **MiniMax**: 新闻女声, 沉稳高管, Expressive Narrator
   - **腾讯云** (Tencent): 智菊, 智斌, 智瑜, 智云, 智希
   - **Mac 系统音色** (macOS Premium): Yun, 月, 莉莉, 黎潋, 瀚, 盼盼(四川话)
   - 用户可自行扩展更多引擎和音色——任何注册到 APP 的音色都可以参与配音
3. **Per-sentence voice routing** — output: `[{voice_id, text, emotion}]` — every line gets the right voice with the right emotion
4. **Multi-engine TTS renders** — each segment synthesized by its assigned engine, streamed or cached

### Architecture

```
小说文本 → DeepSeek (角色识别 + 音色分配) → DubAnnotation JSON
                                                  ↓
                              [{voice: "Vincent", text: "放肆！", emotion: "愤怒"},
                               {voice: "Serena",  text: "他转身离开..."}]
                                                  ↓
                              多引擎 TTS 池 → 音频流
                              ├── Qwen3-TTS-Flash (41 音色)
                              ├── 火山引擎 (4 音色)
                              ├── MiniMax (3 音色)
                              ├── 科大讯飞 (4 音色)
                              ├── 腾讯云 (5 音色)
                              └── Mac 系统音色 (6 音色)
```

**Key insight**: 多角色配音本质是一个**音色分配问题**。只要 APP 注册了足够多的音色（跨引擎不限），DeepSeek 负责任务「谁在说话、该用哪个音色、什么情绪」，背后是哪个 TTS 引擎渲染对配音流程透明。音色越多，角色辨识度越高，不需要人工选角。

### Related Projects

| Project | Role |
|---------|------|
| `mac-tts` | System TTS pipe (Mac Premium voices) |
| [Juhoushu](https://github.com/rrlab-tech/juhoushu) | Full audiobook app with AI dubbing |

---

## Origin

Extracted from [Juhoushu](https://github.com/rrlab-tech/juhoushu) macOS voice modules.
