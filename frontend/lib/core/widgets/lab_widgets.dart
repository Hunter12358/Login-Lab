import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/api_models.dart';
import '../theme/app_theme.dart';

// ---------------------------------------------------------------------------
// Motion
// ---------------------------------------------------------------------------

/// Fades and lifts its child into place. Uses one controller with an Interval
/// for the delay (no timers), and does nothing when the OS asks for reduced
/// motion.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 420),
    this.offset = 14,
  });
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _curve;

  @override
  void initState() {
    super.initState();
    final total = widget.delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = widget.delay.inMilliseconds / total.inMilliseconds;
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return FadeTransition(
      opacity: _curve,
      child: AnimatedBuilder(
        animation: _curve,
        child: widget.child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, (1 - _curve.value) * widget.offset),
          child: child,
        ),
      ),
    );
  }
}

/// Integer that counts up to its value, and re-counts when the value changes.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount(this.value, {super.key, this.style});
  final int value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween<double>(begin: 0, end: value.toDouble()),
    duration: const Duration(milliseconds: 800),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => Text('${v.round()}', style: style),
  );
}

// ---------------------------------------------------------------------------
// Layout primitives
// ---------------------------------------------------------------------------

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.color = LabColors.muted});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: LabText.label(color: color),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 34});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: LabColors.green.withValues(alpha: .1),
      border: Border.all(color: LabColors.green.withValues(alpha: .55)),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Text(
      '>_',
      style: LabText.code(
        size: size * .38,
        color: LabColors.green,
        weight: FontWeight.w700,
      ),
    ),
  );
}

class PageHeader extends StatelessWidget {
  const PageHeader(
    this.title,
    this.subtitle, {
    super.key,
    this.trailing,
    this.eyebrow,
  });
  final String title, subtitle;
  final Widget? trailing;
  final String? eyebrow;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 28),
    child: LayoutBuilder(
      builder: (context, constraints) {
        final heading = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (eyebrow != null) ...[
              SectionLabel(eyebrow!, color: LabColors.green),
              const SizedBox(height: 10),
            ],
            Text(
              title,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                letterSpacing: -.6,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Text(
                subtitle,
                style: const TextStyle(
                  color: LabColors.muted,
                  fontSize: 13.5,
                  height: 1.5,
                ),
              ),
            ),
          ],
        );
        if (trailing == null) return heading;
        if (constraints.maxWidth < 560) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [heading, const SizedBox(height: 14), trailing!],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: heading),
            const SizedBox(width: 16),
            trailing!,
          ],
        );
      },
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.all(20),
    this.accent,
  });
  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsets padding;

  /// Optional 2px strip on the left edge (used for verdicts).
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    title!,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      letterSpacing: -.1,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            const SizedBox(height: 18),
          ],
          child,
        ],
      ),
    );
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: LabColors.panel,
        border: Border.all(color: LabColors.line),
        borderRadius: BorderRadius.circular(8),
      ),
      child: accent == null
          ? content
          : Stack(
              children: [
                content,
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 2,
                  child: ColoredBox(color: accent!),
                ),
              ],
            ),
    );
  }
}

/// Card that lifts slightly and brightens its border on hover.
class HoverCard extends StatefulWidget {
  const HoverCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final EdgeInsets padding;
  @override
  State<HoverCard> createState() => _HoverCardState();
}

class _HoverCardState extends State<HoverCard> {
  bool _hovered = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: _hovered ? LabColors.panel2 : LabColors.panel,
        border: Border.all(
          color: _hovered ? LabColors.lineStrong : LabColors.line,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: widget.child,
    ),
  );
}

/// Table-style row with a hairline divider and an animated hover background.
class HoverRow extends StatelessWidget {
  const HoverRow({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
  });
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: onTap,
      hoverColor: LabColors.panel2,
      child: Container(
        padding: padding,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: LabColors.line)),
        ),
        child: child,
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Metrics and states
// ---------------------------------------------------------------------------

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.count,
    this.secondary,
    this.color = LabColors.green,
  });
  final String label;
  final int count;
  final int? secondary;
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
              count,
              style: LabText.code(size: 32, weight: FontWeight.w500),
            ),
            if (secondary != null) ...[
              Text(
                '  /  ',
                style: LabText.code(size: 16, color: LabColors.dim),
              ),
              AnimatedCount(
                secondary!,
                style: LabText.code(size: 18, color: LabColors.muted),
              ),
            ],
          ],
        ),
      ],
    ),
  );
}

class LoadingBlock extends StatelessWidget {
  const LoadingBlock({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: 72),
    child: Center(
      child: SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2),
      ),
    ),
  );
}

class StatePanel extends StatelessWidget {
  const StatePanel({super.key, required this.message, this.retry});
  final String message;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) => FadeSlideIn(
    child: Panel(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(
              retry == null ? Icons.inbox_outlined : Icons.cloud_off_outlined,
              color: LabColors.dim,
              size: 28,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: LabColors.muted, height: 1.5),
            ),
            if (retry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: retry,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// Outcomes
// ---------------------------------------------------------------------------

Color outcomeColor(String outcome) => switch (outcome) {
  'success' => LabColors.green,
  'blocked' => LabColors.red,
  'challenged' => LabColors.amber,
  _ => LabColors.muted,
};

class OutcomeTag extends StatelessWidget {
  const OutcomeTag(this.outcome, {super.key});
  final String outcome;
  @override
  Widget build(BuildContext context) {
    final c = outcomeColor(outcome);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        ),
        const SizedBox(width: 7),
        Text(
          outcome.toUpperCase(),
          style: LabText.code(
            size: 10,
            color: c,
            weight: FontWeight.w700,
            letterSpacing: .9,
          ),
        ),
      ],
    );
  }
}

