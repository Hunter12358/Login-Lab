typedef Json = Map<String, dynamic>;

DateTime? asDate(dynamic value) =>
    value == null ? null : DateTime.tryParse('$value');
int asInt(dynamic value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.displayName,
  });
  final String id, username, displayName;
  factory UserProfile.fromJson(Json j) => UserProfile(
    id: '${j['id'] ?? ''}',
    username: '${j['username'] ?? ''}',
    displayName: '${j['displayName'] ?? ''}',
  );
}

class LoginResult {
  const LoginResult(this.accessToken, this.user);
  final String accessToken;
  final UserProfile user;
  factory LoginResult.fromJson(Json j) => LoginResult(
    '${j['accessToken']}',
    UserProfile.fromJson(j['user'] as Json),
  );
}

class SecuritySettings {
  const SecuritySettings({
    required this.rateLimitEnabled,
    required this.accountLockoutEnabled,
    required this.suspiciousLoginDetectionEnabled,
    required this.maxFailedAttempts,
    required this.lockoutDurationMinutes,
    required this.rateLimitWindowSeconds,
    required this.maxRequestsPerWindow,
  });
  final bool rateLimitEnabled,
      accountLockoutEnabled,
      suspiciousLoginDetectionEnabled;
  final int maxFailedAttempts,
      lockoutDurationMinutes,
      rateLimitWindowSeconds,
      maxRequestsPerWindow;
  factory SecuritySettings.fromJson(Json j) => SecuritySettings(
    rateLimitEnabled: j['rateLimitEnabled'] == true,
    accountLockoutEnabled: j['accountLockoutEnabled'] == true,
    suspiciousLoginDetectionEnabled:
        j['suspiciousLoginDetectionEnabled'] == true,
    maxFailedAttempts: asInt(j['maxFailedAttempts']),
    lockoutDurationMinutes: asInt(j['lockoutDurationMinutes']),
    rateLimitWindowSeconds: asInt(j['rateLimitWindowSeconds']),
    maxRequestsPerWindow: asInt(j['maxRequestsPerWindow']),
  );
  Json toJson() => {
    'rateLimitEnabled': rateLimitEnabled,
    'accountLockoutEnabled': accountLockoutEnabled,
    'suspiciousLoginDetectionEnabled': suspiciousLoginDetectionEnabled,
    'maxFailedAttempts': maxFailedAttempts,
    'lockoutDurationMinutes': lockoutDurationMinutes,
    'rateLimitWindowSeconds': rateLimitWindowSeconds,
    'maxRequestsPerWindow': maxRequestsPerWindow,
  };
}

class EventRecord {
  const EventRecord({
    required this.id,
    required this.username,
    required this.eventType,
    required this.outcome,
    required this.reason,
    required this.sourceLabel,
    required this.isSimulation,
    required this.createdAt,
    this.ipAddress,
    this.simulationId,
  });
  final String id, username, eventType, outcome, reason, sourceLabel;
  final bool isSimulation;
  final DateTime? createdAt;
  final String? ipAddress, simulationId;
  factory EventRecord.fromJson(Json j) => EventRecord(
    id: '${j['id'] ?? ''}',
    username: '${j['username'] ?? '—'}',
    eventType: '${j['eventType'] ?? ''}',
    outcome: '${j['outcome'] ?? ''}',
    reason: '${j['reason'] ?? ''}',
    sourceLabel: '${j['sourceLabel'] ?? '—'}',
    isSimulation: j['isSimulation'] == true,
    createdAt: asDate(j['createdAt']),
    ipAddress: j['ipAddress'] as String?,
    simulationId: j['simulationId'] as String?,
  );
}

class EventPage {
  const EventPage(this.items, this.total, this.page, this.totalPages);
  final List<EventRecord> items;
  final int total, page, totalPages;
  factory EventPage.fromJson(Json j) => EventPage(
    ((j['items'] as List?) ?? [])
        .map((e) => EventRecord.fromJson(e as Json))
        .toList(),
    asInt(j['total']),
    asInt(j['page']),
    asInt(j['totalPages']),
  );
}

