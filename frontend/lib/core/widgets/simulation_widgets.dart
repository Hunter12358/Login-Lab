import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/api_models.dart';
import '../theme/app_theme.dart';
import 'lab_widgets.dart';

/// Verdict banner plus the baseline / protected run panels. Shared by the
/// Attack lab result and the History detail page.
class ComparisonView extends StatelessWidget {
  const ComparisonView({super.key, required this.comparison});
  final SimulationComparison comparison;

  @override
  Widget build(BuildContext context) {
    final protectedRun = comparison.protectedRun;
    final accent = protectedRun.attackerSucceeded
        ? LabColors.red
        : protectedRun.overallOutcome == 'challenged'
        ? LabColors.amber
        : LabColors.green;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FadeSlideIn(
          child: Panel(
            child: Container(
              padding: const EdgeInsets.only(left: 14),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: accent, width: 3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('VERDICT', style: LabText.label(color: accent)),
                  const SizedBox(height: 7),
                  Text(
                    comparison.verdict,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    'Comparison ${comparison.id}',
                    style: LabText.code(size: 10.5, color: LabColors.dim),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, box) {
            final baseline = FadeSlideIn(
              delay: const Duration(milliseconds: 90),
              child: RunPanel(
                title: 'Baseline - Protections off',
                run: comparison.baseline,
              ),
            );
            final protectedPanel = FadeSlideIn(
              delay: const Duration(milliseconds: 180),
              child: RunPanel(
                title: 'Protected - Saved protections',
                run: comparison.protectedRun,
              ),
            );
            if (box.maxWidth > 760) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: baseline),
                  const SizedBox(width: 12),
                  Expanded(child: protectedPanel),
                ],
              );
            }
            return Column(
              children: [baseline, const SizedBox(height: 12), protectedPanel],
            );
          },
        ),
      ],
    );
  }
}

class RunPanel extends StatelessWidget {
  const RunPanel({super.key, required this.title, required this.run});
  final String title;
  final SimulationRun run;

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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Stat('attempts', run.attemptCount, LabColors.text),
            _Stat('blocked', run.blockedCount, LabColors.red),
            _Stat('challenged', run.challengedCount, LabColors.amber),
            _Stat('failed', run.failedCount, LabColors.muted),
            _Stat('success', run.successCount, LabColors.green),
          ],
        ),
        const SizedBox(height: 14),
        const Divider(height: 1),
        for (var i = 0; i < run.attempts.length; i++)
          _AttemptRow(attempt: run.attempts[i], index: i),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: LabColors.panel2,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: LabColors.line),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: LabText.code(
            size: 12,
            color: value == 0 ? LabColors.dim : color,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 6),
        Text(label.toUpperCase(), style: LabText.label(color: LabColors.dim)),
      ],
    ),
  );
}

class _AttemptRow extends StatelessWidget {
  const _AttemptRow({required this.attempt, required this.index});
  final SimulationAttempt attempt;
  final int index;

  @override
  Widget build(BuildContext context) {
    final a = attempt;
    final context2 = [
      a.deviceLabel,
      a.locationLabel,
    ].whereType<String>().where((s) => s.isNotEmpty).join('  ·  ');
    return FadeSlideIn(
      delay: Duration(milliseconds: math.min(index * 28, 520)),
      duration: const Duration(milliseconds: 320),
      offset: 6,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: LabColors.line)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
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
                            '${a.username}   ${a.passwordMasked}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LabText.code(
                              size: 11.5,
                              color: LabColors.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutcomeTag(a.outcome),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      a.reason,
                      style: const TextStyle(
                        color: LabColors.muted,
                        fontSize: 11.5,
                        height: 1.4,
                      ),
                    ),
                    if (context2.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        context2,
                        style: LabText.code(size: 10, color: LabColors.dim),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}