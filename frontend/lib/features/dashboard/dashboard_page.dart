import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/api_models.dart';
import '../../core/state/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/lab_widgets.dart';

int _pct(int part, int whole) => whole == 0 ? 0 : (part * 100 / whole).round();

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  Widget _header(BuildContext context, WidgetRef ref) => PageHeader(
    'Security overview',
    'Live activity, active defenses and simulation outcomes from your local API.',
    eyebrow: 'Overview',
    trailing: Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        OutlinedButton.icon(
          onPressed: () {
            ref.invalidate(dashboardProvider);
            ref.invalidate(settingsProvider);
          },
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Refresh'),
        ),
        FilledButton.icon(
          onPressed: () => context.go('/lab'),
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: const Text('Run simulation'),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(dashboardProvider);
    return async.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_header(context, ref), const LoadingBlock()],
      ),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(context, ref),
          StatePanel(
            message: e.toString(),
            retry: () => ref.invalidate(dashboardProvider),
          ),
        ],
      ),
      data: (d) => _content(context, ref, d),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, DashboardSummary d) {
    final s = d.simulationStatistics;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, ref),
        FadeSlideIn(child: _kpiStrip(d)),
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 70),
          child: LayoutBuilder(
            builder: (context, c) {
              final outcomes = _OutcomePanel(stats: s);
              final scenarios = _ScenarioPanel(stats: s);
              if (c.maxWidth > 900) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: outcomes),
                    const SizedBox(width: 16),
                    Expanded(flex: 4, child: scenarios),
                  ],
                );
              }
              return Column(
                children: [outcomes, const SizedBox(height: 16), scenarios],
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 140),
          child: LayoutBuilder(
            builder: (context, c) {
              final posture = _PosturePanel(locked: d.accountsCurrentlyLocked);
              final feed = _LiveFeed(events: d.recentEvents);
              if (c.maxWidth > 900) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 4, child: posture),
                    const SizedBox(width: 16),
                    Expanded(flex: 6, child: feed),
                  ],
                );
              }
              return Column(
                children: [posture, const SizedBox(height: 16), feed],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _kpiStrip(DashboardSummary d) => LayoutBuilder(
    builder: (context, c) {
      final cols = c.maxWidth > 900
          ? 4
          : c.maxWidth > 480
          ? 2
          : 1;
      final total = d.totalLoginEvents;
      return Container(
        decoration: BoxDecoration(
          color: LabColors.line,
          border: Border.all(color: LabColors.line),
          borderRadius: BorderRadius.circular(8),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: GridView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 1,
              mainAxisSpacing: 1,
              mainAxisExtent: 140,
            ),
            children: [
              _Kpi(
                label: 'Login events',
                value: total,
                foot: 'All real authentication activity',
                color: LabColors.muted,
              ),
              _Kpi(
                label: 'Successful logins',
                value: d.successfulLogins,
                foot: '${_pct(d.successfulLogins, total)}% of login events',
                fraction: total == 0 ? 0 : d.successfulLogins / total,
                color: LabColors.green,
              ),
              _Kpi(
                label: 'Failed attempts',
                value: d.failedLoginAttempts,
                foot: '${_pct(d.failedLoginAttempts, total)}% of login events',
                fraction: total == 0 ? 0 : d.failedLoginAttempts / total,
                color: LabColors.amber,
              ),
              _Kpi(
                label: 'Blocked / locked',
                value: d.blockedAttempts,
                secondary: d.accountsCurrentlyLocked,
                foot: '${d.accountsCurrentlyLocked} accounts locked now',
                fraction: total == 0 ? 0 : d.blockedAttempts / total,
                color: d.blockedAttempts > 0 ? LabColors.red : LabColors.green,
              ),
            ],
          ),
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// KPI cell
// ---------------------------------------------------------------------------

class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.label,
    required this.value,
    required this.foot,
    required this.color,
    this.secondary,
    this.fraction,
  });
  final String label, foot;
  final int value;
  final int? secondary;
  final double? fraction;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    color: LabColors.panel,
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Expanded(child: SectionLabel(label)),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            AnimatedCount(
              value,
              style: LabText.code(size: 32, weight: FontWeight.w500),
            ),
            if (secondary != null) ...[
              Text('  /  ', style: LabText.code(size: 16, color: LabColors.dim)),
              AnimatedCount(
                secondary!,
                style: LabText.code(size: 18, color: LabColors.muted),
              ),
            ],
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              foot,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LabText.code(size: 10.5, color: LabColors.muted),
            ),
            const SizedBox(height: 8),
            _Meter(fraction: fraction, color: color),
          ],
        ),
      ],
    ),
  );
}

