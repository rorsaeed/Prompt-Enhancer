import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:wan2gp_flutter/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: Wan2GPApp()));
    expect(find.text('Wan2GP Prompt Enhancer'), findsOneWidget);
  });
}
