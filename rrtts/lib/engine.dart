/// PCM pipe TTS engine.
///
/// Pipeline:
///   tts_pipe --stdin (Swift) ← sentences via stdin
///   → PCM s16be stdout → Dart memory accumulation → WAV/PCM output
///
/// Zero disk I/O — all data flows through subprocess pipes.
library engine;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Engine error
class EngineException implements Exception {
  final String message;
  const EngineException(this.message);
  @override
  String toString() => 'EngineException: $message';
}

/// Audio format constants
class AudioFormat {
  static const sampleRate = 22050;
  static const channels = 1;
  static const bitsPerSample = 16;
  static const bytesPerSample = 2; // s16

  /// Convert PCM byte count to duration (seconds)
  static double bytesToSeconds(int byteCount) =>
      byteCount / (sampleRate * channels * bytesPerSample);
}

/// Synthesis result
class SynthesisResult {
  /// Raw PCM data (s16be, 22050Hz, mono)
  final Uint8List pcmData;

  /// Number of sentences synthesized
  final int sentenceCount;

  const SynthesisResult({required this.pcmData, required this.sentenceCount});

  /// Total duration in seconds
  double get duration => AudioFormat.bytesToSeconds(pcmData.length);

  /// Byte size
  int get size => pcmData.length;
}

/// TTS engine — spawns tts_pipe subprocess for PCM synthesis (stdin streaming mode).
class RrttsEngine {
  final String _ttsPipePath;

  RrttsEngine({String? ttsPipePath})
      : _ttsPipePath = ttsPipePath ?? _findTtsPipe();

  /// Locate the tts_pipe binary
  static String _findTtsPipe() {
    // 1. Environment variable
    final env = Platform.environment['RRTTS_PIPE'];
    if (env != null && File(env).existsSync()) return env;

    // 2. Project-local (dev mode)
    final dev = p.join(p.dirname(p.dirname(p.dirname(Platform.script.toFilePath()))),
        'tts_pipe');
    if (File(dev).existsSync()) return dev;

    // 3. Same directory as the executable
    final sameDir = p.join(p.dirname(Platform.resolvedExecutable), 'tts_pipe');
    if (File(sameDir).existsSync()) return sameDir;

    // 4. PATH
    return 'tts_pipe';
  }

  /// Synthesize multiple sentences (single process, stdin streaming).
  ///
  /// [onProgress] callback: (current sentence index, total)
  Future<SynthesisResult> synthesize({
    required List<String> sentences,
    required String voiceId,
    double rate = 0.5,
    void Function(int current, int total)? onProgress,
  }) async {
    if (sentences.isEmpty) {
      return SynthesisResult(pcmData: Uint8List(0), sentenceCount: 0);
    }

    // Start tts_pipe --stdin
    final process = await Process.start(
      _ttsPipePath,
      ['--stdin', voiceId, rate.toStringAsFixed(2)],
    );

    // Feed sentences via stdin
    for (var i = 0; i < sentences.length; i++) {
      final s = sentences[i].trim();
      if (s.isEmpty) continue;
      onProgress?.call(i + 1, sentences.length);
      process.stdin.writeln(s);
    }
    await process.stdin.close();

    // Collect PCM from stdout
    final bytes = await process.stdout.toList();
    final exitCode = await process.exitCode;

    if (exitCode != 0) {
      final stderr = await process.stderr.transform(const SystemEncoding().decoder).join();
      throw EngineException('tts_pipe exited with code $exitCode: $stderr');
    }

    // Merge byte chunks
    final totalLen = bytes.fold<int>(0, (sum, chunk) => sum + chunk.length);
    final result = Uint8List(totalLen);
    var offset = 0;
    for (final chunk in bytes) {
      result.setRange(offset, offset + chunk.length, chunk);
      offset += chunk.length;
    }

    return SynthesisResult(
      pcmData: result,
      sentenceCount: sentences.where((s) => s.trim().isNotEmpty).length,
    );
  }
}

/// WAV file writer
class WavWriter {
  /// Write PCM s16be data to a WAV file
  static Future<File> write(String path, Uint8List pcmS16be) async {
    final file = File(path);
    final sink = file.openWrite();

    // RIFF header
    final dataSize = pcmS16be.length;
    final riffSize = 36 + dataSize;

    sink.add(_asciiBytes('RIFF'));
    sink.add(_u32le(riffSize));
    sink.add(_asciiBytes('WAVE'));

    // fmt chunk
    sink.add(_asciiBytes('fmt '));
    sink.add(_u32le(16));
    sink.add(_u16le(1)); // PCM
    sink.add(_u16le(AudioFormat.channels));
    sink.add(_u32le(AudioFormat.sampleRate));
    sink.add(_u32le(AudioFormat.sampleRate * AudioFormat.channels * AudioFormat.bytesPerSample));
    sink.add(_u16le(AudioFormat.channels * AudioFormat.bytesPerSample));
    sink.add(_u16le(AudioFormat.bitsPerSample));

    // data chunk
    sink.add(_asciiBytes('data'));
    sink.add(_u32le(dataSize));

    // PCM data (big-endian → little-endian)
    final le = _swapEndian(pcmS16be);
    sink.add(le);

    await sink.close();
    return file;
  }

  static Uint8List _asciiBytes(String s) => Uint8List.fromList(s.codeUnits);
  static Uint8List _u32le(int v) {
    final b = ByteData(4)..setUint32(0, v, Endian.little);
    return b.buffer.asUint8List();
  }

  static Uint8List _u16le(int v) {
    final b = ByteData(2)..setUint16(0, v, Endian.little);
    return b.buffer.asUint8List();
  }

  /// s16be → s16le byte swap
  static Uint8List _swapEndian(Uint8List be) {
    final le = Uint8List(be.length);
    for (var i = 0; i < be.length; i += 2) {
      le[i] = be[i + 1];
      le[i + 1] = be[i];
    }
    return le;
  }
}

/// Play audio file (macOS afplay)
Future<ProcessResult> playFile(String path) async {
  return Process.run('afplay', [path]);
}
