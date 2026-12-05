import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/api_models.dart';
import '../../core/state/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/lab_widgets.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});
  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  int page = 1;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(historyProvider(page));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
          'Simulation history',
          'Reopen prior baseline and protected comparisons.',
          eyebrow: 'Archive',
        ),
        data.when(
          loading: () => const LoadingBlock(),
          error: (e, _) => StatePanel(
            message: e.toString(),
            retry: () => ref.invalidate(historyProvider(page)),
          ),
          data: (history) => Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                if (history.items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(40),
                    child: Text(
                      'No simulations have been run yet.',
                      style: TextStyle(color: LabColors.muted),
                    ),
                  )
                else
                  for (var i = 0; i < history.items.length; i++)
                    FadeSlideIn(
                      key: ValueKey(history.items[i].id),
                      delay: Duration(milliseconds: i * 40),
                      duration: const Duration(milliseconds: 320),
                      offset: 8,
                      child: _item(history.items[i]),
                    ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${history.total} comparisons',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LabText.code(size: 11, color: LabColors.muted),
                        ),
                      ),
                      IconButton(
                        onPressed: page > 1
                            ? () => setState(() => page--)
                            : null,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Previous page',
                        icon: const Icon(Icons.chevron_left, size: 20),
                      ),
                      Text(
                        '${history.page} / ${history.totalPages == 0 ? 1 : history.totalPages}',
                        style: LabText.code(size: 11),
                      ),
                      IconButton(
                        onPressed: page < history.totalPages
                            ? () => setState(() => page++)
                            : null,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Next page',
                        icon: const Icon(Icons.chevron_right, size: 20),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _item(HistoryItem item) => HoverRow(
    onTap: () => context.go('/history/${item.id}'),
    padding: const EdgeInsets.all(20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                item.scenario.replaceAll('_', ' '),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                ),
              ),
            ),
            Text(
              formatDate(item.createdAt),
              style: LabText.code(size: 11, color: LabColors.muted),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.chevron_right, size: 18, color: LabColors.dim),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 36,
          runSpacing: 12,
          children: [
            _mini('Baseline', item.baseline),
            _mini('Protected', item.protectedRun),
          ],
        ),
      ],
    ),
  );

  Widget _mini(String title, Json? run) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel(title, color: LabColors.dim),
      const SizedBox(height: 6),
      if (run == null)
        const Text('—', style: TextStyle(color: LabColors.muted))
      else
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SimulationVerdictTag(
              attackerSucceeded: run['attackerSucceeded'] == true,
              outcome: '${run['overallOutcome']}',
            ),
            const SizedBox(width: 10),
            Text(
              '${asInt(run['attemptCount'])} attempts',
              style: LabText.code(size: 11, color: LabColors.muted),
            ),
          ],
        ),
    ],
  );
}

class HistoryDetailPage extends ConsumerWidget {
  const HistoryDetailPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(simulationProvider(id));
    return result.when(
      loading: () => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            'Comparison detail',
            'Saved attempt timelines and outcomes.',
            eyebrow: 'Archive',
          ),
          LoadingBlock(),
        ],
      ),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            'Comparison detail',
            'Saved attempt timelines and outcomes.',
            eyebrow: 'Archive',
          ),
          StatePanel(
            message: e.toString(),
            retry: () => ref.invalidate(simulationProvider(id)),
          ),
        ],
      ),
      data: (comparison) {
        final prevented = !comparison.protectedRun.attackerSucceeded;
        final accent = !prevented
            ? LabColors.red
            : (comparison.protectedRun.overallOutcome == 'challenged'
                  ? LabColors.amber
                  : LabColors.green);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              'Comparison detail',
              '${comparison.scenario.replaceAll('_', ' ')}  ·  ${formatDate(comparison.createdAt)}',
              eyebrow: 'Archive',
              trailing: TextButton.icon(
                onPressed: () => context.go('/history'),
                icon: const Icon(Icons.arrow_back, size: 16),
                label: const Text('Back to history'),
              ),
            ),
            FadeSlideIn(
              child: VerdictBanner(
                verdict: comparison.verdict,
                idLabel: 'ID ${comparison.id}',
                accent: accent,
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, box) {
                final baseline = RunPanel(
                  run: comparison.baseline,
                  title: 'Baseline - Protections off',
                );
                final protectedPanel = RunPanel(
                  run: comparison.protectedRun,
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
                  children: [
                    baseline,
                    const SizedBox(height: 16),
                    protectedPanel,
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}