class _Meter extends StatelessWidget {
  const _Meter({required this.fraction, required this.color, this.height = 3});
  final double? fraction;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(2),
    child: Container(
      height: height,
      color: LabColors.panel2,
      child: fraction == null
          ? null
          : TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: fraction!.clamp(0.0, 1.0)),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) => Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: t,
                  heightFactor: 1,
                  child: ColoredBox(color: color),
                ),
              ),
            ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Attempt outcomes: segmented ring + legend
// ---------------------------------------------------------------------------

class _OutcomePanel extends StatelessWidget {
  const _OutcomePanel({required this.stats});
  final Json stats;

  @override
  Widget build(BuildContext context) {
    final total = asInt(stats['totalAttempts']);
    final blocked = asInt(stats['blockedAttempts']);
    final challenged = asInt(stats['challengedAttempts']);
    final failed = asInt(stats['failedAttempts']);
    final success = asInt(stats['successfulAttempts']);
    final segments = <(String, int, Color)>[
      ('Blocked', blocked, LabColors.red),
      ('Challenged', challenged, LabColors.amber),
      ('Failed', failed, LabColors.dim),
      ('Succeeded', success, LabColors.green),
    ];

    return Panel(
      title: 'Attempt outcomes',
      trailing: Text(
        '$total attempts',
        style: LabText.code(size: 11, color: LabColors.muted),
      ),
      child: total == 0
          ? const _Empty('No simulation attempts yet.')
          : LayoutBuilder(
              builder: (context, c) {
                final ring = _Ring(
                  segments: [for (final s in segments) (s.$2, s.$3)],
                  centerValue: _pct(blocked + challenged, total),
                );
                final legend = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final s in segments)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: s.$3,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: SectionLabel(s.$1)),
                            AnimatedCount(
                              s.$2,
                              style: LabText.code(size: 13),
                            ),
                            SizedBox(
                              width: 46,
                              child: Text(
                                '${_pct(s.$2, total)}%',
                                textAlign: TextAlign.right,
                                style: LabText.code(
                                  size: 11,
                                  color: LabColors.dim,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    const Text(
                      'Intercepted = blocked or challenged, counted across baseline and protected runs.',
                      style: TextStyle(
                        color: LabColors.dim,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ],
                );
                if (c.maxWidth > 420) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ring,
                      const SizedBox(width: 28),
                      Expanded(child: legend),
                    ],
                  );
                }
                return Column(
                  children: [
                    ring,
                    const SizedBox(height: 20),
                    SizedBox(width: double.infinity, child: legend),
                  ],
                );
              },
            ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.segments, required this.centerValue});
  final List<(int, Color)> segments;
  final int centerValue;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 176,
    height: 176,
    child: TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _RingPainter(segments, t)),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${(centerValue * t).round()}%',
                style: LabText.code(size: 30, weight: FontWeight.w500),
              ),
              const SizedBox(height: 4),
              const SectionLabel('Intercepted'),
            ],
          ),
        ],
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.segments, this.t);
  final List<(int, Color)> segments;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = LabColors.panel2;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint);

    final total = segments.fold<int>(0, (sum, s) => sum + s.$1);
    if (total == 0) return;
    const gap = 0.05;
    final limit = 2 * math.pi * t;
    var cursor = 0.0;
    for (final s in segments) {
      if (s.$1 <= 0) continue;
      final sweep = s.$1 / total * 2 * math.pi;
      final start = cursor + gap / 2;
      final end = math.min(cursor + sweep - gap / 2, limit);
      cursor += sweep;
      if (end <= start) continue;
      paint.color = s.$2;
      canvas.drawArc(rect, -math.pi / 2 + start, end - start, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.t != t || old.segments != segments;
}

// ---------------------------------------------------------------------------
// Scenario coverage
// ---------------------------------------------------------------------------

class _ScenarioPanel extends StatelessWidget {
  const _ScenarioPanel({required this.stats});
  final Json stats;

  static const _items = <(String, String, Color)>[
    ('brute_force', 'Brute force', LabColors.red),
    ('credential_stuffing', 'Credential stuffing', LabColors.amber),
    ('suspicious_login', 'Suspicious login', LabColors.green),
  ];

  Widget _kv(String label, String value) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Expanded(child: SectionLabel(label, color: LabColors.dim)),
        Text(value, style: LabText.code(size: 11.5, color: LabColors.muted)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final total = asInt(stats['totalComparisons']);
    final by = (stats['byScenario'] as Json?) ?? {};
    return Panel(
      title: 'Simulation activity',
      trailing: Text(
        '$total comparisons',
        style: LabText.code(size: 11, color: LabColors.muted),
      ),
      child: total == 0
          ? const _Empty('Run a simulation to see real results here.')
          : Column(
              children: [
                for (final item in _items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: item.$3,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item.$2,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            AnimatedCount(
                              asInt(by[item.$1]),
                              style: LabText.code(size: 13),
                            ),
                            SizedBox(
                              width: 46,
                              child: Text(
                                '${_pct(asInt(by[item.$1]), total)}%',
                                textAlign: TextAlign.right,
                                style: LabText.code(
                                  size: 11,
                                  color: LabColors.dim,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _Meter(
                          fraction: asInt(by[item.$1]) / total,
                          color: item.$3,
                          height: 5,
                        ),
                      ],
                    ),
                  ),
                const Divider(),
                _kv('Total runs', '${asInt(stats['totalRuns'])}'),
                _kv(
                  'Last simulation',
                  formatDate(asDate(stats['lastSimulationAt'])),
                ),
              ],
            ),
    );
  }
}

// ---------------------------------------------------------------------------
// Defense posture (reads the real saved settings)
// ---------------------------------------------------------------------------

class _PosturePanel extends ConsumerWidget {
  const _PosturePanel({required this.locked});
  final int locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(settingsProvider);
    final s = async.value;
    final active = s == null
        ? null
        : [
            s.rateLimitEnabled,
            s.accountLockoutEnabled,
            s.suspiciousLoginDetectionEnabled,
          ].where((v) => v).length;

    return Panel(
      title: 'Defense posture',
      trailing: active == null
          ? null
          : Text(
              '$active / 3 active',
              style: LabText.code(
                size: 11,
                color: active == 3 ? LabColors.green : LabColors.amber,
              ),
            ),
      child: async.when(
        loading: () => const SizedBox(
          height: 150,
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        error: (e, _) => const _Empty('Saved controls are unavailable.'),
        data: (v) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                for (final on in [
                  v.rateLimitEnabled,
                  v.accountLockoutEnabled,
                  v.suspiciousLoginDetectionEnabled,
                ])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 4,
                        decoration: BoxDecoration(
                          color: on ? LabColors.green : LabColors.panel2,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            _ControlRow(
              'Rate limiting',
              v.rateLimitEnabled,
              '${v.maxRequestsPerWindow} req / ${v.rateLimitWindowSeconds}s',
            ),
            _ControlRow(
              'Account lockout',
              v.accountLockoutEnabled,
              '${v.maxFailedAttempts} fails / ${v.lockoutDurationMinutes} min',
            ),
            _ControlRow(
              'Suspicious login',
              v.suspiciousLoginDetectionEnabled,
              'step-up challenge',
            ),
            const Divider(height: 28),
            Row(
              children: [
                Icon(
                  Icons.lock_clock_outlined,
                  size: 16,
                  color: locked > 0 ? LabColors.amber : LabColors.dim,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    locked == 0
                        ? 'No accounts are locked right now.'
                        : '$locked account${locked == 1 ? '' : 's'} locked right now.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: locked > 0 ? LabColors.amber : LabColors.muted,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/controls'),
                  child: const Text('Review'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ControlRow extends StatelessWidget {
  const _ControlRow(this.label, this.on, this.detail);
  final String label, detail;
  final bool on;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9),
    child: Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: on ? LabColors.green : LabColors.dim,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 2),
              Text(
                on ? detail : 'disabled',
                style: LabText.code(size: 10.5, color: LabColors.muted),
              ),
            ],
          ),
        ),
        Text(
          on ? 'ON' : 'OFF',
          style: LabText.code(
            size: 10,
            weight: FontWeight.w700,
            letterSpacing: 1,
            color: on ? LabColors.green : LabColors.dim,
          ),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Live feed: pulse strip + filterable event list
// ---------------------------------------------------------------------------

enum _Feed { all, real, simulated }

class _LiveFeed extends StatefulWidget {
  const _LiveFeed({required this.events});
  final List<EventRecord> events;
  @override
  State<_LiveFeed> createState() => _LiveFeedState();
}

class _LiveFeedState extends State<_LiveFeed> {
  _Feed _filter = _Feed.all;

  List<EventRecord> get _visible => switch (_filter) {
    _Feed.all => widget.events,
    _Feed.real => widget.events.where((e) => !e.isSimulation).toList(),
    _Feed.simulated => widget.events.where((e) => e.isSimulation).toList(),
  };

  @override
  Widget build(BuildContext context) {
    final events = widget.events;
    final simCount = events.where((e) => e.isSimulation).length;
    return Panel(
      title: 'Recent security events',
      trailing: Text(
        '${events.length} latest',
        style: LabText.code(size: 11, color: LabColors.muted),
      ),
      child: events.isEmpty
          ? const _Empty('No events recorded yet.')
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Pulse(events: events),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterChip(
                      label: 'All  ${events.length}',
                      selected: _filter == _Feed.all,
                      onTap: () => setState(() => _filter = _Feed.all),
                    ),
                    _FilterChip(
                      label: 'Real  ${events.length - simCount}',
                      selected: _filter == _Feed.real,
                      onTap: () => setState(() => _filter = _Feed.real),
                    ),
                    _FilterChip(
                      label: 'Simulated  $simCount',
                      selected: _filter == _Feed.simulated,
                      onTap: () => setState(() => _filter = _Feed.simulated),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.topCenter,
                      children: [...previous, ?current],
                    ),
                    child: KeyedSubtree(
                      key: ValueKey(_filter),
                      child: _list(_visible),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _list(List<EventRecord> items) {
    if (items.isEmpty) {
      return const SizedBox(
        width: double.infinity,
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 28),
          child: Text(
            'Nothing in this view.',
            textAlign: TextAlign.center,
            style: TextStyle(color: LabColors.muted),
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final e in items)
          HoverRow(
            onTap: () => context.go('/events'),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 30,
                  decoration: BoxDecoration(
                    color: outcomeColor(e.outcome),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${e.username} · ${e.sourceLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${e.eventType}  /  ${formatDate(e.createdAt)}',
                        style: LabText.code(size: 10.5, color: LabColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (e.isSimulation) ...[
                  Text(
                    'SIM',
                    style: LabText.code(
                      size: 9.5,
                      color: LabColors.amber,
                      weight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                OutcomeTag(e.outcome),
              ],
            ),
          ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? LabColors.green.withValues(alpha: .12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: selected
                ? LabColors.green.withValues(alpha: .55)
                : LabColors.line,
          ),
        ),
        child: Text(
          label,
          style: LabText.code(
            size: 11,
            color: selected ? LabColors.green : LabColors.muted,
            weight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ),
  );
}

/// One tick per recent event, oldest on the left, coloured by outcome.
class _Pulse extends StatelessWidget {
  const _Pulse({required this.events});
  final List<EventRecord> events;

  static const _slots = 10;

  @override
  Widget build(BuildContext context) {
    final ordered = events.reversed.take(_slots).toList().reversed.toList();
    final pad = _slots - ordered.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < _slots; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: i < pad
                      ? Container(
                          height: 28,
                          decoration: BoxDecoration(
                            border: Border.all(color: LabColors.line),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        )
                      : Tooltip(
                          message:
                              '${ordered[i - pad].username} · ${ordered[i - pad].eventType} · ${ordered[i - pad].outcome}',
                          child: FadeSlideIn(
                            delay: Duration(milliseconds: i * 45),
                            duration: const Duration(milliseconds: 320),
                            offset: 6,
                            child: Container(
                              height: 28,
                              decoration: BoxDecoration(
                                color: outcomeColor(
                                  ordered[i - pad].outcome,
                                ).withValues(alpha: .85),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('NEWEST', style: LabText.label(color: LabColors.dim, size: 9)),
            const Spacer(),
            Text('OLDER', style: LabText.label(color: LabColors.dim, size: 9)),
          ],
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 140,
    width: double.infinity,
    child: Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: LabColors.muted),
      ),
    ),
  );
}