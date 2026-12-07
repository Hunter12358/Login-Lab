import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/models/api_models.dart';
import '../../core/state/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/lab_widgets.dart';
import 'brute_force_replay.dart';
import 'credential_stuffing_replay.dart';
import 'suspicious_login_replay.dart';

class _Scenario {
  const _Scenario(this.key, this.title, this.detail, this.color);
  final String key, title, detail;
  final Color color;
}

const _scenarios = [
  _Scenario(
    'brute_force',
    'Brute force',
    'Repeated password guesses against one fictional account.',
    LabColors.red,
  ),
  _Scenario(
    'credential_stuffing',
    'Credential stuffing',
    'Reused fictional credentials across multiple accounts.',
    LabColors.amber,
  ),
  _Scenario(
    'suspicious_login',
    'Suspicious login',
    'A valid fictional login from an unfamiliar device.',
    LabColors.green,
  ),
];

class AttackLabPage extends ConsumerStatefulWidget {
  const AttackLabPage({super.key});
  @override
  ConsumerState<AttackLabPage> createState() => _AttackLabPageState();
}

class _AttackLabPageState extends ConsumerState<AttackLabPage> {
  String? _running;
  SimulationComparison? _result;
  String? _error;
  String? _failedScenario;
  GlobalKey _resultKey = GlobalKey();

  /// Every scenario now has a full-screen cinematic replay.
  bool _hasReplay(String scenario) =>
      scenario == 'brute_force' ||
      scenario == 'credential_stuffing' ||
      scenario == 'suspicious_login';

  Future<void> _showReplay(SimulationComparison c) => switch (c.scenario) {
    'credential_stuffing' => showCredentialStuffingReplay(context, c),
    'suspicious_login' => showSuspiciousLoginReplay(context, c),
    _ => showBruteForceReplay(context, c),
  };

  Future<void> _run(String scenario) async {
    setState(() {
      _running = scenario;
      _error = null;
      _failedScenario = null;
      _result = null;
    });
    try {
      final result = await ref.read(apiClientProvider).compare(scenario);
      if (mounted) {
        setState(() {
          _resultKey = GlobalKey();
          _result = result;
        });
        if (!MediaQuery.disableAnimationsOf(context) &&
            _hasReplay(scenario)) {
          _showReplay(result).then((_) => _scrollToResult());
        } else {
          _scrollToResult();
        }
      }
      ref.invalidate(dashboardProvider);
      ref.invalidate(historyProvider);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _failedScenario = scenario;
        });
      }
    } finally {
      if (mounted) setState(() => _running = null);
    }
  }

  void _scrollToResult() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _resultKey.currentContext;
      if (mounted && target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          alignment: .02,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const PageHeader(
        'Attack lab',
        'Run local scenarios and compare an unprotected baseline with your saved server-side protections.',
        eyebrow: 'Simulation',
      ),
      FadeSlideIn(
        child: Panel(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            children: [
              const Icon(Icons.info_outline, size: 18, color: LabColors.muted),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'Start with Brute force, compare the two result columns, then inspect the saved attempts and events. Scenarios use fictional accounts and send no external traffic.',
                  style: TextStyle(
                    color: LabColors.muted,
                    fontSize: 12.5,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => context.go('/controls'),
                icon: const Icon(Icons.tune, size: 16),
                label: const Text('Review controls'),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      LayoutBuilder(
        builder: (context, c) {
          final cards = [
            for (var i = 0; i < _scenarios.length; i++)
              FadeSlideIn(
                delay: Duration(milliseconds: 60 + i * 70),
                child: _scenarioCard(i, _scenarios[i]),
              ),
          ];
          if (c.maxWidth > 820) {
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < cards.length; i++) ...[
                    if (i > 0) const SizedBox(width: 16),
                    Expanded(child: cards[i]),
                  ],
                ],
              ),
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                cards[i],
              ],
            ],
          );
        },
      ),
      if (_error != null) ...[
        const SizedBox(height: 16),
        StatePanel(
          message: _error!,
          retry: _failedScenario == null ? null : () => _run(_failedScenario!),
        ),
      ],
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: animation.drive(
              Tween<Offset>(begin: const Offset(0, .02), end: Offset.zero),
            ),
            child: child,
          ),
        ),
        child: _result == null
            ? const SizedBox.shrink(key: ValueKey('none'))
            : KeyedSubtree(
                key: ValueKey(_result!.id),
                child: _comparison(_result!),
              ),
      ),
    ],
  );

  Widget _scenarioCard(int index, _Scenario s) => HoverCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: s.color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            SectionLabel('Scenario 0${index + 1}'),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          s.title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 17,
            letterSpacing: -.3,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          s.detail,
          style: const TextStyle(
            color: LabColors.muted,
            fontSize: 12.5,
            height: 1.5,
          ),
        ),
        const Spacer(),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _running == null ? () => _run(s.key) : null,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              child: _running == s.key
                  ? const SizedBox(
                      key: ValueKey('spin'),
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.play_arrow_rounded,
                      key: ValueKey('play'),
                      size: 18,
                    ),
            ),
            label: const Text('Run comparison'),
          ),
        ),
      ],
    ),
  );

  Widget _comparison(SimulationComparison c) {
    final prevented = !c.protectedRun.attackerSucceeded;
    final accent = !prevented
        ? LabColors.red
        : (c.protectedRun.overallOutcome == 'challenged'
              ? LabColors.amber
              : LabColors.green);
    return Column(
      key: _resultKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 40),
        PageHeader(
          '${c.scenario.replaceAll('_', ' ')} result',
          formatDate(c.createdAt),
          eyebrow: 'Result',
        ),
        VerdictBanner(
          verdict: c.verdict,
          idLabel: 'Comparison ${c.id}',
          accent: accent,
        ),
        if (_hasReplay(c.scenario)) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _showReplay(c),
            icon: const Icon(Icons.replay, size: 18),
            label: const Text('Watch attack replay'),
          ),
        ],
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, box) {
            final baseline = RunPanel(
              run: c.baseline,
              title: 'Baseline - Protections off',
            );
            final protectedPanel = RunPanel(
              run: c.protectedRun,
              title: 'Protected - Saved protections',
            );
            if (box.maxWidth > 760) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: baseline),
                  const SizedBox(width: 16),
                  Expanded(child: protectedPanel),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [baseline, const SizedBox(height: 16), protectedPanel],
            );
          },
        ),
      ],
    );
  }
}