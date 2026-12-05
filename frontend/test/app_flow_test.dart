import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:login_lab/app/login_lab_app.dart';
import 'package:login_lab/core/api/api_client.dart';
import 'package:login_lab/core/state/providers.dart';

void main() {
  testWidgets(
    'auth redirect, authenticated navigation, simulation, logout and fresh session',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var loginCalls = 0;
      var comparisonCalls = 0;
      var authHeaderSeen = false;
      Map<String, dynamic>? comparisonResponse;
      final client = MockClient((request) async {
        if (request.url.path == '/api/auth/login' && request.method == 'POST') {
          loginCalls++;
          expect(jsonDecode(request.body), {
            'username': 'lab.admin',
            'password': 'test-password',
          });
          return http.Response(
            jsonEncode({
              'accessToken': 'session-token',
              'tokenType': 'Bearer',
              'user': {
                'id': 'user-1',
                'username': 'lab.admin',
                'displayName': 'Lab Administrator',
              },
            }),
            201,
          );
        }
        authHeaderSeen =
            request.headers['authorization'] == 'Bearer session-token';
        if (request.url.path == '/api/dashboard/summary') {
          return http.Response(
            jsonEncode({
              'totalLoginEvents': 0,
              'successfulLogins': 0,
              'failedLoginAttempts': 0,
              'blockedAttempts': 0,
              'accountsCurrentlyLocked': 0,
              'recentEvents': [],
              'simulationStatistics': {
                'totalComparisons': comparisonCalls,
                'totalRuns': comparisonCalls * 2,
                'totalAttempts': comparisonCalls * 2,
                'successfulAttempts': comparisonCalls,
                'failedAttempts': 0,
                'challengedAttempts': 0,
                'blockedAttempts': comparisonCalls,
                'byScenario': {'brute_force': comparisonCalls},
                'lastSimulationAt': comparisonCalls == 0
                    ? null
                    : '2026-01-01T00:00:00.000Z',
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/lab/simulations/compare') {
          comparisonCalls++;
          Map<String, dynamic> run(
            String mode,
            String outcome,
            bool succeeded,
          ) => {
            'id': '$mode-id',
            'mode': mode,
            'scenario': 'brute_force',
            'settingsSnapshot': {
              'rateLimitEnabled': true,
              'accountLockoutEnabled': true,
              'suspiciousLoginDetectionEnabled': true,
              'maxFailedAttempts': 5,
              'lockoutDurationMinutes': 15,
              'rateLimitWindowSeconds': 60,
              'maxRequestsPerWindow': 10,
            },
            'startedAt': '2026-01-01T00:00:00.000Z',
            'finishedAt': '2026-01-01T00:00:01.000Z',
            'overallOutcome': outcome,
            'attackerSucceeded': succeeded,
            'attemptCount': 1,
            'successCount': succeeded ? 1 : 0,
            'failedCount': 0,
            'challengedCount': 0,
            'blockedCount': succeeded ? 0 : 1,
            'attempts': [
              {
                'id': 'attempt-$mode',
                'attemptNumber': 1,
                'attemptedAt': '2026-01-01T00:00:00.000Z',
                'username': 'lab.user',
                'passwordMasked': '••••••••',
                'outcome': outcome,
                'protection': succeeded ? null : 'account_lockout',
                'reason': 'Local isolated fixture result.',
                'isApproved': succeeded,
                'challengeRequired': false,
                'deviceLabel': null,
                'locationLabel': null,
              },
            ],
          };
          comparisonResponse = {
            'id': 'comparison-1',
            'scenario': 'brute_force',
            'createdAt': '2026-01-01T00:00:00.000Z',
            'baseline': run('baseline', 'success', true),
            'protected': run('protected', 'blocked', false),
            'summary': {
              'baselineSucceeded': true,
              'protectedSucceeded': false,
              'protectedPreventedAuthentication': true,
              'outcomeChanged': true,
              'verdict': 'Protected run prevented the simulated attacker from authenticating.',
            },
          };
          return http.Response(
            jsonEncode(comparisonResponse),
            201,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path == '/api/events') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'event-1',
                  'username': 'lab.user',
                  'eventType': 'simulation',
                  'outcome': 'blocked',
                  'reason': 'Local isolated fixture result.',
                  'sourceLabel': 'simulation:brute_force:protected',
                  'ipAddress': null,
                  'isSimulation': true,
                  'simulationId': 'comparison-1',
                  'createdAt': '2026-01-01T00:00:01.000Z',
                },
              ],
              'total': 1,
              'page': 1,
              'limit': 20,
              'totalPages': 1,
            }),
            200,
          );
        }
        if (request.url.path == '/api/lab/simulations' &&
            request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'items': [
                {
                  'id': 'comparison-1',
                  'scenario': 'brute_force',
                  'createdAt': '2026-01-01T00:00:00.000Z',
                  'baseline': {
                    'overallOutcome': 'success',
                    'attackerSucceeded': true,
                    'attemptCount': 1,
                    'successCount': 1,
                    'failedCount': 0,
                    'challengedCount': 0,
                    'blockedCount': 0,
                  },
                  'protected': {
                    'overallOutcome': 'blocked',
                    'attackerSucceeded': false,
                    'attemptCount': 1,
                    'successCount': 0,
                    'failedCount': 0,
                    'challengedCount': 0,
                    'blockedCount': 1,
                  },
                },
              ],
              'total': 1,
              'page': 1,
              'limit': 10,
              'totalPages': 1,
            }),
            200,
          );
        }
        if (request.url.path == '/api/lab/simulations/comparison-1') {
          return http.Response(
            jsonEncode(comparisonResponse),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response('{}', 404);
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
          child: const LoginLabApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Welcome back'),
        findsOneWidget,
      ); // Deep link to dashboard redirects when signed out.

      final inputs = find.byType(TextFormField);
      await tester.enterText(inputs.at(0), 'lab.admin');
      await tester.enterText(inputs.at(1), 'test-password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(loginCalls, 1);
      expect(authHeaderSeen, isTrue);
      expect(find.text('Security overview'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.science_outlined).first);
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Run local scenarios and compare an unprotected baseline with your saved server-side protections.',
        ),
        findsOneWidget,
      );
      final runButton = find.text('Run comparison').first;
      await tester.ensureVisible(runButton);
      await tester.tap(runButton);
      await tester.pumpAndSettle();
      expect(comparisonCalls, 1);
      expect(
        find.textContaining('Protected run prevented the simulated attacker'),
        findsOneWidget,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((t) => t.data)
            .join(' | '),
      );
      expect(find.text('Baseline - Protections off'), findsOneWidget);
      expect(find.text('Protected - Saved protections'), findsOneWidget);

      final nav = find.byType(NavigationRail).first;
      await tester.tap(
        find.descendant(
          of: nav,
          matching: find.byIcon(Icons.receipt_long_outlined),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('lab.user'), findsOneWidget);
      expect(find.text('simulation:brute_force:protected'), findsOneWidget);
      await tester.tap(find.text('lab.user'));
      await tester.pumpAndSettle();
      expect(find.text('Local isolated fixture result.'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(of: nav, matching: find.byIcon(Icons.history)),
      );
      await tester.pumpAndSettle();
      expect(find.text('brute force'), findsOneWidget);
      await tester.tap(find.text('brute force'));
      await tester.pumpAndSettle();
      expect(find.text('Comparison detail'), findsWidgets);
      expect(find.textContaining('lab.user'), findsNWidgets(2));

      await tester.tap(
        find.descendant(
          of: nav,
          matching: find.byIcon(Icons.grid_view_outlined),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 comparisons'), findsOneWidget);
      expect(find.text('Security overview'), findsWidgets);

      await tester.tap(find.byTooltip('Sign out'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      expect(find.text('Security overview'), findsNothing);
    },
  );
}
