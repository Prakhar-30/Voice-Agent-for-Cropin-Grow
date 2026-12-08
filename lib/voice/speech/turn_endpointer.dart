/// Decides when the user has actually *finished* speaking.
///
/// Platform recognisers end a turn on ~1 s of silence, which cuts field
/// staff off while they glance at a document or say "umm... mobile number
/// is... nine eight four...". This endpointer looks at *what* was said so
/// far and how long the user has been quiet:
///
///  * base patience after real words ................ [baseSilence]
///  * trailing hesitation ("umm", "ahh", "uh") ...... [hesitationSilence]
///  * sentence obviously incomplete ("... and",
///    "mobile number is", "village") ............... [incompleteSilence]
///  * nothing said yet (thinking before speaking) ... [leadingSilence]
///  * voice energy above threshold resets the clock (handled by caller)
class TurnEndpointer {
  TurnEndpointer({
    this.baseSilence = const Duration(milliseconds: 3000),
    this.hesitationSilence = const Duration(milliseconds: 5000),
    this.incompleteSilence = const Duration(milliseconds: 5000),
    this.leadingSilence = const Duration(seconds: 8),
    this.maxTurn = const Duration(seconds: 90),
  });

  final Duration baseSilence;
  final Duration hesitationSilence;
  final Duration incompleteSilence;
  final Duration leadingSilence;
  final Duration maxTurn;

  static final _fillerRe = RegExp(
      r'(?<![a-z])(u+m+|h+m+|m{2,}|u+h+|a+h+|e+r+m*|e+h+|a{2,}|o{2,}|mhm|uh-huh|you know|i mean|matlab)(?![a-z])',
      caseSensitive: false);

  static const _danglers = {
    'and', 'or', 'the', 'is', 'are', 'was', 'his', 'her', 'their', 'my',
    'of', 'to', 'for', 'with', 'at', 'in', 'on', 'a', 'an', 'then', 'also',
    'plus', 'number', 'name', 'mobile', 'phone', 'village', 'district',
    'project', 'area', 'address', 'pin', 'code', 'type', 'soil', 'irrigation',
    'farmer', 'by', 'from', 'about', 'like', 'so', 'but', 'because', 'it',
    'its', 'be', 'will', 'should', 'search', 'open', 'find', 'raise', 'add',
    'comment', 'comments', 'loss', 'state', 'date', 'born', 'owned', 'equals',
  };

  /// Removes hesitation sounds so they never reach the NLU.
  static String stripFillers(String s) => s
      .replaceAll(_fillerRe, ' ')
      .replaceAll(RegExp(r'\s*\.{2,}\s*'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// How long to keep listening after the last speech activity.
  Duration silenceAllowance(String transcriptSoFar) {
    final raw = transcriptSoFar.trim().toLowerCase();
    if (raw.isEmpty) return leadingSilence;
    final lastRaw = raw.split(RegExp(r'\s+')).last.replaceAll(RegExp(r'[^a-z]'), '');
    if (lastRaw.isNotEmpty && _fillerRe.hasMatch(lastRaw) && _fillerRe.firstMatch(lastRaw)!.group(0) == lastRaw) {
      return hesitationSilence;
    }
    if (raw.endsWith('...') || raw.endsWith(',')) return hesitationSilence;
    final clean = stripFillers(raw);
    if (clean.isEmpty) return hesitationSilence;
    final last = clean.split(' ').last.replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (_danglers.contains(last)) return incompleteSilence;
    return baseSilence;
  }
}
