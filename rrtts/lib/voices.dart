/// macOS voice definitions.
///
/// Maps AVSpeechSynthesisVoice identifiers to user-friendly short names.
library voices;

/// Voice metadata
class Voice {
  /// Short name for CLI usage, e.g. "Yun"
  final String name;

  /// AVSpeechSynthesisVoice identifier
  final String identifier;

  /// Language tag
  final String language;

  /// Premium high-quality voice
  final bool premium;

  const Voice({
    required this.name,
    required this.identifier,
    required this.language,
    this.premium = false,
  });

  /// Default voice
  static const defaultVoice = 'Yun';
}

/// All Chinese voices on macOS Sequoia
const allVoices = <Voice>[
  // ── Premium (recommended) ──
  Voice(name: 'Yun', identifier: 'com.apple.voice.premium.zh-CN.Yun', language: 'zh-CN', premium: true),
  Voice(name: 'Yue', identifier: 'com.apple.voice.premium.zh-CN.Yue', language: 'zh-CN', premium: true),
  Voice(name: 'Han', identifier: 'com.apple.voice.premium.zh-CN.Han', language: 'zh-CN', premium: true),
  Voice(name: 'Lili', identifier: 'com.apple.voice.premium.zh-CN.Lili', language: 'zh-CN', premium: true),
  Voice(name: 'Lilian', identifier: 'com.apple.voice.premium.zh-CN.Lilian', language: 'zh-CN', premium: true),

  // ── Built-in (free, no download needed) ──
  Voice(name: 'Tingting', identifier: 'com.apple.voice.compact.zh-CN.Tingting', language: 'zh-CN'),

  // ── Eloquence (classic synthesis, free) ──
  Voice(name: 'Eddy', identifier: 'com.apple.eloquence.zh-CN.Eddy', language: 'zh-CN'),
  Voice(name: 'Shelley', identifier: 'com.apple.eloquence.zh-CN.Shelley', language: 'zh-CN'),
  Voice(name: 'Flo', identifier: 'com.apple.eloquence.zh-CN.Flo', language: 'zh-CN'),
  Voice(name: 'Sandy', identifier: 'com.apple.eloquence.zh-CN.Sandy', language: 'zh-CN'),
  Voice(name: 'Reed', identifier: 'com.apple.eloquence.zh-CN.Reed', language: 'zh-CN'),
  Voice(name: 'Rocko', identifier: 'com.apple.eloquence.zh-CN.Rocko', language: 'zh-CN'),
  Voice(name: 'Grandma', identifier: 'com.apple.eloquence.zh-CN.Grandma', language: 'zh-CN'),
  Voice(name: 'Grandpa', identifier: 'com.apple.eloquence.zh-CN.Grandpa', language: 'zh-CN'),

  // ── Siri (compact, free) ──
  Voice(name: 'YuShu', identifier: 'com.apple.ttsbundle.siri_yushu_zh-CN_compact', language: 'zh-CN'),
  Voice(name: 'LiMu', identifier: 'com.apple.ttsbundle.siri_limu_zh-CN_compact', language: 'zh-CN'),
];

/// Short name → Voice lookup
final _byName = {for (final v in allVoices) v.name.toLowerCase(): v};

/// Find a voice by short name
Voice? findVoice(String name) => _byName[name.toLowerCase()];

/// All premium voice names
List<String> get premiumVoiceNames => [
  for (final v in allVoices)
    if (v.premium) v.name,
];

/// All available voice names
List<String> get allVoiceNames => [for (final v in allVoices) v.name];
