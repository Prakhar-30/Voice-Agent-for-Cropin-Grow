import 'dart:math';

import '../../forms/form_schema.dart';
import '../nlu/date_parser.dart';
import '../nlu/fuzzy.dart';
import '../nlu/text_normalizer.dart';
import '../speech/turn_endpointer.dart';

/// One value the agent believes it heard for a form field.
class FieldUpdate {
  FieldUpdate({
    required this.key,
    required this.value,
    required this.confidence,
    this.heardAs,
    this.note,
  });
  final String key;
  final String value;
  final double confidence;
  final String? heardAs;
  final String? note;

  @override
  String toString() => '$key=$value(${confidence.toStringAsFixed(2)}${note != null ? ', $note' : ''})';
}

class ExtractionResult {
  ExtractionResult(this.updates, this.unmatched, this.isCorrection);
  final List<FieldUpdate> updates;

  /// Values heard for a field that could not be resolved
  /// (e.g. a project name that matches nothing) -> spoken back as "doubtful".
  final List<FieldUpdate> unmatched;
  final bool isCorrection;
}

class _Label {
  _Label(this.start, this.end, this.field);
  final int start;
  final int end;
  final FieldSpec field;
}

/// Turns one free-form utterance ("farmer name Ramesh Gowda, mobile nine
/// eight four five..., project Gopal farm broccoli, village Begur") into
/// field updates for any [FormSchema].
///
/// Strategy (from voice form-filling literature: mixed-initiative,
/// per-field confidence, partial fills):
///  1. Spot spoken field labels/synonyms, longest first.
///  2. The words after a label, up to the next label, are its value.
///  3. Parse by type; whatever a parser does not consume goes back to a pool.
///  4. Detect label-less values (a bare 10-digit number, "sandy loam",
///     "10 acres") in that pool.
///  5. Score every value; low scores become "doubtful", never silently wrong.
class FieldExtractor {
  FieldExtractor({DateTime? now}) : _now = now;
  final DateTime? _now;

  static const _correctionCues = [
    'change', 'correct', 'actually', 'update', 'instead', 'sorry', 'replace',
    'make it', 'not ', 'wrong', 'modify', 'edit', 'fix',
  ];

  /// Single generic words that only count as a label at a phrase boundary,
  /// so "Begur road" is not read as the Street label.
  static const _weak = {
    'name', 'number', 'area', 'loss', 'pin', 'farmer', 'soil', 'note',
    'contact', 'called', 'named', 'road', 'near', 'block', 'town',
    'building', 'father', 'owner', 'damage', 'size', 'code', 'phone',
    'mobile', 'irrigation', 'comment', 'remark', 'remarks', 'notes',
    'observation', 'tag', 'gps', 'sex', 'zip', 'address',
  };
  static const _boundaryBefore = {
    'and', 'his', 'her', 'their', 'the', 'its', "it's", 'my', 'with', 'also',
    'then', 'plus', 'is', 'whose', 'of', 'next', 'set', 'change', 'correct',
    'update', 'enter', 'fill', 'put', 'add', 'okay', 'ok', 'now',
    // a finished quantity also ends a value: "10 percent comment ..."
    'percent', 'acre', 'acres', 'hectare', 'hectares', 'gunta', 'guntas',
  };
  static const _introducers = [
    'should be', 'would be', 'will be', 'it is', "it's", 'is', 'are', 'was',
    'as', 'equals', 'equal to', 'to', '=', ':', '-', 'of', 'be', 'number',
  ];
  static const _trailers = {
    'and', 'also', 'then', 'his', 'her', 'their', 'the', 'with', 'plus', 'is',
    'its', 'my', 'okay', 'ok', 'please',
  };
  static const _unitWords = {
    'acre': 'acre', 'acres': 'acre', 'acer': 'acre', 'akar': 'acre',
    'hectare': 'hectare', 'hectares': 'hectare', 'ha': 'hectare',
    'gunta': 'gunta', 'guntas': 'gunta', 'guntha': 'gunta', 'gunthas': 'gunta',
    'sq': 'sq m', 'square': 'sq m', 'sqm': 'sq m',
  };
  static const _nameLike = {
    'farmerName', 'fatherName', 'village', 'district', 'state', 'city',
    'taluka', 'street', 'houseName', 'landmark', 'formattedAddress',
    'assetName',
  };

