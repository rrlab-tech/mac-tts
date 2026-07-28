// tts_pipe.swift — macOS AVSpeechSynthesizer PCM pipe synthesis
// Build: swiftc -o tts_pipe tts_pipe.swift -framework AVFoundation
//
// Usage:
//   ./tts_pipe <voice-id> <text> <rate>          single-sentence mode
//   ./tts_pipe --stdin <voice-id> <rate>          stream mode (one sentence per line via stdin)
//
// Output: stdout → raw PCM s16be, 22050Hz, mono

import AVFoundation
import Foundation

let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("Usage: \(args[0]) <voice-id> <text> [rate]\n", stderr)
    fputs("       \(args[0]) --stdin <voice-id> [rate]\n", stderr)
    exit(1)
}

let stdinMode = args[1] == "--stdin"
let voiceId: String
let text: String
let rate: Float

if stdinMode {
    guard args.count >= 3 else {
        fputs("Error: --stdin requires <voice-id> [rate]\n", stderr)
        exit(1)
    }
    voiceId = args[2]
    rate = args.count >= 4 ? max(0.0, min(1.0, Float(args[3]) ?? 0.5)) : 0.5
    // Read all lines from stdin
    let allLines = AnyIterator { readLine(strippingNewline: true) }
    text = allLines.joined(separator: "\n")
} else {
    voiceId = args[1]
    text = args[2]
    rate = args.count >= 4 ? max(0.0, min(1.0, Float(args[3]) ?? 0.5)) : 0.5
}

guard let voice = AVSpeechSynthesisVoice(identifier: voiceId) else {
    fputs("Error: voice not found: \(voiceId)\n", stderr)
    exit(2)
}

let synth = AVSpeechSynthesizer()

/// Synthesize a single sentence, returns PCM s16be data and frame count
func synthesizeSentence(_ sentence: String) -> (Data, Int)? {
    let trimmed = sentence.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty { return nil }

    let utt = AVSpeechUtterance(string: trimmed)
    utt.voice = voice
    utt.rate = rate

    var pcm = Data()
    var frames = 0
    var done = false

    synth.write(utt) { buf in
        guard let pcmBuf = buf as? AVAudioPCMBuffer,
              let ch = pcmBuf.floatChannelData,
              pcmBuf.frameLength > 0 else {
            done = true
            return
        }
        let n = Int(pcmBuf.frameLength)
        for i in 0..<n {
            let s = max(-1.0, min(1.0, ch[0][i]))
            var be = Int16(s * 32767).bigEndian
            withUnsafeBytes(of: &be) { ptr in
                pcm.append(ptr.bindMemory(to: UInt8.self).baseAddress!, count: 2)
            }
        }
        frames += n
    }

    let deadline = Date().addingTimeInterval(30)
    while !done && Date() < deadline {
        RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.1))
    }

    if pcm.isEmpty {
        fputs("Warning: empty sentence: \(trimmed.prefix(40))\n", stderr)
        return nil
    }

    return (pcm, frames)
}

let sentences: [String]
if stdinMode {
    sentences = text.components(separatedBy: "\n").filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
} else {
    sentences = [text]
}

var totalFrames = 0
var totalBytes = 0
var sentenceCount = 0

for sentence in sentences {
    guard let (pcm, frames) = synthesizeSentence(sentence) else { continue }
    FileHandle.standardOutput.write(pcm)
    totalFrames += frames
    totalBytes += pcm.count
    sentenceCount += 1
}

if sentenceCount == 0 {
    fputs("Error: no audio generated\n", stderr)
    exit(3)
}

fputs("OK: \(sentenceCount) sentences, \(totalFrames) frames, 22050Hz mono, \(totalBytes) bytes\n", stderr)
