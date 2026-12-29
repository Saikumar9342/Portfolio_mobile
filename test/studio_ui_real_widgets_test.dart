import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/studio_ui/studio_ui_host.dart';
import '../lib/studio_ui/studio_ui_theme.dart';
import '../lib/widgets/gradient_card.dart';

void main() {
  testWidgets('verified configuration applies to actual app card and form theme', (tester) async {
    final json = jsonEncode({
      'schemaVersion':1,'revision':2,'publishedAt':'2026-12-28T10:00:00.000Z',
      'products':{'atom':{'radius':'square','cardStyle':'outlined','inputStyle':'outlined','buttonStyle':'outline'}},
    });
    await tester.pumpWidget(StudioUiHost(
      product:'atom', loader:() async => json,
      builder:(_,ui) => MaterialApp(
        theme: applyStudioUiTheme(ThemeData(), ui),
        home: const Scaffold(body: GradientCard(child:Text('Actual widget'))),
      ),
    ));
    await tester.pump();
    await tester.pump();
    final matching = find.byWidgetPredicate((w) => w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration as BoxDecoration).borderRadius == BorderRadius.zero &&
        (w.decoration as BoxDecoration).color == Colors.transparent);
    expect(matching, findsWidgets);
    final context = tester.element(find.text('Actual widget'));
    expect(Theme.of(context).inputDecorationTheme.filled, isFalse);
    expect(StudioUiHost.of(context).revision, 2);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
