import 'package:emiel_billing/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App renders 5-tab navigation shell', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: EmielBillingApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Invoices'), findsOneWidget);
    expect(find.text('Services'), findsOneWidget);
    expect(find.text('Packages'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
