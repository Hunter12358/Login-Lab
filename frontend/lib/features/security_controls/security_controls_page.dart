import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/models/api_models.dart';
import '../../core/state/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/lab_widgets.dart';

class SecurityControlsPage extends ConsumerStatefulWidget {
  const SecurityControlsPage({super.key});
  @override
  ConsumerState<SecurityControlsPage> createState() =>
      _SecurityControlsPageState();
}

class _SecurityControlsPageState extends ConsumerState<SecurityControlsPage> {
  final _form = GlobalKey<FormState>();
  SecuritySettings? _settings;
  SecuritySettings? _baseline;
  bool _saving = false;
  bool _listening = false;
  String? _error;
  final _attempts = TextEditingController(),
      _duration = TextEditingController(),
      _window = TextEditingController(),
      _requests = TextEditingController();

  @override
  void dispose() {
    _attempts.dispose();
    _duration.dispose();
    _window.dispose();
    _requests.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _load(SecuritySettings s) {
    if (_settings != null) return;
    _settings = s;
    _baseline = s;
    _attempts.text = '${s.maxFailedAttempts}';
    _duration.text = '${s.lockoutDurationMinutes}';
    _window.text = '${s.rateLimitWindowSeconds}';
    _requests.text = '${s.maxRequestsPerWindow}';
    if (!_listening) {
      // Attach after the initial text is set so we never call setState
      // while the page is building.
      for (final c in [_attempts, _duration, _window, _requests]) {
        c.addListener(_changed);
      }
      _listening = true;
    }
  }

  bool get _dirty {
    final b = _baseline, s = _settings;
    if (b == null || s == null) return false;
    return b.rateLimitEnabled != s.rateLimitEnabled ||
        b.accountLockoutEnabled != s.accountLockoutEnabled ||
        b.suspiciousLoginDetectionEnabled !=
            s.suspiciousLoginDetectionEnabled ||
        _attempts.text != '${b.maxFailedAttempts}' ||
        _duration.text != '${b.lockoutDurationMinutes}' ||
        _window.text != '${b.rateLimitWindowSeconds}' ||
        _requests.text != '${b.maxRequestsPerWindow}';
  }

  SecuritySettings _copy({bool? rate, bool? lock, bool? suspicious}) =>
      SecuritySettings(
        rateLimitEnabled: rate ?? _settings!.rateLimitEnabled,
        accountLockoutEnabled: lock ?? _settings!.accountLockoutEnabled,
        suspiciousLoginDetectionEnabled:
            suspicious ?? _settings!.suspiciousLoginDetectionEnabled,
        maxFailedAttempts: _settings!.maxFailedAttempts,
        lockoutDurationMinutes: _settings!.lockoutDurationMinutes,
        rateLimitWindowSeconds: _settings!.rateLimitWindowSeconds,
        maxRequestsPerWindow: _settings!.maxRequestsPerWindow,
      );

  Future<void> _save() async {
    if (!_form.currentState!.validate() || _settings == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final value = SecuritySettings(
      rateLimitEnabled: _settings!.rateLimitEnabled,
      accountLockoutEnabled: _settings!.accountLockoutEnabled,
      suspiciousLoginDetectionEnabled:
          _settings!.suspiciousLoginDetectionEnabled,
      maxFailedAttempts: int.parse(_attempts.text),
      lockoutDurationMinutes: int.parse(_duration.text),
      rateLimitWindowSeconds: int.parse(_window.text),
      maxRequestsPerWindow: int.parse(_requests.text),
    );
    try {
      final saved = await ref.read(apiClientProvider).saveSettings(value);
      ref.invalidate(settingsProvider);
      if (mounted) {
        setState(() {
          _settings = saved;
          _baseline = saved;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Security settings saved to the API.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(settingsProvider);
    return async.when(
      loading: () => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PageHeader(
            'Security controls',
            'These saved settings are enforced by the backend.',
            eyebrow: 'Configuration',
          ),
          LoadingBlock(),
        ],
      ),
      error: (e, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageHeader(
            'Security controls',
            'These saved settings are enforced by the backend.',
            eyebrow: 'Configuration',
          ),
          StatePanel(
            message: e.toString(),
            retry: () => ref.invalidate(settingsProvider),
          ),
        ],
      ),
      data: (settings) {
        _load(settings);
        return _content(_settings!);
      },
    );
  }

  Widget _content(SecuritySettings value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PageHeader(
        'Security controls',
        'Changes are validated and applied by the backend on future requests.',
        eyebrow: 'Configuration',
        trailing: Wrap(
          spacing: 14,
          runSpacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _dirty
                  ? Row(
                      key: const ValueKey('dirty'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(
                            color: LabColors.amber,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Unsaved changes',
                          style: LabText.code(size: 11, color: LabColors.amber),
                        ),
                      ],
                    )
                  : const SizedBox(key: ValueKey('clean')),
            ),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: LabColors.bg,
                      ),
                    )
                  : const Icon(Icons.save_outlined, size: 17),
              label: const Text('Save changes'),
            ),
          ],
        ),
      ),
      AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        child: _error == null
            ? const SizedBox(width: double.infinity)
            : Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  _error!,
                  style: const TextStyle(color: LabColors.red),
                ),
              ),
      ),
      Form(
        key: _form,
        child: Column(
          children: [
            FadeSlideIn(
              child: Panel(
                title: 'Authentication protections',
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Column(
                  children: [
                    _toggle(
                      'Rate limiting',
                      'Restrict repeated login requests from the same source.',
                      value.rateLimitEnabled,
                      (v) => setState(() => _settings = _copy(rate: v)),
                    ),
                    const Divider(),
                    _toggle(
                      'Account lockout',
                      'Temporarily lock accounts after consecutive failed passwords.',
                      value.accountLockoutEnabled,
                      (v) => setState(() => _settings = _copy(lock: v)),
                    ),
                    const Divider(),
                    _toggle(
                      'Suspicious login challenge',
                      'Require simulated step up approval in the suspicious login scenario.',
                      value.suspiciousLoginDetectionEnabled,
                      (v) => setState(() => _settings = _copy(suspicious: v)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              child: LayoutBuilder(
                builder: (context, c) {
                  final lockout = _dim(
                    value.accountLockoutEnabled,
                    Panel(
                      title: 'Account lockout policy',
                      child: Column(
                        children: [
                          _number(
                            'Failed attempts before lockout',
                            _attempts,
                            1,
                            20,
                            'attempts',
                          ),
                          const SizedBox(height: 14),
                          _number(
                            'Lockout duration (minutes)',
                            _duration,
                            1,
                            1440,
                            'min',
                          ),
                        ],
                      ),
                    ),
                  );
                  final rate = _dim(
                    value.rateLimitEnabled,
                    Panel(
                      title: 'Rate limit policy',
                      child: Column(
                        children: [
                          _number('Window (seconds)', _window, 1, 3600, 'sec'),
                          const SizedBox(height: 14),
                          _number(
                            'Maximum requests per window',
                            _requests,
                            1,
                            1000,
                            'req',
                          ),
                        ],
                      ),
                    ),
                  );
                  if (c.maxWidth > 720) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: lockout),
                        const SizedBox(width: 16),
                        Expanded(child: rate),
                      ],
                    );
                  }
                  return Column(
                    children: [lockout, const SizedBox(height: 16), rate],
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            FadeSlideIn(
              delay: const Duration(milliseconds: 160),
              child: Panel(
                title: 'Effective policy',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _summary(value),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _dim(bool enabled, Widget child) => AnimatedOpacity(
    duration: const Duration(milliseconds: 220),
    opacity: enabled ? 1 : .45,
    child: child,
  );

  String _n(TextEditingController c) {
    final v = int.tryParse(c.text.trim());
    return v == null ? '–' : '$v';
  }

  List<Widget> _summary(SecuritySettings s) {
    Widget line(bool on, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: on ? LabColors.green : LabColors.dim,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: on ? LabColors.text : LabColors.muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
    return [
      line(
        s.rateLimitEnabled,
        s.rateLimitEnabled
            ? 'Each source may send ${_n(_requests)} login requests per ${_n(_window)} seconds.'
            : 'Rate limiting is off: login requests are not throttled.',
      ),
      line(
        s.accountLockoutEnabled,
        s.accountLockoutEnabled
            ? 'Accounts lock for ${_n(_duration)} minutes after ${_n(_attempts)} consecutive failed passwords.'
            : 'Account lockout is off: repeated failures never lock an account.',
      ),
      line(
        s.suspiciousLoginDetectionEnabled,
        s.suspiciousLoginDetectionEnabled
            ? 'Suspicious logins require simulated step-up verification.'
            : 'Suspicious logins are accepted without a challenge.',
      ),
    ];
  }

  Widget _toggle(
    String title,
    String description,
    bool value,
    ValueChanged<bool> onChanged,
  ) => Material(
    type: MaterialType.transparency,
    child: SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      value: value,
      onChanged: onChanged,
      title: Text(
        title,
        style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text(
          description,
          style: const TextStyle(
            color: LabColors.muted,
            fontSize: 12,
            height: 1.4,
          ),
        ),
      ),
    ),
  );

  Widget _number(
    String label,
    TextEditingController controller,
    int min,
    int max,
    String unit,
  ) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.number,
    style: LabText.code(size: 13),
    decoration: InputDecoration(
      labelText: label,
      suffixText: unit,
      isDense: true,
    ),
    validator: (s) {
      final n = int.tryParse(s ?? '');
      return n == null || n < min || n > max
          ? 'Enter a value from $min to $max'
          : null;
    },
  );
}
