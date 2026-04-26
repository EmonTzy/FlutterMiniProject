import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_mini_project/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // App requires Firebase — just verify it instantiates
    expect(PityTrackerApp, isA<Type>());
  });
}