  ExtractionResult extract(String utterance, FormSchema schema) {
    var text = TextNormalizer.normalize(TurnEndpointer.stripFillers(utterance));
    // "his age is 40", "aged 40", "40 years old" -> Date Of Birth (doubtful).
    FieldUpdate? fromAge;
    if (schema.fields.any((f) => f.key == 'dob' && f.voiceFillable)) {
      final m = RegExp(r'\b(?:(?:(?:his|her|their|the|farmer.?s?)\s+)?age\s*(?:is|of|=|:)?\s*(\d{1,3})(?:\s*(?:years?|yrs?))?(?:\s*old)?|aged\s+(\d{1,3})(?:\s*(?:years?|yrs?))?|(\d{1,3})\s*(?:years?|yrs?)\s*old)\b', caseSensitive: false)
          .firstMatch(text);
      if (m != null) {
        final age = int.parse(m.group(1) ?? m.group(2) ?? m.group(3)!);
        if (age >= 5 && age <= 110) {
          final year = (_now ?? DateTime.now()).year - age;
          fromAge = FieldUpdate(key: 'dob', value: '01/01/$year', confidence: 0.6, heardAs: m.group(0)!, note: 'worked out from age $age');
          text = (text.substring(0, m.start) + text.substring(m.end)).replaceAll(RegExp(r'\s+'), ' ').trim();
        }
      }
    }
    final isCorrection = _correctionCues.any((c) => ' $text '.contains(' $c'));
    final fields = schema.fields.where((f) => f.voiceFillable).toList();
    final labels = _findLabels(text, fields);

    final updates = <FieldUpdate>[];
    final unmatched = <FieldUpdate>[];
    final pool = <String>[];
    final seen = <String>{};

    if (labels.isEmpty) {
      pool.add(text);
    } else if (labels.first.start > 0) {
      final head = text.substring(0, labels.first.start).trim();
      final lead = _leadingName(head, fields, labels);
      if (lead != null) {
        updates.add(lead);
        seen.add(lead.key);
      } else {
        pool.add(head);
      }
    }

    for (var i = 0; i < labels.length; i++) {
      final l = labels[i];
      final end = i + 1 < labels.length ? labels[i + 1].start : text.length;
      final raw = _stripIntroducers(text.substring(l.end, end));
      if (raw.isEmpty) continue;
      final parsed = _parse(l.field, raw, fields);
      if (parsed.leftover.isNotEmpty) pool.add(parsed.leftover);
      for (final u in parsed.updates) {
        if (u.confidence < 0.35 || u.value.isEmpty) {
          unmatched.add(u);
        } else {
          updates.add(u);
        }
        seen.add(u.key);
      }
    }

    // Label-less detection in whatever was not consumed.
    final rest = pool.join(' | ');
    for (final u in _implicit(rest, fields, seen)) {
      updates.add(u);
      seen.add(u.key);
    }

    // De-duplicate within one utterance: the last mention wins.
    final byKey = <String, FieldUpdate>{};
    if (fromAge != null) byKey['dob'] = fromAge;
    for (final u in updates) {
      byKey[u.key] = u;
    }
    return ExtractionResult(byKey.values.toList(), unmatched, isCorrection);
  }

