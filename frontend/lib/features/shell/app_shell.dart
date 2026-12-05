import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/lab_widgets.dart';

class _NavItem {
  const _NavItem(
    this.path,
    this.label,
    this.shortLabel,
    this.icon, [
    this.selectedIcon,
  ]);
  final String path, label, shortLabel;
  final IconData icon;
  final IconData? selectedIcon;
}

const _items = [
  _NavItem(
    '/dashboard',
    'Overview',
    'Overview',
    Icons.grid_view_outlined,
    Icons.grid_view,
  ),
  _NavItem(
    '/lab',
    'Attack lab',
    'Lab',
    Icons.science_outlined,
    Icons.science,
  ),
  _NavItem('/controls', 'Security controls', 'Controls', Icons.tune),
  _NavItem(
    '/events',
    'Event logs',
    'Events',
    Icons.receipt_long_outlined,
    Icons.receipt_long,
  ),
  _NavItem('/history', 'Simulation history', 'History', Icons.history),
];

/// Persistent chrome (sidebar + top bar). Pages swap inside [child].
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.child, required this.location});
  final Widget child;
  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    if (user == null) return const SizedBox.shrink();

    var index = _items.indexWhere((i) => location.startsWith(i.path));
    if (index < 0) index = 0;
    final title = location.startsWith('/history/')
        ? 'Comparison detail'
        : _items[index].label;

    return LayoutBuilder(
      builder: (context, box) {
        final compact = box.maxWidth < 900;

        final rail = Container(
          decoration: const BoxDecoration(
            color: LabColors.panel,
            border: Border(right: BorderSide(color: LabColors.line)),
          ),
          child: NavigationRail(
            extended: !compact,
            minExtendedWidth: 232,
            selectedIndex: index,
            onDestinationSelected: (i) => context.go(_items[i].path),
            labelType: compact
                ? NavigationRailLabelType.selected
                : NavigationRailLabelType.none,
            leading: Padding(
              padding: EdgeInsets.fromLTRB(
                compact ? 0 : 20,
                24,
                compact ? 0 : 20,
                24,
              ),
              child: compact
                  ? const BrandMark(size: 32)
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        BrandMark(size: 32),
                        SizedBox(width: 12),
                        Text(
                          'LoginLab',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            letterSpacing: -.2,
                          ),
                        ),
                      ],
                    ),
            ),
            trailing: compact
                ? null
                : Expanded(
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'LOCAL SECURITY LAB\nPHASE 5',
                          style: LabText.label(
                            color: LabColors.dim,
                            size: 9.5,
                          ).copyWith(height: 1.7),
                        ),
                      ),
                    ),
                  ),
            destinations: [
              for (final item in _items)
                NavigationRailDestination(
                  icon: compact
                      ? Tooltip(message: item.label, child: Icon(item.icon))
                      : Icon(item.icon),
                  selectedIcon: item.selectedIcon == null
                      ? null
                      : Icon(item.selectedIcon),
                  label: Text(compact ? item.shortLabel : item.label),
                ),
            ],
          ),
        );

        final topBar = Container(
          height: 60,
          padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 32),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: LabColors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    if (!compact) ...[
                      Text(
                        'LOGINLAB',
                        style: LabText.label(color: LabColors.dim),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '/',
                          style: LabText.code(color: LabColors.dim),
                        ),
                      ),
                    ],
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (box.maxWidth > 640) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: LabColors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Signed in',
                  style: TextStyle(color: LabColors.muted, fontSize: 11.5),
                ),
                const SizedBox(width: 22),
              ],
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: LabColors.panel2,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: LabColors.lineStrong),
                ),
                child: Text(
                  user.displayName.isEmpty
                      ? 'U'
                      : user.displayName[0].toUpperCase(),
                  style: LabText.code(
                    size: 12,
                    color: LabColors.green,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              if (box.maxWidth > 640) ...[
                const SizedBox(width: 10),
                Text(user.displayName, style: const TextStyle(fontSize: 12.5)),
              ],
              const SizedBox(width: 6),
              IconButton(
                tooltip: 'Sign out',
                onPressed: () => ref.read(authProvider.notifier).logout(),
                icon: const Icon(Icons.logout, size: 18),
              ),
            ],
          ),
        );

        return Scaffold(
          body: Row(
            children: [
              rail,
              Expanded(
                child: Column(
                  children: [
                    topBar,
                    Expanded(child: child),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Scrolls and centres each page, with responsive padding.
class ContentFrame extends StatelessWidget {
  const ContentFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final compact = box.maxWidth < 700;
      return SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : 36,
          vertical: compact ? 20 : 32,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      );
    },
  );
}