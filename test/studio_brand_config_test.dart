import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/studio_ui/studio_brand_config.dart';
import '../lib/studio_ui/studio_brand_theme.dart';
import '../lib/studio_ui/studio_ui_host.dart';

String _brand({String primary='#AC643A',String motion='reduced',int revision=3}) => jsonEncode({
  'schemaVersion':1,'revision':revision,'publishedAt':'2026-12-31T10:00:00.000Z',
  'products':{'atom':{'displayName':'Atom','description':'Portfolio studio',
    'iconKey':'atom','primaryColor':primary,'accentColor':'#D9B777','headingFont':'system','motion':motion}}
});
void main(){
  test('bounded Studio identity and accessible component colors',(){
    final data=StudioBrandSettings.parse(_brand());
    expect(data.displayName,'Atom');
    expect(data.primaryColor,'#AC643A');
    final base=ThemeData.dark();
    final next=applyStudioBrandTheme(base, data);
    expect(next.primaryColor,next.colorScheme.primary);
    expect(next.colorScheme.onPrimary,accessibleForeground(next.primaryColor));
    expect(applyStudioBrandTheme(base,const StudioBrandSettings.defaults()),same(base));
  });
  testWidgets('native host applies Studio identity without changing UI revision', (tester) async {
    await tester.pumpWidget(StudioUiHost(product:'atom',
      loader:() async => null, brandLoader:() async => _brand(),
      builder:(context,ui) {
        final brand = StudioUiHost.brandOf(context);
        return MaterialApp(theme:applyStudioBrandTheme(ThemeData.dark(),brand),
          home:Scaffold(body:Text(brand.displayName ?? 'Default')));
      }));
    await tester.pump();
    await tester.pump();
    expect(find.text('Atom'), findsOneWidget);
    final context = tester.element(find.text('Atom'));
    expect(StudioUiHost.of(context).revision, 0);
    expect(StudioUiHost.brandOf(context).revision, 3);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('reject arbitrary CSS, unknown motion and revision zero',(){
    for(final bad in [_brand(primary:'url(https://evil.test)'),_brand(motion:'custom'),_brand(revision:0)]){
      expect(()=>StudioBrandSettings.parse(bad),throwsFormatException);
    }
  });
}