  /// "Suresh Patil phone 98450..." - a short run of plain words before the
  /// first label is almost always the record's name. Taken as doubtful so
  /// the agent reads it back.
  FieldUpdate? _leadingName(String head, List<FieldSpec> fields, List<_Label> labels) {
    const primary = ['farmerName', 'assetName'];
    final f = fields.where((f) => primary.contains(f.key)).firstOrNull;
    if (f == null || labels.any((l) => l.field.key == f.key)) return null;
    final words = _stripIntroducers(head).split(' ').where((w) => w.isNotEmpty).toList();
    while (words.isNotEmpty && const {'and', 'with', 'for', 'named', 'called', 'is'}.contains(words.last)) {
      words.removeLast();
    }
    while (words.isNotEmpty && const {'for', 'named', 'called', 'a', 'the', 'new'}.contains(words.first)) {
      words.removeAt(0);
    }
    if (words.isEmpty || words.length > 4 || words.any((w) => RegExp(r'\d').hasMatch(w))) return null;
    // "it belongs to …", "this is …", "he lives at …" are not names.
    const notNames = {'it', 'its', "it's", 'this', 'that', 'he', 'she', 'they', 'his', 'her', 'their', 'there', 'here', 'yes', 'no', 'ok', 'okay', 'so', 'and', 'the'};
    if (words.every((w) => notNames.contains(w.toLowerCase()))) return null;
    final value = TextNormalizer.titleCase(words.join(' '));
    return FieldUpdate(key: f.key, value: value, confidence: 0.7, heardAs: head, note: 'heard before any label');
  }

  /// "suresh patil phone ..." - a weak label right after a short opening name.
  bool _afterLeadName(String text, int start) {
    final before = text.substring(0, start).trim().split(' ').where((w) => w.isNotEmpty).toList();
    return before.isNotEmpty && before.length <= 4 && !before.any((w) => RegExp(r'\d').hasMatch(w));
  }

  // ------------------------------------------------------------- labels
  List<_Label> _findLabels(String text, List<FieldSpec> fields) {
    final found = <_Label>[];
    for (final f in fields) {
      for (final p in f.phrases) {
        final re = RegExp('(?<![a-z0-9])${RegExp.escape(p)}(?![a-z0-9])');
        for (final m in re.allMatches(text)) {
          if (_weak.contains(p) && !_atBoundary(text, m.start) && !_afterLeadName(text, m.start)) continue;
          found.add(_Label(m.start, m.end, f));
        }
      }
    }
    // Longest match wins on overlap, then earliest.
    found.sort((a, b) {
      final la = a.end - a.start, lb = b.end - b.start;
      return lb != la ? lb.compareTo(la) : a.start.compareTo(b.start);
    });
    final kept = <_Label>[];
    for (final l in found) {
      if (kept.every((k) => l.end <= k.start || l.start >= k.end)) kept.add(l);
    }
    kept.sort((a, b) => a.start.compareTo(b.start));
    return kept;
  }

  bool _atBoundary(String text, int start) {
    if (start == 0) return true;
    final before = text.substring(0, start).trimRight();
    if (before.isEmpty || before.endsWith('|')) return true;
    final prev = before.split(' ').last;
    return _boundaryBefore.contains(prev) || RegExp(r'\d$').hasMatch(prev);
  }

  String _stripIntroducers(String s) {
    var t = s.trim();
    var changed = true;
    while (changed && t.isNotEmpty) {
      changed = false;
      for (final p in _introducers) {
        if (t == p) return '';
        if (t.startsWith('$p ')) {
          t = t.substring(p.length).trim();
          changed = true;
        }
      }
    }
    return _stripTrailers(t);
  }

  String _stripTrailers(String s) {
    final w = s.trim().split(' ').where((e) => e.isNotEmpty).toList();
    while (w.isNotEmpty && (_trailers.contains(w.last) || w.last == '|')) {
      w.removeLast();
    }
    return w.join(' ');
  }

