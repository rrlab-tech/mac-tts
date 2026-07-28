/// Chinese/English mixed text sentence splitting.
library splitter;

/// Split text into sentences.
///
/// - Chinese: split on 。！？!?;； and newlines
/// - English: split on .!? followed by space or end of line
/// - Short segments (< minChars) are merged into adjacent sentences
List<String> split(String text, {int minChars = 12}) {
  if (text.trim().isEmpty) return [];

  // 1. Basic sentence splitting
  final raw = text
      .replaceAll(RegExp(r'\r\n?'), '\n')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .split(_sentenceBoundary)
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  if (raw.isEmpty) return [];

  // 2. Merge short segments
  return _mergeShort(raw, minChars: minChars);
}

/// Sentence boundary regex
final _sentenceBoundary = RegExp(
  r'(?<=[。！？!?；;\n])(?![」』）\)\]。！？!?…~～])'
  r'|'
  r'(?<=[。！？!?])(?=[A-Z\u4e00-\u9fff])' // mixed text
  r'|'
  r'(?<=[a-zA-Z][.!?])\s+(?=[A-Z])',       // English period
);

/// Merge short segments into adjacent sentences
List<String> _mergeShort(List<String> parts, {int minChars = 12}) {
  final result = <String>[];
  final buf = StringBuffer();

  for (final p in parts) {
    if (p.length < minChars && !p.endsWith('\n')) {
      buf.write(p);
      continue;
    }
    if (buf.isNotEmpty) {
      buf.write(p);
      result.add(buf.toString().trim());
      buf.clear();
    } else {
      result.add(p);
    }
  }
  // Flush remaining
  if (buf.isNotEmpty) {
    if (result.isNotEmpty) {
      result[result.length - 1] = '${result.last} ${buf.toString().trim()}'.trim();
    } else {
      result.add(buf.toString().trim());
    }
  }

  return result;
}
