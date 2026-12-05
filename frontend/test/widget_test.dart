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

  testWidgets('demo account action fills only the username', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginPage())),
    );
    final accountButton = find.text('Fill username').first;
    await tester.ensureVisible(accountButton);
    await tester.tap(accountButton);
    await tester.pump();
    expect(find.text('lab.admin'), findsWidgets);
    expect(find.text('Fill username'), findsNWidgets(2));
  });
}
