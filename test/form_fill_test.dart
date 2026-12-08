import 'package:cropin_grow_voice/data/grow_repository.dart';
import 'package:cropin_grow_voice/forms/form_catalog.dart';
import 'package:cropin_grow_voice/forms/form_session.dart';
import 'package:cropin_grow_voice/voice/form_fill/field_extractor.dart';
import 'package:cropin_grow_voice/voice/form_fill/form_merger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final catalog = FormCatalog(GrowRepository());
  final x = FieldExtractor(now: DateTime(2026, 12, 8));
  Map<String, String> fields(String s, schema) => {for (final u in x.extract(s, schema).updates) u.key: u.value};

  group('Farmer form extraction', () {
    test('everything in one breath', () {
      final v = fields(
          'farmer name ramesh gowda mobile number nine eight four five zero one two three four five '
          'project gopal farm broccoli village begur district bengaluru urban pin code 560068 gender male',
          catalog.farmer);
      expect(v['farmerName'], 'Ramesh Gowda');
      expect(v['mobile'], '9845012345');
      expect(v['project'], 'Gopal Farm Broccoli');
      expect(v['village'], 'Begur');
      expect(v['district'], 'Bengaluru Urban');
      expect(v['pinCode'], '560068');
      expect(v['gender'], 'Male');
    });
    test('a name said before any label is taken, as doubtful', () {
      final r = x.extract('Suresh Patil phone 98450 12345 village begur', catalog.farmer);
      final name = r.updates.firstWhere((u) => u.key == 'farmerName');
      expect(name.value, 'Suresh Patil');
      expect(name.confidence, lessThan(0.75));
      expect(fields('for 9845012345 village begur', catalog.farmer).containsKey('farmerName'), isFalse);
    });
    test('natural sentence with fillers and no labels for phone', () {
      final v = fields("his name is Suresh Patil and um his number is 98450 12345, he's male, project is gopal task demo", catalog.farmer);
      expect(v['farmerName'], 'Suresh Patil');
      expect(v['mobile'], '9845012345');
      expect(v['gender'], 'Male');
      expect(v['project'], 'Gopal Task Demo');
    });
    test('label words inside values do not split them', () {
      final v = fields('address is 04 begur road hongasandra bengaluru', catalog.farmer);
      expect(v['formattedAddress'], '04 Begur Road Hongasandra Bengaluru');
      expect(v.containsKey('street'), isFalse);
    });
    test('short phone number is doubtful', () {
      final r = x.extract('mobile 98450 1234', catalog.farmer);
      final u = r.updates.firstWhere((u) => u.key == 'mobile');
      expect(u.confidence, lessThan(0.75));
      expect(u.note, contains('9 digits'));
    });
    test('email spoken form', () {
      expect(fields('email ramesh dot gowda at gmail dot com', catalog.farmer)['email'], 'ramesh.gowda@gmail.com');
    });
    test('date of birth', () {
      expect(fields('date of birth 12th march 1985', catalog.farmer)['dob'], '12/03/1985');
    });
    test('unknown project is reported, not guessed', () {
      final r = x.extract('project banana republic', catalog.farmer);
      expect(r.updates.where((u) => u.key == 'project'), isEmpty);
      expect(r.unmatched.single.key, 'project');
    });
  });

  group('Asset form extraction', () {
    test('label-less values', () {
      final v = fields('owned by gopal kumar 10 acres sandy loam bore well', catalog.asset);
      expect(v['belongsTo'], 'Gopal Kumar');
      expect(v['declaredArea'], '10');
      expect(v['declaredAreaUnit'], 'acre');
      expect(v['soilType'], 'Sandy Loam');
      expect(v['irrigationType'], 'Bore well');
    });
    test('hectares and additional info', () {
      final v = fields('area two point five hectares first stand count 1200 previous year crop paddy intercropping 25 percent', catalog.asset);
      expect(v['declaredArea'], '2.5');
      expect(v['declaredAreaUnit'], 'hectare');
      expect(v['firstStandCount'], '1200');
      expect(v['previousYearCrop'], 'Paddy');
      expect(v['intercropping'], '25');
    });
  });

  group('Alert form extraction', () {
    test('area, loss, comments', () {
      final v = fields('affected area 2 acres harvest loss 10 percent comments leaves turning yellow', catalog.alert);
      expect(v['affectedArea'], '2');
      expect(v['harvestLoss'], '10');
      expect(v['comments'], 'Leaves turning yellow');
    });
    test('no labels at all', () {
      final v = fields('about 3 acres affected and 20 percent loss', catalog.alert);
      expect(v['affectedArea'], '3');
      expect(v['harvestLoss'], '20');
    });
    test('impossible loss is doubtful', () {
      final u = x.extract('harvest loss 150 percent', catalog.alert).updates.single;
      expect(u.confidence, lessThan(0.75));
    });
  });

  group('FormMerger', () {
    late FormSession s;
    final m = FormMerger();
    setUp(() => s = FormSession(catalog.farmer));
    MergeReport say(String t, {double c = 0.9}) => m.apply(s, x.extract(t, s.schema), sttConfidence: c);

    test('fills, then reports repetition instead of re-filling', () {
      final r1 = say('name ramesh gowda village begur');
      expect(r1.filled.length, 2);
      final r2 = say('name ramesh gowda');
      expect(r2.repeated.single.field.key, 'farmerName');
      expect(r2.changedAnything, isFalse);
    });
    test('a doubtful value is confirmed by repeating it', () {
      say('village begur', c: 0.4);
      expect(s['village'].status, FieldStatus.doubtful);
      final r = say('village begur', c: 0.95);
      expect(r.confirmedByRepeat.single.field.key, 'village');
      expect(s['village'].status, FieldStatus.filled);
    });
    test('a different value without a cue is taken but flagged', () {
      say('mobile 9845012345');
      final r = say('mobile 9845012346');
      expect(s.value('mobile'), '9845012346');
      expect(s['mobile'].status, FieldStatus.doubtful);
      expect(r.doubtful.single.previous, '9845012345');
    });
    test('"change ... to" overwrites cleanly', () {
      say('village begur');
      final r = say('change village to hongasandra');
      expect(r.corrected.single.previous, 'Begur');
      expect(s.value('village'), 'Hongasandra');
      expect(s['village'].status, FieldStatus.filled);
    });
    test('typed values are never silently overwritten', () {
      s.setManual('village', 'Begur');
      final r = say('village hongasandra');
      expect(r.keptManual, hasLength(1));
      expect(s.value('village'), 'Begur');
    });
    test('missing required fields are tracked', () {
      say('name ramesh gowda mobile 9845012345');
      expect(s.missingRequired.map((f) => f.key), containsAll(['project', 'formattedAddress']));
    });
  });
}
