// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mehfil_app/app.dart';
import 'package:mehfil_app/core/config/env.dart';

void main() {
  testWidgets('App renders SplashScreen and navigates to HomePlaceholderScreen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: MehfilApp()));

    // SplashScreen renders app name and loading indicator initially
    expect(find.text(Env.appName), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    // Advance past the 2-second splash delay and settle GoRouter navigation
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    // HomePlaceholderScreen renders with expected Phase 0 content and API URL
    expect(find.text('Phase 0 Setup Complete'), findsOneWidget);
    expect(find.text('API Base URL:\n${Env.apiBaseUrl}'), findsOneWidget);
  });
}
