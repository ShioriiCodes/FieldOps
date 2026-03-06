// Basic smoke test: app builds without throwing.
// Note: Requires Supabase to be initialized (run full app via main() for real usage).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fieldops/app.dart';

void main() {
  testWidgets('FieldOpsApp builds', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: FieldOpsApp(),
      ),
    );
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
