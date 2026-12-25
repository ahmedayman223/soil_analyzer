import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:soil_analyzer/analysis_screen.dart';
import 'package:soil_analyzer/main.dart';

void main() {
  testWidgets('camera screen requires an image before submission', (
    tester,
  ) async {
    expect(const MyApp(), isA<Widget>());
    await tester.pumpWidget(const MaterialApp(home: AnalysisScreen()));
    expect(find.text('Gallery'), findsOneWidget);
    await tester.ensureVisible(find.text('Analyze Image'));
    await tester.tap(find.text('Analyze Image'));
    await tester.pump();
    expect(find.text('من فضلك اختر صورة أولاً'), findsOneWidget);
  });
}
