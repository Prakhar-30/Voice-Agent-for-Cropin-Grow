import 'package:cropin_grow_voice/voice/nlu/date_parser.dart';
import 'package:cropin_grow_voice/voice/nlu/fuzzy.dart';
import 'package:cropin_grow_voice/voice/nlu/intent.dart';
import 'package:cropin_grow_voice/voice/nlu/intent_parser.dart';
import 'package:cropin_grow_voice/voice/nlu/text_normalizer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TextNormalizer', () {
    final n = TextNormalizer.normalize;
    test('digit-by-digit phone numbers', () {
      expect(n('nine eight four five zero one two three four five'), '9845012345');
      expect(n('double nine eight four triple five'), '9984555');
      expect(n('ninety eight forty five zero one two three four five'), '9845012345');
      expect(n('98450 12345'), '98450 12345');
      expect(n('march 12 2026'), 'march 12 2026');
      expect(n('march twelve twenty twenty six'), 'march 12 2026');
    });
    test('quantities', () {
      expect(n('ten point five acres'), '10.5 acres');
      expect(n('two and a half acres'), '2.5 acres');
      expect(n('one hundred and twenty plants'), '120 plants');
      expect(n('twenty five percent'), '25 percent');
      expect(n('10%'), '10 percent');
      expect(n('two thousand twenty six'), '2026');
      expect(n('begur plot four'), 'begur plot 4');
    });
    test('keeps words and e-mails', () {
      expect(n('Ramesh, from Begur.'), 'ramesh from begur');
      expect(n('ramesh@gmail.com'), 'ramesh@gmail.com');
    });
  });

  group('Fuzzy', () {
    test('spoken plot names match CA names', () {
      expect(Fuzzy.score('begur plot 4', 'begur plot 4/CA-1'), greaterThan(0.85));
      expect(Fuzzy.score('begur plot 4', 'begur plot 3/CA-1'), lessThan(0.85));
      expect(Fuzzy.score('borewell', 'Bore well'), greaterThan(0.9));
      expect(Fuzzy.score('gopaal kumar', 'Gopal Kumar'), greaterThan(0.85));
    });
  });

  group('SpokenDateParser', () {
    final now = DateTime(2026, 12, 8);
    String? p(String s) {
      final r = SpokenDateParser.parse(TextNormalizer.normalize(s), now: now);
      return r == null ? null : SpokenDateParser.format(r.date);
    }

    test('formats', () {
      expect(p('12th of march 2026'), '12/03/2026');
      expect(p('march 12 2026'), '12/03/2026');
      expect(p('5 december'), '05/12/2026');
      expect(p('yesterday'), '07/12/2026');
      expect(p('twenty first june'), '21/06/2026');
      expect(p('03/04/2025'), '03/04/2025');
      expect(p('banana'), isNull);
    });
  });

  group('IntentParser', () {
    final p = IntentParser();
    Intent parse(String s, {String route = 'home', bool form = false}) =>
        p.parse(s, ctx: ParseContext(route: route, formActive: form));

    test('navigation', () {
      expect(parse('open assets').slots['screen'], 'assets');
      expect(parse('go to the farmers page').slots['screen'], 'farmers');
      expect(parse('take me to reports').slots['screen'], 'reports');
      expect(parse('home').slots['screen'], 'home');
    });
    test('search with screen', () {
      final i = parse('open the assets page and search for begur plot 4');
      expect(i.type, IntentType.search);
      expect(i['scope'], 'assets');
      expect(i['query'], 'begur plot 4');
      final f = parse('find farmer gopal kumar');
      expect(f.type, IntentType.search);
      expect(f['scope'], 'farmers');
      expect(f['query'], 'gopal kumar');
    });
    test('open entity', () {
      final i = parse('open begur plot 4');
      expect(i.type, IntentType.openEntity);
      expect(i['query'], 'begur plot 4');
    });
    test('creation flows keep inline details', () {
      final i = parse('add a new farmer named Ramesh mobile 9845012345');
      expect(i.type, IntentType.addFarmer);
      expect(i['rest'], contains('ramesh'));
      expect(parse('create asset').type, IntentType.addAsset);
    });
    test('raise alert', () {
      final i = parse('raise alert no fa on begur plot 4');
      expect(i.type, IntentType.raiseAlert);
      expect(i['alertType'], 'no fa');
      expect(i['asset'], 'begur plot 4');
      expect(parse('raise an alert').type, IntentType.raiseAlert);
    });
    test('questions', () {
      expect(parse('how many farmers do I have').type, IntentType.countQuery);
      final h = parse("what's the crop health of begur plot 4");
      expect(h.type, IntentType.intelligenceQuery);
      expect(h['kind'], 'cropHealth');
      expect(h['asset'], 'begur plot 4');
      expect(parse('weather at begur plot 4')['kind'], 'weather');
      expect(parse('who owns begur plot 4')['field'], 'owner');
      expect(parse('any alerts on begur plot 4').type, IntentType.alertsQuery);
    });
    test('sort and filter', () {
      expect(parse('sort by area max to min')['sort'], 'areaMaxMin');
      expect(parse('sort by name a to z')['sort'], 'nameAz');
      expect(parse('sort oldest first')['sort'], 'oldest');
      final f = parse('show only broccoli');
      expect(f.type, IntentType.filter);
      expect(f['value'], 'broccoli');
    });
    test('form control only on forms', () {
      expect(parse("what's left", form: true).type, IntentType.whatsLeft);
      expect(parse('submit', form: true).type, IntentType.submit);
      expect(parse('save as draft', form: true).type, IntentType.saveDraft);
      expect(parse('clear the village', form: true)['field'], 'village');
      expect(parse('use my current location', form: true).type, IntentType.useCurrentLocation);
      expect(parse('name ramesh gowda', form: true).type, IntentType.formFill);
    });
    test('fill task flow', () {
      expect(parse('fill task for begur plot 3 and cropin plot 1')['assets'], 'begur plot 3 and cropin plot 1');
      expect(parse('select all', route: 'fill_task').type, IntentType.selectAll);
      expect(parse('next', route: 'fill_task').type, IntentType.next);
    });
    test('wake phrase and politeness are ignored', () {
      expect(parse('hey grow please open tasks')['screen'], 'tasks');
      expect(parse('can you open reports please')['screen'], 'reports');
    });
  });
}
