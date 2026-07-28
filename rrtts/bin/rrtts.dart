/// rrtts — macOS native TTS CLI (Dart example consumer of tts_pipe)
///
/// Usage:
///   rrtts "Hello world"                    Speak text directly
///   rrtts -f README.md                     Synthesize a file
///   rrtts -f README.md -o out.wav          Output to WAV file
///   rrtts -f README.md --voice=Yun         Select voice
///   rrtts --list-voices                    List available voices
///   rrtts --pipe "Hello" > raw.pcm         Raw PCM to stdout
///
/// Voices:
///   Premium: Yun Yue Han Lili Lilian (download in System Settings)
///   Built-in free: Tingting Eddy Shelley Flo Sandy Reed Rocko
///
/// Environment:
///   RRTTS_PIPE     Path to tts_pipe binary (auto-detected by default)

import 'dart:io';

import 'package:args/args.dart';

import 'package:rrtts/rrtts.dart';

void main(List<String> args) async {
  final parser = ArgParser()
    ..addOption('file', abbr: 'f', help: 'Input file path')
    ..addOption('output', abbr: 'o', help: 'Output audio file (.wav)')
    ..addOption('voice', abbr: 'v', help: 'Voice name', defaultsTo: Voice.defaultVoice)
    ..addOption('rate', abbr: 'r', help: 'Speech rate 0.0-1.0', defaultsTo: '0.5')
    ..addFlag('list-voices', abbr: 'l', help: 'List available voices', negatable: false)
    ..addFlag('pipe', abbr: 'p', help: 'Output raw PCM to stdout', negatable: false)
    ..addFlag('quiet', abbr: 'q', help: 'Quiet mode', negatable: false)
    ..addFlag('help', abbr: 'h', help: 'Show help', negatable: false);

  ArgResults opts;
  try {
    opts = parser.parse(args);
  } on FormatException catch (e) {
    stderr.writeln('Error: ${e.message}');
    stderr.writeln('Usage: rrtts --help');
    exit(1);
  }

  if (opts['help'] as bool) {
    _printHelp(parser);
    return;
  }

  if (opts['list-voices'] as bool) {
    _printVoices();
    return;
  }

  // Get input text
  final text = await _getText(opts);
  if (text == null || text.trim().isEmpty) {
    stderr.writeln('Error: no input text. Use -f to specify a file or pass text as an argument.');
    stderr.writeln('Usage: rrtts --help');
    exit(1);
  }

  // Validate voice
  final voiceName = opts['voice'] as String;
  final voice = findVoice(voiceName);
  if (voice == null) {
    stderr.writeln('Error: unknown voice "$voiceName"');
    stderr.writeln('Available voices (--list-voices): ${allVoiceNames.join(", ")}');
    exit(1);
  }

  // Parse rate
  final rate = double.tryParse(opts['rate'] as String);
  if (rate == null || rate < 0.0 || rate > 1.0) {
    stderr.writeln('Error: rate must be between 0.0 and 1.0');
    exit(1);
  }

  final quiet = opts['quiet'] as bool;
  final engine = RrttsEngine();

  if (!quiet) {
    stderr.writeln('Voice: ${voice.name}${voice.premium ? " (Premium)" : ""}');
    stderr.writeln('Rate: ${rate.toStringAsFixed(2)}');
    stderr.writeln('Text: ${text.length} chars');
  }

  // Split sentences
  final sentences = split(text);
  if (!quiet) stderr.writeln('Sentences: ${sentences.length}');

  // Synthesize
  final stopwatch = Stopwatch()..start();
  final result = await engine.synthesize(
    sentences: sentences,
    voiceId: voice.identifier,
    rate: rate,
    onProgress: quiet
        ? null
        : (i, total) {
            stderr.write('\rSynthesizing... $i/$total (${(i / total * 100).toStringAsFixed(0)}%)');
          },
  );

  stopwatch.stop();

  if (!quiet) {
    stderr.write('\rDone: ');
    stderr.writeln('${result.sentenceCount} sentences, ${result.size} bytes, '
        '${result.duration.toStringAsFixed(1)}s, '
        '${stopwatch.elapsedMilliseconds}ms');
  }

  if (result.pcmData.isEmpty) {
    stderr.writeln('Error: no audio generated');
    exit(1);
  }

  // Output
  final outputPath = opts['output'] as String?;
  final pipeMode = opts['pipe'] as bool;

  if (pipeMode) {
    // Raw PCM to stdout
    stdout.add(result.pcmData);
  } else if (outputPath != null) {
    // Write WAV file
    final wavFile = await WavWriter.write(outputPath, result.pcmData);
    if (!quiet) stderr.writeln('Output: ${wavFile.path} (${result.size} bytes PCM)');
  } else {
    // Default: write temp WAV and play
    final tmpDir = Directory.systemTemp;
    final tmpPath = '${tmpDir.path}/rrtts_output_${DateTime.now().millisecondsSinceEpoch}.wav';
    await WavWriter.write(tmpPath, result.pcmData);
    if (!quiet) stderr.writeln('Playing...');
    final playResult = await playFile(tmpPath);
    if (playResult.exitCode != 0) {
      stderr.writeln('Playback failed: ${playResult.stderr}');
    }
    // Cleanup
    try { await File(tmpPath).delete(); } catch (_) {}
  }
}

Future<String?> _getText(ArgResults opts) async {
  final file = opts['file'] as String?;
  if (file != null) {
    final f = File(file);
    if (!f.existsSync()) {
      stderr.writeln('Error: file not found: $file');
      exit(1);
    }
    return f.readAsStringSync();
  }

  // From positional arguments
  final rest = opts.rest;
  if (rest.isNotEmpty) {
    return rest.join(' ');
  }

  // Try stdin
  if (!_stdinHasData()) return null;

  final bytes = <int>[];
  try {
    await for (final chunk in stdin) {
      bytes.addAll(chunk);
    }
  } catch (_) {
    return null;
  }
  return SystemEncoding().decode(bytes);
}

bool _stdinHasData() {
  try {
    final mode = File('/dev/stdin').statSync().mode;
    return mode & 0xF000 != 0x2000; // not a named pipe
  } catch (_) {
    return false;
  }
}

void _printHelp(ArgParser parser) {
  stdout.writeln('rrtts — macOS native TTS CLI');
  stdout.writeln();
  stdout.writeln('Usage:');
  stdout.writeln('  rrtts [options] [text]');
  stdout.writeln('  rrtts -f <file> [options]');
  stdout.writeln('  echo "text" | rrtts [options]');
  stdout.writeln();
  stdout.writeln('Options:');
  stdout.writeln(parser.usage);
  stdout.writeln();
  stdout.writeln('Examples:');
  stdout.writeln('  rrtts "Hello world"');
  stdout.writeln('  rrtts -f README.md');
  stdout.writeln('  rrtts -f README.md -o output.wav');
  stdout.writeln('  rrtts -f novel.txt --voice=Han -r 0.45');
  stdout.writeln('  rrtts --list-voices');
  stdout.writeln('  rrtts --pipe "Hello" | ffplay -f s16be -ar 22050 -ac 1 pipe:0');
}

void _printVoices() {
  stdout.writeln('Available macOS Chinese voices:');
  stdout.writeln();
  for (final v in allVoices) {
    final marker = v.premium ? ' *' : '';
    stdout.writeln('  ${v.name.padRight(12)} ${v.language}$marker');
  }
  stdout.writeln();
  stdout.writeln('* = Premium high-quality (download in System Settings → Accessibility → Spoken Content)');
}
