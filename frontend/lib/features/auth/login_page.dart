import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/lab_widgets.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});
  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _passFocus = FocusNode();
  bool _show = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    _passFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await ref.read(authProvider.notifier).login(_user.text, _pass.text);
  }

  void _useDemo(String username) {
    _user.text = username;
    _pass.clear();
    _passFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 900;
          final form = _formSide(auth, wide);
          if (!wide) return form;
          return Row(
            children: [
              Expanded(flex: 11, child: form),
              const Expanded(flex: 10, child: _LedgerPanel()),
            ],
          );
        },
      ),
    );
  }

  Widget _formSide(AuthState auth, bool wide) => Center(
    child: SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: wide ? 64 : 24, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                BrandMark(size: 28),
                SizedBox(width: 10),
                Text(
                  'LoginLab',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ],
            ),
            SizedBox(height: wide ? 72 : 48),
            const Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 34,
                height: 1.1,
                fontWeight: FontWeight.w600,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Sign in to your local security lab.',
              style: TextStyle(color: LabColors.muted, fontSize: 15),
            ),
            const SizedBox(height: 36),
            _fields(auth),
            const SizedBox(height: 44),
            _demoAccounts(),
          ],
        ),
      ),
    ),
  );

  Widget _fields(AuthState auth) => Form(
    key: _form,
    child: AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _user,
            autofillHints: const [AutofillHints.username],
            textInputAction: TextInputAction.next,
            onFieldSubmitted: (_) => _passFocus.requestFocus(),
            decoration: const InputDecoration(labelText: 'Username'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Enter your username' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _pass,
            focusNode: _passFocus,
            obscureText: !_show,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Password',
              suffixIcon: IconButton(
                tooltip: _show ? 'Hide password' : 'Show password',
                onPressed: () => setState(() => _show = !_show),
                icon: Icon(
                  _show
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 19,
                ),
              ),
            ),
            validator: (v) =>
                v == null || v.isEmpty ? 'Enter your password' : null,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: auth.error == null
                ? const SizedBox(width: double.infinity)
                : Semantics(
                    liveRegion: true,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 18),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 2, 0, 2),
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(color: LabColors.red, width: 2),
                          ),
                        ),
                        child: Text(
                          auth.error!,
                          style: const TextStyle(
                            color: LabColors.red,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: auth.busy ? null : _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: auth.busy
                  ? const SizedBox(
                      key: ValueKey('busy'),
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: LabColors.bg,
                      ),
                    )
                  : const Text('Sign in', key: ValueKey('label')),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _demoAccounts() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Demo accounts',
        style: TextStyle(color: LabColors.muted, fontSize: 13),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [_demoChip('lab.admin'), _demoChip('lab.user')],
      ),
      const SizedBox(height: 12),
      const Text(
        'Passwords are in the project README under Demo credentials.',
        style: TextStyle(color: LabColors.dim, fontSize: 12, height: 1.5),
      ),
    ],
  );

  Widget _demoChip(String username) => OutlinedButton(
    onPressed: () => _useDemo(username),
    style: OutlinedButton.styleFrom(
      minimumSize: Size.zero,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    child: Text(username, style: LabText.code(size: 12.5)),
  );
}

/// Right half on wide screens. One quiet picture of what the lab teaches:
/// a brute-force attempt that stops at the fifth wrong guess. It plays once.
class _LedgerPanel extends StatefulWidget {
  const _LedgerPanel();
  @override
  State<_LedgerPanel> createState() => _LedgerPanelState();
}

class _LedgerPanelState extends State<_LedgerPanel>
    with SingleTickerProviderStateMixin {
  // First five entries of the lab's real brute-force list.
  static const _guesses = [
    'password',
    'Password1',
    '12345678',
    'qwerty123',
    'letmein',
  ];

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4000),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _row(int i) {
    final begin = .06 + i * .15;
    final appear = Interval(begin, begin + .1, curve: Curves.easeOut);
    final isLast = i == _guesses.length - 1;
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = appear.transform(_c.value);
        final lock = isLast
            ? Interval(begin + .1, begin + .22).transform(_c.value)
            : 0.0;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              decoration: BoxDecoration(
                color: LabColors.amber.withValues(alpha: .09 * lock),
                border: const Border(
                  bottom: BorderSide(color: LabColors.line),
                ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 30,
                    child: Text(
                      '${i + 1}',
                      style: LabText.code(size: 13, color: LabColors.dim),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      _guesses[i],
                      style: LabText.code(size: 19, weight: FontWeight.w500),
                    ),
                  ),
                  Text(
                    isLast && lock > .5
                        ? 'Locked for 15 minutes'
                        : 'Wrong password',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: isLast && lock > .5
                          ? FontWeight.w600
                          : FontWeight.w400,
                      color: isLast && lock > .5
                          ? LabColors.amber
                          : LabColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: LabColors.panel,
      border: Border(left: BorderSide(color: LabColors.line)),
    ),
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 64, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'Login attempts for lab.admin',
                  style: TextStyle(color: LabColors.muted, fontSize: 13),
                ),
              ),
              const SizedBox(height: 18),
              for (var i = 0; i < _guesses.length; i++) _row(i),
              const SizedBox(height: 28),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Text(
                  'Five wrong guesses and the account locks. Switch the '
                  'control off in the lab and the same attack keeps guessing.',
                  style: TextStyle(
                    color: LabColors.muted,
                    fontSize: 14.5,
                    height: 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}