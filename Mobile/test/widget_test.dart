// Smoke test: the app boots and shows the dashboard shell with its nav tabs.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_luggage/main.dart';

void main() {
  testWidgets('App boots into the dashboard shell with a nav bar',
      (tester) async {
    await tester.pumpWidget(const SmartLuggageApp());
    await tester.pump();

    // Dashboard hero title (unique to the Status screen's app bar).
    expect(find.text('Smart Luggage'), findsOneWidget);
    // The three-tab bottom navigation is present.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
  });
}
