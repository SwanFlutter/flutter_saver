// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_saver_example/main.dart';

void main() {
  testWidgets('renders the flutter_saver example home', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // The home page shows the demo buttons.
    expect(find.text('flutter_saver example'), findsOneWidget);
    expect(find.text('Save local bytes → Downloads'), findsOneWidget);
    expect(find.text('Save text file → Downloads'), findsOneWidget);
    expect(find.text('Save bundled asset → Downloads'), findsOneWidget);
    expect(find.text('Show platform version'), findsOneWidget);
  });
}
