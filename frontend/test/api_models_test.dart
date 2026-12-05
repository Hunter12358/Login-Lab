import 'package:flutter_test/flutter_test.dart';
import 'package:login_lab/core/models/api_models.dart';

void main() {
  test('dashboard model parses backend counters and events', () {
    final model = DashboardSummary.fromJson({
      'totalLoginEvents': 8,
      'successfulLogins': 2,
      'failedLoginAttempts': 4,
      'blockedAttempts': 2,
      'accountsCurrentlyLocked': 1,
      'recentEvents': [
        {
          'id': 'ev-1',
          'username': 'lab.admin',
          'eventType': 'login',
          'outcome': 'success',
          'reason': 'Authenticated',
          'sourceLabel': 'local',
          'isSimulation': false,
          'createdAt': '2026-01-01T00:00:00.000Z',
        },
      ],
      'simulationStatistics': {'totalComparisons': 3, 'totalAttempts': 10},
    });
    expect(model.totalLoginEvents, 8);
    expect(model.recentEvents.single.username, 'lab.admin');
    expect(model.simulationStatistics['totalComparisons'], 3);
  });

  test('security settings JSON round trips all policy fields', () {
    const value = SecuritySettings(
      rateLimitEnabled: true,
      accountLockoutEnabled: false,
      suspiciousLoginDetectionEnabled: true,
      maxFailedAttempts: 7,
      lockoutDurationMinutes: 8,
      rateLimitWindowSeconds: 9,
      maxRequestsPerWindow: 10,
    );
    final decoded = SecuritySettings.fromJson(value.toJson());
    expect(decoded.toJson(), value.toJson());
  });
}
