import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/api_models.dart';
import '../../core/state/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/lab_widgets.dart';

class EventLogsPage extends ConsumerStatefulWidget {
  const EventLogsPage({super.key});
  @override
  ConsumerState<EventLogsPage> createState() => _EventLogsPageState();
}

class _EventLogsPageState extends ConsumerState<EventLogsPage> {
  int page = 1;
  String? type, outcome;
  bool? simulation;

  @override
  Widget build(BuildContext context) {
    final query = EventQuery(page, type, outcome, simulation);
    final result = ref.watch(eventsProvider(query));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
          'Event logs',
          'Review real authentication activity and clearly marked simulation events.',
          eyebrow: 'Audit',
        ),
        FadeSlideIn(
          child: Panel(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 14,
              runSpacing: 14,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                _Filter<String?>(
                  label: 'Event type',
                  value: type,
                  options: const [
                    null,
                    'login',
                    'account_lockout',
                    'rate_limit',
                    'simulation',
                  ],
                  display: (v) =>
                      v == null ? 'All types' : v.replaceAll('_', ' '),
                  onChanged: (v) => setState(() {
                    type = v;
                    page = 1;
                  }),
                ),
                _Filter<String?>(
                  label: 'Outcome',
                  value: outcome,
                  options: const [
                    null,
                    'success',
                    'failure',
                    'challenged',
                    'blocked',
                  ],
                  display: (v) => v ?? 'All outcomes',
                  onChanged: (v) => setState(() {
                    outcome = v;
                    page = 1;
                  }),
                ),
                _Filter<bool?>(
                  label: 'Source',
                  value: simulation,
                  options: const [null, false, true],
                  display: (v) => v == null
                      ? 'All activity'
                      : (v ? 'Simulated' : 'Real'),
                  onChanged: (v) => setState(() {
                    simulation = v;
                    page = 1;
                  }),
                ),
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(eventsProvider(query)),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Refresh'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        result.when(
          loading: () => const LoadingBlock(),
          error: (e, _) => StatePanel(
            message: e.toString(),
            retry: () => ref.invalidate(eventsProvider(query)),
          ),
          data: (data) => LayoutBuilder(
            builder: (context, box) {
              final wide = box.maxWidth > 820;
              return Panel(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    if (wide) _tableHead(),
                    if (data.items.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(36),
                        child: Text(
                          'No events match these filters.',
                          style: TextStyle(color: LabColors.muted),
                        ),
                      )
                    else
                      for (var i = 0; i < data.items.length; i++)
                        FadeSlideIn(
                          key: ValueKey(data.items[i].id),
                          delay: Duration(milliseconds: i * 18),
                          duration: const Duration(milliseconds: 300),
                          offset: 6,
                          child: _row(data.items[i], wide),
                        ),
                    _pager(data),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _tableHead() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
    decoration: const BoxDecoration(
      color: LabColors.panel2,
      border: Border(bottom: BorderSide(color: LabColors.line)),
    ),
    child: const Row(
      children: [
        SizedBox(width: 150, child: SectionLabel('Time')),
        Expanded(flex: 2, child: SectionLabel('Account')),
        SizedBox(width: 130, child: SectionLabel('Event')),
        Expanded(flex: 3, child: SectionLabel('Source')),
        SizedBox(width: 110, child: SectionLabel('Outcome')),
      ],
    ),
  );

  Widget _pager(EventPage data) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            '${data.total} records',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LabText.code(size: 11, color: LabColors.muted),
          ),
        ),
        IconButton(
          onPressed: page > 1 ? () => setState(() => page--) : null,
          visualDensity: VisualDensity.compact,
          tooltip: 'Previous page',
          icon: const Icon(Icons.chevron_left, size: 20),
        ),
        Text(
          '${data.page} / ${data.totalPages == 0 ? 1 : data.totalPages}',
          style: LabText.code(size: 11),
        ),
        IconButton(
          onPressed: page < data.totalPages
              ? () => setState(() => page++)
              : null,
          visualDensity: VisualDensity.compact,
          tooltip: 'Next page',
          icon: const Icon(Icons.chevron_right, size: 20),
        ),
      ],
    ),
  );

  Widget _row(EventRecord e, bool wide) => HoverRow(
    onTap: () => _showDetail(e),
    child: wide
        ? Row(
            children: [
              SizedBox(
                width: 150,
                child: Text(
                  formatDate(e.createdAt),
                  style: LabText.code(size: 11.5, color: LabColors.muted),
                ),
              ),
              Expanded(
                flex: 2,
                child: Row(
                  children: [
                    if (e.isSimulation)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          'SIM',
                          style: LabText.code(
                            size: 9.5,
                            color: LabColors.amber,
                            weight: FontWeight.w700,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                    Flexible(
                      child: Text(
                        e.username,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 130,
                child: Text(
                  e.eventType,
                  style: LabText.code(size: 11.5, color: LabColors.muted),
                ),
              ),
              Expanded(
                flex: 3,
                child: Text(
                  e.sourceLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LabText.code(size: 11.5, color: LabColors.muted),
                ),
              ),
              SizedBox(width: 110, child: OutcomeTag(e.outcome)),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      e.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  OutcomeTag(e.outcome),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    e.eventType,
                    style: LabText.code(size: 11, color: LabColors.muted),
                  ),
                  Text(
                    e.sourceLabel,
                    style: LabText.code(size: 11, color: LabColors.muted),
                  ),
                  Text(
                    formatDate(e.createdAt),
                    style: LabText.code(size: 10.5, color: LabColors.dim),
                  ),
                ],
              ),
            ],
          ),
  );

  void _showDetail(EventRecord event) => showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Row(
        children: [
          Expanded(
            child: Text(
              event.eventType.replaceAll('_', ' '),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          OutcomeTag(event.outcome),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detail('Account', event.username),
            _detail('Reason', event.reason),
            _detail('Source', event.sourceLabel, mono: true),
            _detail('Created', formatDate(event.createdAt), mono: true),
            _detail('Address', event.ipAddress ?? 'Not recorded', mono: true),
            _detail('Simulation', event.isSimulation ? 'Yes' : 'No'),
            if (event.simulationId != null)
              _detail('Simulation ID', event.simulationId!, mono: true),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Widget _detail(String label, String value, {bool mono = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 104,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: SectionLabel(label),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: mono
                ? LabText.code(size: 12)
                : const TextStyle(fontSize: 13, height: 1.45),
          ),
        ),
      ],
    ),
  );
}

class _Filter<T> extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.value,
    required this.options,
    required this.display,
    required this.onChanged,
  });
  final String label;
  final T value;
  final List<T> options;
  final String Function(T) display;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionLabel(label),
        const SizedBox(height: 7),
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: LabColors.bg,
            border: Border.all(color: LabColors.line),
            borderRadius: BorderRadius.circular(6),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isExpanded: true,
              dropdownColor: LabColors.panel2,
              borderRadius: BorderRadius.circular(6),
              icon: const Icon(
                Icons.expand_more,
                size: 18,
                color: LabColors.muted,
              ),
              style: TextStyle(
                fontSize: 13,
                color: LabColors.text,
                fontFamily: LabText.sans,
                fontFamilyFallback: LabText.sansFallback,
              ),
              items: [
                for (final o in options)
                  DropdownMenuItem<T>(
                    value: o,
                    child: Text(
                      display(o),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    ),
  );
}