  // ------------------------------------------------------------- parsing
  ({List<FieldUpdate> updates, String leftover}) _parse(
      FieldSpec f, String raw, List<FieldSpec> all) {
    switch (f.type) {
      case FieldType.phone:
        return _parsePhone(f, raw);
      case FieldType.number:
        return _parseNumber(f, raw);
      case FieldType.area:
        return _parseArea(f, raw);
      case FieldType.unit:
        final u = _unitWords[raw.split(' ').first];
        return (
          updates: u == null ? <FieldUpdate>[] : [FieldUpdate(key: f.key, value: u, confidence: 0.95)],
          leftover: raw.split(' ').skip(1).join(' ')
        );
      case FieldType.date:
        final d = SpokenDateParser.parse(raw, now: _now);
        if (d == null) {
          return (
            updates: [FieldUpdate(key: f.key, value: '', confidence: 0, heardAs: raw, note: "couldn't read the date")],
            leftover: ''
          );
        }
        return (
          updates: [FieldUpdate(key: f.key, value: SpokenDateParser.format(d.date), confidence: 0.95, heardAs: raw)],
          leftover: raw.split(' ').skip(d.used).join(' ')
        );
      case FieldType.select:
      case FieldType.isd:
      case FieldType.multiSelect:
        return _parseSelect(f, raw);
      case FieldType.text:
        return _parseText(f, raw, all);
      case FieldType.media:
        return (updates: <FieldUpdate>[], leftover: raw);
    }
  }

  ({List<FieldUpdate> updates, String leftover}) _parsePhone(FieldSpec f, String raw) {
    final m = RegExp(r'^(\+?[\d ]+)').firstMatch(raw);
    if (m == null) {
      return (
        updates: [FieldUpdate(key: f.key, value: '', confidence: 0, heardAs: raw, note: "didn't catch the digits")],
        leftover: ''
      );
    }
    final res = _phoneFromDigits(f.key, m.group(1)!.replaceAll(RegExp(r'[^\d]'), ''), raw);
    return (updates: res, leftover: raw.substring(m.end).trim());
  }

  List<FieldUpdate> _phoneFromDigits(String key, String d, String heard) {
    var digits = d;
    String? isd;
    if (digits.length == 12 && digits.startsWith('91')) {
      isd = '+91';
      digits = digits.substring(2);
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = digits.substring(1);
    }
    final ok = digits.length == 10;
    return [
      FieldUpdate(
        key: key,
        value: digits,
        confidence: ok ? 0.97 : 0.5,
        heardAs: heard,
        note: ok ? null : 'I heard ${digits.length} digits; a mobile number has 10',
      ),
      if (isd != null) FieldUpdate(key: 'isd', value: isd, confidence: 0.95),
    ];
  }

  ({List<FieldUpdate> updates, String leftover}) _parseNumber(FieldSpec f, String raw) {
    final m = RegExp(r'^(\d+(?:\.\d+)?)').firstMatch(raw);
    if (m == null) {
      return (
        updates: [FieldUpdate(key: f.key, value: '', confidence: 0, heardAs: raw, note: "didn't catch a number")],
        leftover: ''
      );
    }
    var value = m.group(1)!;
    var rest = raw.substring(m.end).trim();
    // Swallow the unit words that belong to this number.
    rest = rest.replaceFirst(RegExp(r'^(percent|per cent|acres?|hectares?|plants?)\b'), '').trim();
    var conf = 0.95;
    String? note;
    if (f.key == 'pinCode' && value.length != 6) {
      conf = 0.5;
      note = 'a pin code has 6 digits; I heard ${value.length}';
    }
    if (f.key == 'harvestLoss' && (double.tryParse(value) ?? 0) > 100) {
      conf = 0.4;
      note = 'harvest loss cannot be above 100%';
    }
    return (updates: [FieldUpdate(key: f.key, value: value, confidence: conf, heardAs: raw, note: note)], leftover: rest);
  }