class SimulationVerdictTag extends StatelessWidget {
  const SimulationVerdictTag({
    super.key,
    required this.attackerSucceeded,
    required this.outcome,
  });
  final bool attackerSucceeded;
  final String outcome;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch ((attackerSucceeded, outcome)) {
      (true, _) => ('EXPOSED', LabColors.red),
      (_, 'blocked') => ('DEFENDED', LabColors.green),
      (_, 'challenged') => ('STEP-UP REQUIRED', LabColors.amber),
      _ => ('NO SUCCESS', LabColors.muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: .45)),
      ),
      child: Text(
        label,
        style: LabText.code(
          size: 9.5,
          color: color,
          weight: FontWeight.w700,
          letterSpacing: .9,
        ),
      ),
    );
  }
}

/// Stacked proportion bar built from real run counts; animates in.
class OutcomeBar extends StatelessWidget {
  const OutcomeBar({
    super.key,
    required this.success,
    required this.failed,
    required this.challenged,
    required this.blocked,
    this.height = 6,
  });
  final int success, failed, challenged, blocked;
  final double height;

  @override
  Widget build(BuildContext context) {
    final segments = <(int, Color)>[
      (blocked, LabColors.red),
      (failed, LabColors.dim),
      (challenged, LabColors.amber),
      (success, LabColors.green),
    ];
    final total = segments.fold<int>(0, (sum, s) => sum + s.$1);
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Container(
        height: height,
        color: LabColors.panel2,
        child: total == 0
            ? null
            : TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 800),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: t,
                    heightFactor: 1,
                    child: Row(
                      children: [
                        for (final s in segments)
                          if (s.$1 > 0)
                            Expanded(
                              flex: s.$1,
                              child: Container(
                                margin: const EdgeInsets.only(right: 1),
                                color: s.$2,
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Simulation views (shared by Attack lab and History detail)
// ---------------------------------------------------------------------------

class VerdictBanner extends StatelessWidget {
  const VerdictBanner({
    super.key,
    required this.verdict,
    required this.idLabel,
    required this.accent,
  });
  final String verdict, idLabel;
  final Color accent;
  @override
  Widget build(BuildContext context) => Panel(
    accent: accent,
    padding: const EdgeInsets.fromLTRB(22, 18, 20, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          verdict,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        Text(idLabel, style: LabText.code(size: 10.5, color: LabColors.dim)),
      ],
    ),
  );
}

class RunPanel extends StatelessWidget {
  const RunPanel({super.key, required this.run, required this.title});
  final SimulationRun run;
  final String title;

  Widget _stat(String text) =>
      Text(text, style: LabText.code(size: 11, color: LabColors.muted));

  @override
  Widget build(BuildContext context) => Panel(
    title: title,
    trailing: SimulationVerdictTag(
      attackerSucceeded: run.attackerSucceeded,
      outcome: run.overallOutcome,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutcomeBar(
          success: run.successCount,
          failed: run.failedCount,
          challenged: run.challengedCount,
          blocked: run.blockedCount,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 18,
          runSpacing: 6,
          children: [
            _stat('${run.attemptCount} attempts'),
            _stat('${run.blockedCount} blocked'),
            _stat('${run.challengedCount} challenged'),
            _stat('${run.successCount} succeeded'),
          ],
        ),
        const SizedBox(height: 16),
        AttemptTimeline(run.attempts),
      ],
    ),
  );
}

class AttemptTimeline extends StatelessWidget {
  const AttemptTimeline(this.attempts, {super.key});
  final List<SimulationAttempt> attempts;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < attempts.length; i++)
        FadeSlideIn(
          key: ValueKey('${attempts[i].attemptNumber}-$i'),
          delay: Duration(milliseconds: math.min(i, 14) * 28),
          duration: const Duration(milliseconds: 320),
          offset: 8,
          child: _AttemptRow(attempts[i]),
        ),
    ],
  );
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow(this.a);
  final SimulationAttempt a;

  @override
  Widget build(BuildContext context) {
    final context2 = [
      if (a.deviceLabel != null) a.deviceLabel!,
      if (a.locationLabel != null) a.locationLabel!,
    ].join('  ·  ');
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: outcomeColor(a.outcome), width: 2),
          bottom: const BorderSide(color: LabColors.line),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '${a.attemptNumber}'.padLeft(2, '0'),
              style: LabText.code(size: 11, color: LabColors.dim),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${a.username}  ${a.passwordMasked}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LabText.code(size: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutcomeTag(a.outcome),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  a.reason,
                  style: const TextStyle(
                    color: LabColors.muted,
                    fontSize: 11.5,
                    height: 1.4,
                  ),
                ),
                if (context2.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      context2,
                      style: const TextStyle(
                        color: LabColors.dim,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

Widget eventList(List<EventRecord> events) {
  if (events.isEmpty) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Text(
        'No events recorded yet.',
        style: TextStyle(color: LabColors.muted),
      ),
    );
  }
  return Column(
    children: [
      for (var i = 0; i < events.length; i++)
        _EventLine(events[i], last: i == events.length - 1),
    ],
  );
}

class _EventLine extends StatelessWidget {
  const _EventLine(this.e, {required this.last});
  final EventRecord e;
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: BoxDecoration(
      border: last
          ? null
          : const Border(bottom: BorderSide(color: LabColors.line)),
    ),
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
  );
}