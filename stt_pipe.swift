// stt_pipe.swift — macOS SFSpeechRecognizer pipe transcription
// Build: swiftc -o stt_pipe stt_pipe.swift -framework Speech -framework AVFoundation
//
// Usage:
//   stt_pipe --lang zh-CN < audio.pcm            pipe mode (stdin → text)
//   stt_pipe --mic --lang en-US                   microphone mode
//
// Input: stdin → raw PCM s16le, 16000Hz, mono
// Output: stdout → recognized text

import Speech
import AVFoundation
import Foundation

let args = CommandLine.arguments

var useMic = false
var lang = "en-US"

var i = 1
while i < args.count {
    switch args[i] {
    case "--mic":
        useMic = true
    case "--lang":
        if i + 1 < args.count { lang = args[i + 1]; i += 1 }
        else { fputs("Error: --lang requires a value\n", stderr); exit(1) }
    case "-h", "--help":
        fputs("Usage: \(args[0]) [--mic] [--lang <locale>]\n", stderr)
        fputs("  --mic         Record from microphone (default: stdin pipe)\n", stderr)
        fputs("  --lang        Language locale (default: en-US)\n", stderr)
        fputs("\nExamples:\n", stderr)
        fputs("  rec -t raw -r 16000 -c 1 -b 16 -e signed - | \(args[0]) --lang zh-CN\n", stderr)
        fputs("  \(args[0]) --mic --lang en-US\n", stderr)
        exit(0)
    default:
        fputs("Unknown option: \(args[i])\n", stderr)
        exit(1)
    }
    i += 1
}

let locale = Locale(identifier: lang)
guard let recognizer = SFSpeechRecognizer(locale: locale) else {
    fputs("Error: speech recognition not available for locale '\(lang)'\n", stderr)
    exit(2)
}

// Request authorization
let semaphore = DispatchSemaphore(value: 0)
var authorized = false
SFSpeechRecognizer.requestAuthorization { status in
    authorized = (status == .authorized)
    semaphore.signal()
}
semaphore.wait()

guard authorized else {
    fputs("Error: speech recognition not authorized. Grant permission in System Settings → Privacy & Security → Speech Recognition.\n", stderr)
    exit(3)
}

let request = SFSpeechAudioBufferRecognitionRequest()
request.shouldReportPartialResults = false

var finalText = ""
var done = false

recognizer.recognitionTask(with: request) { result, error in
    if let result = result, result.isFinal {
        finalText = result.bestTranscription.formattedString
    }
    if error != nil || result?.isFinal == true {
        done = true
    }
}

// Feed audio
if useMic {
    // Microphone mode via AVAudioEngine
    let engine = AVAudioEngine()
    let inputNode = engine.inputNode
    let inputFormat = inputNode.outputFormat(forBus: 0)

    // Install tap to feed recognizer
    inputNode.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { buffer, _ in
        request.append(buffer)
    }

    try! engine.start()
    fputs("Recording… (press Enter to stop)\n", stderr)

    // Wait for Enter key
    _ = readLine()

    engine.stop()
    inputNode.removeTap(onBus: 0)
    request.endAudio()
} else {
    // Pipe mode: read PCM from stdin
    // Expected format: 16kHz, mono, s16le
    fputs("Reading PCM from stdin (16kHz, mono, s16le)…\n", stderr)

    let chunkSize = 6400 // 200ms at 16kHz = 3200 samples = 6400 bytes
    var totalBytes = 0

    while let chunk = try? FileHandle.standardInput.read(upToCount: chunkSize), !chunk.isEmpty {
        totalBytes += chunk.count

        // Convert s16le bytes → AVAudioPCMBuffer
        guard let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(chunk.count / 2)) else {
            break
        }
        buffer.frameLength = buffer.frameCapacity

        // Copy data into buffer
        chunk.withUnsafeBytes { ptr in
            if let base = ptr.baseAddress {
                buffer.int16ChannelData?.pointee.withMemoryRebound(to: UInt8.self, capacity: chunk.count) { dest in
                    dest.update(from: base.assumingMemoryBound(to: UInt8.self), count: chunk.count)
                }
            }
        }

        request.append(buffer)
    }

    request.endAudio()
    fputs("Read \(totalBytes) bytes.\n", stderr)
}

// Wait for recognition to complete
let deadline = Date().addingTimeInterval(30)
while !done && Date() < deadline {
    RunLoop.current.run(mode: .default, before: Date().addingTimeInterval(0.1))
}

if finalText.isEmpty {
    fputs("Warning: no speech recognized\n", stderr)
    exit(4)
}

fputs("OK\n", stderr)
print(finalText)
