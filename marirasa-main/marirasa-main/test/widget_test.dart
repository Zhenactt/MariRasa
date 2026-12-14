import 'package:flutter_test/flutter_test.dart';
import 'package:ui_marirasa/main.dart';

void main() {
  testWidgets('MariRasa app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MariRasaApp());

    // Verify welcome screen text is present.
    expect(find.text('Selamat Datang👋'), findsOneWidget);
  });
}
