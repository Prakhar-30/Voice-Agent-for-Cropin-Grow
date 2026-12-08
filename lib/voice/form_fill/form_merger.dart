import '../../forms/form_schema.dart';
import '../../forms/form_session.dart';
import 'field_extractor.dart';

class MergeChange {
  MergeChange(this.field, this.value, {this.previous, this.note, this.heardAs});
  final FieldSpec field;
  final String value;
  final String? previous;
  final String? note;
  final String? heardAs;
}

/// What happened to the form after one utterance; drives both the spoken
/// summary and the on-screen review card.
class MergeReport {
  final filled = <MergeChange>[];
  final doubtful = <MergeChange>[];
  final corrected = <MergeChange>[];
  final confirmedByRepeat = <MergeChange>[];
  final repeated = <MergeChange>[];
  final keptManual = <MergeChange>[];
  final notUnderstood = <MergeChange>[];

  bool get changedAnything =>
      filled.isNotEmpty || doubtful.isNotEmpty || corrected.isNotEmpty || confirmedByRepeat.isNotEmpty;
  bool get heardNothing =>
      !changedAnything && repeated.isEmpty && keptManual.isEmpty && notUnderstood.isEmpty;
}

/// Applies extracted values to a [FormSession] with the repeat/conflict
/// rules the field team asked for:
///
///  * empty field                -> fill (doubtful if confidence is low)
///  * same value said again      -> ignore; if it was doubtful, the repeat
///                                  confirms it
///  * different value + "change/correct/actually..." -> overwrite
///  * different value, typed by hand earlier -> keep the typed value, ask
///  * different value, no cue    -> take the newer value but mark doubtful
///                                  and mention the earlier one
class FormMerger {
  static const doubtThreshold = 0.75;

  MergeReport apply(FormSession session, ExtractionResult result, {double sttConfidence = 1}) {
    final report = MergeReport();
    // Speech engines report <= 0 when they have no confidence estimate.
    final stt = sttConfidence <= 0 ? 1.0 : sttConfidence.clamp(0.3, 1.0);
    final sttFactor = stt >= 0.8 ? 1.0 : stt / 0.8;

    for (final u in result.unmatched) {
      final f = session.schema.field(u.key);
      if (f == null) continue;
      report.notUnderstood.add(MergeChange(f, '', note: u.note, heardAs: u.heardAs));
    }

    for (final u in result.updates) {
      final f = session.schema.field(u.key);
      if (f == null) continue;
      final conf = u.confidence * sttFactor;
      var note = u.note;
      if (note == null && sttFactor < 1 && conf < doubtThreshold) note = 'the audio was unclear';
      final unsure = conf < doubtThreshold || u.note != null;
      final existing = session[u.key];

      if (existing.isEmpty) {
        session.set(u.key, FieldState(
          value: u.value,
          status: unsure ? FieldStatus.doubtful : FieldStatus.filled,
          source: FieldSource.voice,
          heardAs: u.heardAs,
          note: unsure ? note : null,
        ));
        (unsure ? report.doubtful : report.filled)
            .add(MergeChange(f, u.value, note: note, heardAs: u.heardAs));
        continue;
      }

      if (_same(existing.value, u.value)) {
        if (existing.status == FieldStatus.doubtful && !unsure) {
          session.confirm(u.key);
          report.confirmedByRepeat.add(MergeChange(f, u.value));
        } else {
          report.repeated.add(MergeChange(f, u.value));
        }
        continue;
      }

      if (result.isCorrection) {
        session.set(u.key, FieldState(
          value: u.value,
          status: unsure ? FieldStatus.doubtful : FieldStatus.filled,
          source: FieldSource.voice,
          heardAs: u.heardAs,
          note: unsure ? note : null,
        ));
        report.corrected.add(MergeChange(f, u.value, previous: existing.value, note: unsure ? note : null));
        continue;
      }

      if (existing.source == FieldSource.manual) {
        report.keptManual.add(MergeChange(f, u.value, previous: existing.value));
        continue;
      }

      final why = 'earlier I had ${existing.value}';
      session.set(u.key, FieldState(
        value: u.value,
        status: FieldStatus.doubtful,
        source: FieldSource.voice,
        heardAs: u.heardAs,
        note: why,
      ));
      report.doubtful.add(MergeChange(f, u.value, previous: existing.value, note: why, heardAs: u.heardAs));
    }
    return report;
  }

  static bool _same(String a, String b) {
    String n(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9.@]'), '');
    final na = n(a), nb = n(b);
    if (na == nb) return true;
    final da = double.tryParse(na), db = double.tryParse(nb);
    return da != null && db != null && da == db;
  }
}