class DashboardSummary {
  const DashboardSummary(
    this.totalLoginEvents,
    this.successfulLogins,
    this.failedLoginAttempts,
    this.blockedAttempts,
    this.accountsCurrentlyLocked,
    this.recentEvents,
    this.simulationStatistics,
  );
  final int totalLoginEvents,
      successfulLogins,
      failedLoginAttempts,
      blockedAttempts,
      accountsCurrentlyLocked;
  final List<EventRecord> recentEvents;
  final Json simulationStatistics;
  factory DashboardSummary.fromJson(Json j) => DashboardSummary(
    asInt(j['totalLoginEvents']),
    asInt(j['successfulLogins']),
    asInt(j['failedLoginAttempts']),
    asInt(j['blockedAttempts']),
    asInt(j['accountsCurrentlyLocked']),
    ((j['recentEvents'] as List?) ?? [])
        .map((e) => EventRecord.fromJson(e as Json))
        .toList(),
    (j['simulationStatistics'] as Json?) ?? {},
  );
}

class SimulationAttempt {
  const SimulationAttempt(
    this.attemptNumber,
    this.attemptedAt,
    this.username,
    this.passwordMasked,
    this.outcome,
    this.protection,
    this.reason,
    this.challengeRequired,
    this.isApproved,
    this.deviceLabel,
    this.locationLabel,
  );
  final int attemptNumber;
  final DateTime? attemptedAt;
  final String username, passwordMasked, outcome, reason;
  final String? protection, deviceLabel, locationLabel;
  final bool challengeRequired, isApproved;
  factory SimulationAttempt.fromJson(Json j) => SimulationAttempt(
    asInt(j['attemptNumber']),
    asDate(j['attemptedAt']),
    '${j['username']}',
    '${j['passwordMasked']}',
    '${j['outcome']}',
    j['protection'] as String?,
    '${j['reason']}',
    j['challengeRequired'] == true,
    j['isApproved'] == true,
    j['deviceLabel'] as String?,
    j['locationLabel'] as String?,
  );
}

class SimulationRun {
  const SimulationRun(
    this.mode,
    this.overallOutcome,
    this.attackerSucceeded,
    this.attemptCount,
    this.successCount,
    this.failedCount,
    this.challengedCount,
    this.blockedCount,
    this.attempts,
    this.id,
  );
  final String mode, overallOutcome, id;
  final bool attackerSucceeded;
  final int attemptCount,
      successCount,
      failedCount,
      challengedCount,
      blockedCount;
  final List<SimulationAttempt> attempts;
  factory SimulationRun.fromJson(Json j) => SimulationRun(
    '${j['mode']}',
    '${j['overallOutcome']}',
    j['attackerSucceeded'] == true,
    asInt(j['attemptCount']),
    asInt(j['successCount']),
    asInt(j['failedCount']),
    asInt(j['challengedCount']),
    asInt(j['blockedCount']),
    ((j['attempts'] as List?) ?? [])
        .map((e) => SimulationAttempt.fromJson(e as Json))
        .toList(),
    '${j['id'] ?? ''}',
  );
}

class SimulationComparison {
  const SimulationComparison(
    this.id,
    this.scenario,
    this.createdAt,
    this.baseline,
    this.protectedRun,
    this.verdict,
  );
  final String id, scenario, verdict;
  final DateTime? createdAt;
  final SimulationRun baseline, protectedRun;
  factory SimulationComparison.fromJson(Json j) => SimulationComparison(
    '${j['id']}',
    '${j['scenario']}',
    asDate(j['createdAt']),
    SimulationRun.fromJson(j['baseline'] as Json),
    SimulationRun.fromJson(j['protected'] as Json),
    '${(j['summary'] as Json?)?['verdict'] ?? ''}',
  );
}

class HistoryItem {
  const HistoryItem(
    this.id,
    this.scenario,
    this.createdAt,
    this.baseline,
    this.protectedRun,
  );
  final String id, scenario;
  final DateTime? createdAt;
  final Json? baseline, protectedRun;
  factory HistoryItem.fromJson(Json j) => HistoryItem(
    '${j['id']}',
    '${j['scenario']}',
    asDate(j['createdAt']),
    j['baseline'] as Json?,
    j['protected'] as Json?,
  );
}

class HistoryPage {
  const HistoryPage(this.items, this.total, this.page, this.totalPages);
  final List<HistoryItem> items;
  final int total, page, totalPages;
  factory HistoryPage.fromJson(Json j) => HistoryPage(
    ((j['items'] as List?) ?? [])
        .map((e) => HistoryItem.fromJson(e as Json))
        .toList(),
    asInt(j['total']),
    asInt(j['page']),
    asInt(j['totalPages']),
  );
}

String formatDate(DateTime? date) =>
    date == null ? '—' : date.toLocal().toString().substring(0, 16);
