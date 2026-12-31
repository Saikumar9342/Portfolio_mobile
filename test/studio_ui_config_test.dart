import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import '../lib/studio_ui/studio_ui_config.dart';

String payload(Map<String,dynamic> products, {int revision = 1,
    String date = '2026-12-28T10:00:00.000Z'}) => jsonEncode({
  'schemaVersion':1, 'revision':revision, 'publishedAt':date,
  'products': products,
});
void main() {
  test('actual Studio v1 supported values and unavailable recognized options', () {
    final value = StudioUiSettings.parse(payload({
      'atom': {'radius':'square','cardStyle':'elevated','buttonStyle':'outline',
      'inputStyle':'filled','motion':'reduced','navigation':'dock'},
      'univault': {'buttonStyle':'solid'},
      'orbis': {'navigation':'mega'},
    }), 'atom');
    expect(value.revision, 1);
    expect(value.radius(24), 0);
    expect(value['cardStyle'], 'elevated');
    expect(value.unavailable, {'motion','navigation'});
    expect(value['motion'], isNull);
    expect(value.values.containsKey('navigation'), isFalse);
  });
  test('recognized expanded option is unavailable, not advertised as implemented', () {
    final value = StudioUiSettings.parse(payload({
      'univault': {'buttonStyle':'ghost','inputStyle':'pill','cardStyle':'outlined'},
    }), 'univault');
    expect(value.values, {'cardStyle':'outlined'});
    expect(value.unavailable, {'buttonStyle','inputStyle'});
  });
  test('reject arbitrary unknown fields, products, urls, and invalid timestamps', () {
    final hostile = [
      payload({'atom':{'css':'*{}'}}),
      payload({'lifeos':{}}),
      payload({'orbis':{'navigation':'javascript:evil'}}),
      payload({'atom':{'radius':10}}),
      payload({}, revision:0),
      payload({}, date:'2026-02-31T10:00:00.000Z'),
      payload({}, date:'2026-12-28'),
      '{"schemaVersion":1,"revision":1,"publishedAt":"2026-12-28T10:00:00.000Z","products":{},"secret":"private"}',
      '[]',
      List.filled(studioUiMaxLength + 1, 'a').join(),
    ];
    for (final bad in hostile) {
      expect(() => StudioUiSettings.parse(bad, 'atom'), throwsFormatException,
          reason: bad.length < 200 ? bad : 'oversized payload');
    }
  });
  test('foreign product additions cannot disable or alter own configuration', () {
    final value = StudioUiSettings.parse(payload({
      'atom': {'radius':'rounded'},
      'orbis': {'navigation':'new-variant','newField':'new-value'},
      'univault': {'buttonStyle':'solid'},
    }), 'atom');
    expect(value.values, {'radius':'rounded'});
    expect(value.unavailable, isEmpty);
    expect(() => StudioUiSettings.parse(payload({
      'atom':{'newField':'new-value'},
    }), 'atom'), throwsFormatException);
  });
  test('current Studio Orbis positions and overrides cannot break Atom', () {
    final value = StudioUiSettings.parse(payload({
      'atom': {'radius':'large','density':'tight','modalStyle':'wide'},
      'orbis': {'layout':'editorial-desk','sidebarToggleOffset':'12',
        'dashboardSectionOrder':'021','elementOverrides': {
          'gap': {'dashboard:desk-actions': '12'}
        }},
    }), 'atom');
    expect(value.radius(24), 20);
    expect(value.spacing(20), 14);
    expect(value.unavailable, {'modalStyle'});
    expect(value.values.containsKey('elementOverrides'), isFalse);
    expect(() => StudioUiSettings.parse(payload({
      'atom': {'elementOverrides': {'gap': {'dashboard:desk-actions':'12'}}},
    }), 'atom'), throwsFormatException);
  });
  test('empty map retains app defaults', () {
    final value = StudioUiSettings.parse(payload({'atom':{}}), 'atom');
    expect(value.values, isEmpty);
    expect(value.unavailable, isEmpty);
    expect(value.radius(24), 24);
    expect(const StudioUiSettings.defaults().revision, 0);
  });
}
