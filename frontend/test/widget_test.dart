import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:login_lab/features/auth/login_page.dart';

void main() {
  testWidgets('login form validates required credentials', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginPage())),
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your username'), findsWidgets);
    expect(find.text('Enter your password'), findsWidgets);
  });

  testWidgets('only the verified demo account is offered', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginPage())),
    );
    expect(find.text('lab.admin'), findsOneWidget);
    expect(find.text('lab.user'), findsNothing);
    final accountButton = find.text('lab.admin');
    await tester.ensureVisible(accountButton);
    await tester.tap(accountButton);
    await tester.pump();
    expect(
      tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .first
          .controller
          ?.text,
      'lab.admin',
    );
    expect(
      tester
          .widgetList<TextFormField>(find.byType(TextFormField))
          .last
          .controller
          ?.text,
      isEmpty,
    );
  });
}
