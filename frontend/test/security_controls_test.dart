import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_lab/core/api/api_client.dart';
import 'package:login_lab/core/state/providers.dart';
import 'package:login_lab/features/security_controls/security_controls_page.dart';

void main() {
  testWidgets('security toggles and policy values are sent to the API', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final defaults = <String, dynamic>{
      'rateLimitEnabled': true,
      'accountLockoutEnabled': true,
      'suspiciousLoginDetectionEnabled': true,
      'maxFailedAttempts': 5,
      'lockoutDurationMinutes': 15,
      'rateLimitWindowSeconds': 60,
      'maxRequestsPerWindow': 10,
    };
    Map<String, dynamic>? patchBody;
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(jsonEncode(defaults), 200);
      }
      patchBody = jsonDecode(request.body) as Map<String, dynamic>;
      return http.Response(jsonEncode(patchBody), 200);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith(
            (ref) => ApiClient(
              client: client,
              tokenStore: ref.watch(tokenStoreProvider),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: SecurityControlsPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Switch), findsNWidgets(3));
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byType(Switch).at(i));
      await tester.pump();
    }
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '3');
    await tester.enterText(fields.at(1), '8');
    await tester.enterText(fields.at(2), '45');
    await tester.enterText(fields.at(3), '4');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(patchBody, {
      'rateLimitEnabled': false,
      'accountLockoutEnabled': false,
      'suspiciousLoginDetectionEnabled': false,
      'maxFailedAttempts': 3,
      'lockoutDurationMinutes': 8,
      'rateLimitWindowSeconds': 45,
      'maxRequestsPerWindow': 4,
    });
    expect(find.text('Security settings saved to the API.'), findsOneWidget);
  });

  testWidgets('invalid policy values are stopped before reaching the API', (
    tester,
  ) async {
    final settings = {
      'rateLimitEnabled': true,
      'accountLockoutEnabled': true,
      'suspiciousLoginDetectionEnabled': true,
      'maxFailedAttempts': 5,
      'lockoutDurationMinutes': 15,
      'rateLimitWindowSeconds': 60,
      'maxRequestsPerWindow': 10,
    };
    var patchCalls = 0;
    final client = MockClient((request) async {
      if (request.method == 'PATCH') patchCalls++;
      return http.Response(jsonEncode(settings), 200);
    });
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWith(
            (ref) => ApiClient(
              client: client,
              tokenStore: ref.watch(tokenStoreProvider),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: SecurityControlsPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(patchCalls, 0);
    expect(find.text('Enter a value from 1 to 20'), findsOneWidget);
  });
}