  ({List<FieldUpdate> updates, String leftover}) _parseArea(FieldSpec f, String raw) {
    final m = RegExp(r'^(\d+(?:\.\d+)?)\s*([a-z]+)?(?:\s+(?:m|meters?|metres?))?').firstMatch(raw);
    if (m == null) {
      return (
        updates: [FieldUpdate(key: f.key, value: '', confidence: 0, heardAs: raw, note: "didn't catch the area")],
        leftover: ''
      );
    }
    final unit = _unitWords[m.group(2) ?? ''];
    final consumed = unit == null ? m.group(1)!.length : m.end;
    return (
      updates: [
        FieldUpdate(key: f.key, value: m.group(1)!, confidence: 0.95, heardAs: raw),
        if (unit != null && f.unitKey != null) FieldUpdate(key: f.unitKey!, value: unit, confidence: 0.95),
      ],
      leftover: raw.substring(consumed).trim(),
    );
  }

  ({List<FieldUpdate> updates, String leftover}) _parseSelect(FieldSpec f, String raw) {
    final words = raw.replaceAll(RegExp(r'\s*percent\b'), '').split(' ');
    // Try every prefix; keep the best scoring option. Remaining words go
    // back to the pool ("owned by gopal kumar sandy loam" -> gopal kumar).
    String? bestOpt;
    var bestScore = 0.0;
    var bestUsed = words.length;
    for (var n = min(words.length, 7); n >= 1; n--) {
      final q = words.take(n).join(' ');
      final b = Fuzzy.best(q, f.options, (o) => o);
      if (b == null) continue;
      // Slight preference for longer prefixes on ties.
      if (b.value > bestScore + 0.02) {
        bestScore = b.value;
        bestOpt = b.key;
        bestUsed = n;
      }
    }
    final heard = words.take(bestUsed).join(' ');
    if (bestOpt == null || bestScore < 0.55) {
      return (
        updates: [FieldUpdate(key: f.key, value: '', confidence: 0, heardAs: raw, note: 'no ${f.label.toLowerCase()} matches "$raw"')],
        leftover: ''
      );
    }
    final note = bestScore < 0.8 ? 'closest match to "$heard"' : null;
    return (
      updates: [FieldUpdate(key: f.key, value: bestOpt, confidence: bestScore, heardAs: heard, note: note)],
      leftover: words.skip(bestUsed).join(' '),
    );
  }

  ({List<FieldUpdate> updates, String leftover}) _parseText(
      FieldSpec f, String raw, List<FieldSpec> all) {
    var value = raw;
    var leftover = '';
    // Cut where a label-less value of another field starts.
    if (f.key != 'formattedAddress' && f.key != 'comments' && f.key != 'countDeviationReason') {
      final cut = _firstImplicitStart(value, all.where((x) => x.key != f.key));
      if (cut != null && cut > 0) {
        leftover = value.substring(cut);
        value = value.substring(0, cut).trim();
      }
    }
    value = _stripTrailers(value);
    if (f.key == 'email') {
      value = value
          .replaceAll(' at the rate ', '@')
          .replaceAll(' at ', '@')
          .replaceAll(' dot ', '.')
          .replaceAll(' underscore ', '_')
          .replaceAll(' ', '');
      final ok = RegExp(r'^[\w.+-]+@[\w-]+\.[\w.]+$').hasMatch(value);
      return (
        updates: [FieldUpdate(key: f.key, value: value, confidence: ok ? 0.9 : 0.5, heardAs: raw, note: ok ? null : "that doesn't look like a full e-mail")],
        leftover: leftover
      );
    }
    if (_nameLike.contains(f.key)) {
      value = TextNormalizer.titleCase(value);
    } else {
      value = TextNormalizer.sentenceCase(value);
    }
    final words = value.split(' ').length;
    double conf = 0.92;
    String? note;
    if ((f.key == 'farmerName' || f.key == 'fatherName') && words > 5) {
      conf = 0.55;
      note = 'that is a long name, please check';
    }
    if ((f.key == 'farmerName' || f.key == 'fatherName' || f.key == 'village') &&
        RegExp(r'\d').hasMatch(value)) {
      conf = 0.5;
      note = 'a name should not contain digits';
    }
    return (updates: [FieldUpdate(key: f.key, value: value, confidence: conf, heardAs: raw, note: note)], leftover: leftover);
  }

