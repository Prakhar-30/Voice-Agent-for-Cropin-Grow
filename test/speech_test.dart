import 'package:cropin_grow_voice/voice/speech/continuous_listener.dart';
import 'package:cropin_grow_voice/voice/speech/speech_engine.dart';
import 'package:cropin_grow_voice/voice/speech/turn_endpointer.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Engine whose restart takes as long as Android's (about a second).
class SlowRestartEngine extends ManualSpeechEngine {
  int starts = 0;
  @override
  Future<void> start({required String localeId, List<String> phrases = const []}) async {
    starts++;
    if (starts > 1) await Future<void>.delayed(const Duration(milliseconds: 1500));
    await super.start(localeId: localeId);
  }
}

/// Engine that behaves like Android: it stops by itself and counts restarts.
class FlakyEngine extends ManualSpeechEngine {
  int starts = 0;
  @override
  Future<void> start({required String localeId, List<String> phrases = const []}) async {
    starts++;
    await super.start(localeId: localeId);
  }
}

void main() {
  group('TurnEndpointer', () {
    final e = TurnEndpointer();
    test('waits longer after hesitations and dangling words', () {
      expect(e.silenceAllowance(''), e.leadingSilence);
      expect(e.silenceAllowance('farmer name ramesh'), e.baseSilence);
      expect(e.silenceAllowance('farmer name ramesh umm'), e.hesitationSilence);
      expect(e.silenceAllowance('farmer name ramesh ahh'), e.hesitationSilence);
      expect(e.silenceAllowance('his mobile number is'), e.incompleteSilence);
      expect(e.silenceAllowance('village begur and'), e.incompleteSilence);
    });
    test('strips fillers but keeps real words', () {
      expect(TurnEndpointer.stripFillers('umm farmer name uh ramesh ahh gowda'), 'farmer name ramesh gowda');
      expect(TurnEndpointer.stripFillers('area 2 sq m'), 'area 2 sq m');
      expect(TurnEndpointer.stripFillers('hmm... farmer'), 'farmer');
    });
  });

  group('ContinuousListener', () {
    test('stitches several engine sessions into one turn and survives pauses', () {
      fakeAsync((async) {
        final engine = FlakyEngine();
        final l = ContinuousListener(engine);
        Utterance? result;
        var done = false;
        l.listenTurn(localeId: 'en_IN').then((u) {
          result = u;
          done = true;
        });
        async.flushMicrotasks();

        engine.emitPartial('farmer name ramesh');
        engine.emitFinal('farmer name ramesh', 0.9);
        engine.emitStopped('error_speech_timeout'); // Android gives up after ~1 s
        async.elapse(const Duration(milliseconds: 1500));
        expect(done, isFalse, reason: 'must not end the turn on a platform timeout');

        engine.emitPartial('umm');
        async.elapse(const Duration(milliseconds: 3500)); // long thinking pause after a filler
        expect(done, isFalse, reason: 'hesitation gets extra patience');

        engine.emitFinal('umm mobile number is', 0.8);
        engine.emitStopped('done');
        async.elapse(const Duration(milliseconds: 3000)); // dangling "is"
        expect(done, isFalse);

        engine.emitFinal('nine eight four five zero one two three four five', 0.7);
        engine.emitLevel(0.6); // still talking
        async.elapse(const Duration(milliseconds: 1500));
        expect(done, isFalse);
        async.elapse(const Duration(milliseconds: 2500));
        expect(done, isTrue);

        expect(result!.text, 'farmer name ramesh mobile number is nine eight four five zero one two three four five');
        expect(result!.confidence, closeTo(0.8, 0.01));
        expect(engine.starts, greaterThanOrEqualTo(3));
      });
    });

    test('nothing said ends quietly after the leading silence', () {
      fakeAsync((async) {
        final l = ContinuousListener(FlakyEngine());
        Utterance? r = const Utterance('x', 1);
        l.listenTurn(localeId: 'en_IN').then((u) => r = u);
        async.elapse(const Duration(seconds: 9));
        expect(r, isNull);
      });
    });

    test('tap to finish', () {
      fakeAsync((async) {
        final engine = FlakyEngine();
        final l = ContinuousListener(engine);
        Utterance? r;
        l.listenTurn(localeId: 'en_IN').then((u) => r = u);
        async.flushMicrotasks();
        engine.emitPartial('open assets');
        async.flushMicrotasks();
        l.finish();
        async.flushMicrotasks();
        expect(r!.text, 'open assets');
      });
    });

    test('words are not doubled when the final arrives after the stop', () {
      fakeAsync((async) {
        final engine = FlakyEngine();
        final l = ContinuousListener(engine);
        Utterance? result;
        l.listenTurn(localeId: 'en_IN').then((u) => result = u);
        async.flushMicrotasks();
        engine.emitPartial("let's raise an alert");
        engine.emitStopped('notListening'); // partial is flushed here
        engine.emitFinal("let's raise an alert", 0.9); // ...and reported again
        async.elapse(const Duration(seconds: 6));
        expect(result!.text, "let's raise an alert");
      });
    });

    test('the restart gap is not counted as the user going quiet', () {
      fakeAsync((async) {
        final engine = SlowRestartEngine();
        final l = ContinuousListener(engine);
        Utterance? result;
        var done = false;
        l.listenTurn(localeId: 'en_IN').then((u) {
          result = u;
          done = true;
        });
        async.flushMicrotasks();
        engine.emitPartial('open begur plot 4');
        async.elapse(const Duration(milliseconds: 1500)); // short pause
        engine.emitFinal('open begur plot 4', 0.9);
        engine.emitStopped('done'); // Android gives up; restart takes 1.5 s
        async.elapse(const Duration(milliseconds: 1500 + 2900));
        expect(done, isFalse, reason: 'silence is timed from when the mic is back');
        engine.emitPartial('and show its alerts');
        engine.emitFinal('and show its alerts', 0.9);
        async.elapse(const Duration(seconds: 4));
        expect(done, isTrue);
        expect(result!.text, 'open begur plot 4 and show its alerts');
      });
    });

    test('hold to talk: silence never ends the turn; release keeps the last words', () {
      fakeAsync((async) {
        final engine = FlakyEngine();
        final l = ContinuousListener(engine);
        Utterance? result;
        var done = false;
        l.listenTurn(localeId: 'en_IN', hold: true).then((u) {
          result = u;
          done = true;
        });
        async.flushMicrotasks();
        async.elapse(const Duration(seconds: 12)); // thinking before speaking
        expect(done, isFalse);
        engine.emitPartial('raise an alert on');
        async.elapse(const Duration(seconds: 10)); // long pause mid-sentence
        expect(done, isFalse);
        engine.emitPartial('raise an alert on begur plot');
        l.release();
        async.flushMicrotasks();
        async.elapse(const Duration(milliseconds: 200));
        engine.emitFinal('raise an alert on begur plot 3', 0.9); // arrives after letting go
        async.flushMicrotasks();
        expect(done, isTrue);
        expect(result!.text, 'raise an alert on begur plot 3');
      });
    });
  });
}