  // ------------------------------------------------------------- implicit
  static final _phoneRe = RegExp(r'(?<![\d.])(\+?91 ?)?\d(?: ?\d){9}(?![\d.])');
  static final _areaRe = RegExp(r'(?<![\d.])(\d+(?:\.\d+)?)\s*(acres?|acer|hectares?|ha|guntas?|gunthas?)\b');
  static final _percentRe = RegExp(r'(?<![\d.])(\d+(?:\.\d+)?)\s*(?:percent|per cent)\b');

  int? _firstImplicitStart(String text, Iterable<FieldSpec> fields) {
    int? best;
    void consider(int? i) {
      if (i != null && (best == null || i < best!)) best = i;
    }

    for (final f in fields.where((f) => f.implicit)) {
      switch (f.type) {
        case FieldType.phone:
          consider(_phoneRe.firstMatch(text)?.start);
        case FieldType.area:
          consider(_areaRe.firstMatch(text)?.start);
        case FieldType.number:
          if (f.key == 'harvestLoss') consider(_percentRe.firstMatch(text)?.start);
          if (f.key == 'affectedArea') consider(_areaRe.firstMatch(text)?.start);
        case FieldType.select:
          for (final o in f.options) {
            consider(_optionRe(o).firstMatch(text)?.start);
          }
        default:
          break;
      }
    }
    return best;
  }

  RegExp _optionRe(String option) {
    final parts = Fuzzy.clean(option).split(' ').map(RegExp.escape).join(r'\s*');
    return RegExp('(?<![a-z0-9])$parts(?![a-z0-9])');
  }

  List<FieldUpdate> _implicit(String text, List<FieldSpec> fields, Set<String> seen) {
    final out = <FieldUpdate>[];
    if (text.trim().isEmpty) return out;
    for (final f in fields.where((f) => f.implicit && !seen.contains(f.key))) {
      switch (f.type) {
        case FieldType.phone:
          final m = _phoneRe.firstMatch(text);
          if (m != null) out.addAll(_phoneFromDigits(f.key, m.group(0)!.replaceAll(RegExp(r'[^\d]'), ''), m.group(0)!));
        case FieldType.area:
          final m = _areaRe.firstMatch(text);
          if (m != null) {
            out.add(FieldUpdate(key: f.key, value: m.group(1)!, confidence: 0.85, heardAs: m.group(0)));
            final unit = _unitWords[m.group(2)!];
            if (unit != null && f.unitKey != null && !seen.contains(f.unitKey)) {
              out.add(FieldUpdate(key: f.unitKey!, value: unit, confidence: 0.9));
            }
          }
        case FieldType.number:
          final m = f.key == 'harvestLoss'
              ? _percentRe.firstMatch(text)
              : f.key == 'affectedArea'
                  ? _areaRe.firstMatch(text)
                  : null;
          if (m != null) {
            final v = double.tryParse(m.group(1)!) ?? 0;
            final bad = f.key == 'harvestLoss' && v > 100;
            out.add(FieldUpdate(
                key: f.key, value: m.group(1)!, confidence: bad ? 0.4 : 0.85, heardAs: m.group(0),
                note: bad ? 'harvest loss cannot be above 100%' : null));
          }
        case FieldType.select:
          // Longest option first so "sandy loam" beats "loam".
          final opts = List.of(f.options)..sort((a, b) => b.length.compareTo(a.length));
          for (final o in opts) {
            final m = _optionRe(o).firstMatch(text);
            if (m != null) {
              out.add(FieldUpdate(key: f.key, value: o, confidence: 0.88, heardAs: m.group(0)));
              break;
            }
          }
        default:
          break;
      }
    }
    return out;
  }
}
