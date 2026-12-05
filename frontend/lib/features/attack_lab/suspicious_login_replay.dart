import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/api_models.dart';
import '../../core/theme/app_theme.dart';

/// Full-screen replay of a finished suspicious-login comparison.
///
/// Presentation only: it sends nothing and decides nothing. Every outcome,
/// label and reason on screen comes from the [SimulationComparison] the
/// backend already returned.
Future<void> showSuspiciousLoginReplay(
  BuildContext context,
  SimulationComparison comparison,
) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: Colors.black,
  transitionDuration: const Duration(milliseconds: 250),
  pageBuilder: (context, _, _) => SuspiciousLoginReplay(comparison: comparison),
  transitionBuilder: (context, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

const _masked = '••••••••';
const _glyphs =
    r'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghkmnpqrstuvwxyz0123456789!@#$%&*?';

/// From the attacker's point of view: accepted = bad for the defender.
Color _outcomeColor(String outcome) => switch (outcome) {
  'success' => LabColors.red,
  'challenged' => LabColors.amber,
  _ => LabColors.green,
};

String _outcomeWord(String outcome) => switch (outcome) {
  'success' => 'ACCEPTED',
  'challenged' => 'CHALLENGED',
  'blocked' => 'BLOCKED',
  _ => 'REJECTED',
};

// Node positions as fractions of the map panel.
const _homeAt = Offset(.16, .72);
const _serverAt = Offset(.50, .56);
const _attackerAt = Offset(.82, .26);

// ---------------------------------------------------------------------------
// Timeline
// ---------------------------------------------------------------------------

const _introMs = 2800;
const _travelMs = 2200;
const _scanMs = 2600;
const _revealMs = 1800;
const _outroMs = 2600;
const _switchMs = 1700;
const _finaleMs = 2200;

class _Act {
  _Act(this.run, this.start, {required this.scan}) {
    hit = start + _travelMs;
    scanEnd = hit + (scan ? _scanMs : 0);
    end = scanEnd + _revealMs;
  }
  final SimulationRun run;
  final int start;
  final bool scan;
  late final int hit, scanEnd, end;

  SimulationAttempt? get attempt =>
      run.attempts.isEmpty ? null : run.attempts.first;
}

class _Timeline {
  _Timeline(SimulationComparison c) {
    baseline = _Act(c.baseline, _introMs, scan: false);
    switchStart = baseline.end + _outroMs;
    final first = c.protectedRun.attempts.isEmpty
        ? null
        : c.protectedRun.attempts.first;
    guarded = _Act(
      c.protectedRun,
      switchStart + _switchMs,
      scan: first?.protection == 'suspicious_login',
    );
    total = guarded.end + _finaleMs;
  }
  late final _Act baseline, guarded;
  late final int switchStart, total;

  int get baselineResultAt => baseline.hit + 1100;

  int nextChapter(int t) {
    for (final mark in [
      _introMs,
      baselineResultAt,
      switchStart,
      guarded.start,
      guarded.end,
    ]) {
      if (t < mark) return mark;
    }
    return total;
  }
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class SuspiciousLoginReplay extends StatefulWidget {
  const SuspiciousLoginReplay({super.key, required this.comparison});
  final SimulationComparison comparison;

  @override
  State<SuspiciousLoginReplay> createState() => _SuspiciousLoginReplayState();
}

class _SuspiciousLoginReplayState extends State<SuspiciousLoginReplay>
    with SingleTickerProviderStateMixin {
  late final _Timeline _line = _Timeline(widget.comparison);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _line.total),
  );
  bool _paused = false;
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

  void _togglePause() {
    if (_c.isCompleted) return;
    setState(() => _paused = !_paused);
    if (_paused) {
      _c.stop();
    } else {
      _c.forward();
    }
  }

  void _skip() {
    final t = (_c.value * _line.total).round();
    _c.value = _line.nextChapter(t) / _line.total;
    if (!_paused && !_c.isCompleted) _c.forward();
  }

  void _replay() {
    setState(() => _paused = false);
    _c.forward(from: 0);
  }

  void _close() => Navigator.of(context).pop();

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): _close,
      const SingleActivator(LogicalKeyboardKey.space): _togglePause,
      const SingleActivator(LogicalKeyboardKey.arrowRight): _skip,
      const SingleActivator(LogicalKeyboardKey.keyR): _replay,
    },
    child: Focus(
      autofocus: true,
      child: Material(
        color: LabColors.bg,
        child: SizedBox.expand(
          child: FittedBox(
            child: SizedBox(
              width: 1280,
              height: 720,
              child: ClipRect(
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (context, _) =>
                      _stage((_c.value * _line.total).round()),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _stage(int t) {
    final c = widget.comparison;
    final inProtected = t >= _line.switchStart;
    final act = inProtected ? _line.guarded : _line.baseline;
    final breached = c.baseline.attackerSucceeded;

    final sinceBreach = t - _line.baseline.hit;
    final shake = breached && sinceBreach >= 0 && sinceBreach < 600
        ? math.sin(sinceBreach / 22) * 12 * (1 - sinceBreach / 600)
        : 0.0;

    final danger = !inProtected
        ? (t >= _line.baseline.hit && breached ? 1.0 : .45)
        : (c.protectedRun.attackerSucceeded ? .8 : 0.0);

    final calm = inProtected && !c.protectedRun.attackerSucceeded;

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _BackdropPainter(
              t,
              calm ? LabColors.green : LabColors.red,
              danger,
            ),
          ),
        ),
        Positioned.fill(
          child: Transform.translate(
            offset: Offset(shake, 0),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 18, 28, 22),
              child: Column(
                children: [
                  _header(t, inProtected),
                  const SizedBox(height: 14),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          flex: 62,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _network(t, act)),
                              const SizedBox(height: 14),
                              _status(t, act),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(flex: 38, child: _console(t, act)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (t < _introMs) Positioned.fill(child: _intro(t)),
        if (t >= _line.baselineResultAt && t < _line.switchStart)
          Positioned.fill(child: _baselineResult(t - _line.baselineResultAt)),
        if (inProtected && t < _line.guarded.start)
          Positioned.fill(child: _switching(t - _line.switchStart)),
        if (t >= _line.guarded.end)
          Positioned.fill(child: _finale(t - _line.guarded.end)),
        Positioned(top: 18, right: 28, child: _controls()),
      ],
    );
  }

  Widget _header(int t, bool inProtected) {
    final color = inProtected ? LabColors.green : LabColors.red;
    final blink = (t ~/ 500).isEven ? 1.0 : .25;
    return SizedBox(
      height: 46,
      child: Row(
        children: [
          Opacity(
            opacity: blink,
            child: Icon(Icons.circle, size: 14, color: color),
          ),
          const SizedBox(width: 10),
          Text(
            inProtected
                ? 'PHASE 2  //  PROTECTIONS ON'
                : 'PHASE 1  //  NO PROTECTION',
            style: LabText.code(
              size: 20,
              color: color,
              weight: FontWeight.w700,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(width: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              border: Border.all(color: LabColors.amber),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              'SIMULATION  ·  FICTIONAL LOCAL DATA',
              style: LabText.label(color: LabColors.amber),
            ),
          ),
        ],
      ),
    );
  }

  Widget _controls() => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: _paused ? 'Resume (Space)' : 'Pause (Space)',
        onPressed: _togglePause,
        icon: Icon(_paused ? Icons.play_arrow : Icons.pause),
      ),
      IconButton(
        tooltip: 'Skip ahead (Right arrow)',
        onPressed: _skip,
        icon: const Icon(Icons.skip_next),
      ),
      IconButton(
        tooltip: 'Replay (R)',
        onPressed: _replay,
        icon: const Icon(Icons.replay),
      ),
      IconButton(
        key: const ValueKey('suspicious-replay-close'),
        tooltip: 'Close (Esc)',
        onPressed: _close,
        icon: const Icon(Icons.close),
      ),
    ],
  );

  Widget _box({required Widget child, Color border = LabColors.lineStrong}) =>
      Container(
        decoration: BoxDecoration(
          color: LabColors.panel.withValues(alpha: .92),
          border: Border.all(color: border),
          borderRadius: BorderRadius.circular(8),
        ),
        child: child,
      );

  Widget _stamp(String text, Color color, double size) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    decoration: BoxDecoration(
      color: Color.alphaBlend(color.withValues(alpha: .16), LabColors.bg),
      border: Border.all(color: color, width: 2),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Text(
      text,
      style: LabText.code(
        size: size,
        color: color,
        weight: FontWeight.w800,
        letterSpacing: 2,
      ),
    ),
  );

  // -------------------------------------------------------------------------
  // Map: user, login server, unknown device
  // -------------------------------------------------------------------------

  Widget _network(int t, _Act act) {
    final a = act.attempt;
    final accepted = a?.outcome == 'success';
    final hitDone = t >= act.hit;
    final owned = accepted && hitDone;
    final scanning = act.scan && hitDone && t < act.scanEnd;
    final shieldUp = act.scan && hitDone;
    final resultColor = a == null ? LabColors.muted : _outcomeColor(a.outcome);

    return _box(
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          Widget at(Offset f, Widget child) => Positioned(
            left: f.dx * w - 100,
            top: f.dy * h - 42,
            width: 200,
            child: child,
          );
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MapPainter(
                    t: t,
                    act: act,
                    color: resultColor,
                    owned: owned,
                  ),
                ),
              ),
              at(
                _homeAt,
                _node(
                  Icons.laptop_mac,
                  'REAL USER',
                  [a?.username ?? 'lab.user', 'usual device'],
                  LabColors.green,
                ),
              ),
              at(
                _serverAt,
                _node(
                  owned
                      ? Icons.lock_open
                      : shieldUp
                      ? Icons.shield
                      : Icons.dns,
                  owned ? 'COMPROMISED' : 'LOGIN SERVER',
                  [
                    if (scanning) 'analysing sign-in…' else 'lab.user session',
                  ],
                  owned
                      ? LabColors.red
                      : scanning
                      ? LabColors.amber
                      : shieldUp
                      ? LabColors.green
                      : LabColors.text,
                ),
              ),
              at(
                _attackerAt,
                _node(
                  Icons.person_search,
                  'UNKNOWN DEVICE',
                  [
                    a?.deviceLabel ?? 'unrecognised browser',
                    a?.locationLabel ?? 'unknown location',
                  ],
                  LabColors.red,
                ),
              ),
              if (shieldUp)
                Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Opacity(
                      opacity: ((t - act.hit) / 400).clamp(0.0, 1.0),
                      child: _stamp(
                        'UNFAMILIAR SIGN-IN FLAGGED',
                        LabColors.amber,
                        20,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _node(IconData icon, String title, List<String> lines, Color color) =>
      Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: LabColors.panel2,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: .3), blurRadius: 26),
              ],
            ),
            child: Icon(icon, size: 38, color: color),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: LabText.code(
              size: 13,
              color: color,
              weight: FontWeight.w700,
              letterSpacing: 1.3,
            ),
          ),
          for (final line in lines)
            Text(
              line,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LabText.code(size: 10.5, color: LabColors.muted),
            ),
        ],
      );

  // -------------------------------------------------------------------------
  // Bottom status box: the password is always shown masked
  // -------------------------------------------------------------------------

  Widget _status(int t, _Act act) {
    final a = act.attempt;
    if (a == null) return const SizedBox(height: 190);
    final revealed = t >= act.hit;
    final decidedAt = act.scan ? act.scanEnd : act.hit;
    final decided = t >= decidedAt;
    final color = decided ? _outcomeColor(a.outcome) : LabColors.text;

    final progress = ((t - act.start) / (act.hit - act.start)).clamp(0.0, 1.0);
    final locked = (progress * _masked.length).floor();
    final random = math.Random(t ~/ 45);
    final shown = StringBuffer();
    for (var k = 0; k < _masked.length; k++) {
      shown.write(
        revealed || k < locked
            ? _masked[k]
            : _glyphs[random.nextInt(_glyphs.length)],
      );
    }

    Widget stage(String label, bool lit) => Expanded(
      child: Container(
        height: 14,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: lit ? color.withValues(alpha: .85) : LabColors.panel2,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          label,
          style: LabText.label(
            size: 8.5,
            color: lit ? LabColors.bg : LabColors.dim,
          ),
        ),
      ),
    );

    return SizedBox(
      height: 190,
      child: _box(
        border: decided ? color : LabColors.lineStrong,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SIGN-IN ATTEMPT  ·  ${a.username}',
                style: LabText.label(size: 12),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 70,
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          shown.toString(),
                          style: LabText.code(
                            size: 52,
                            color: color,
                            weight: FontWeight.w700,
                            letterSpacing: 4,
                          ),
                        ),
                      ),
                    ),
                    if (decided) _stamp(_outcomeWord(a.outcome), color, 20),
                  ],
                ),
              ),
              SizedBox(
                height: 36,
                child: Text(
                  decided
                      ? a.reason
                      : revealed
                      ? 'Risk engine is analysing the sign-in…'
                      : 'Sending login…',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: LabColors.muted, fontSize: 13),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  stage('SENT', t >= act.start),
                  stage('CHECKED', t >= (act.scan ? act.scanEnd : act.hit)),
                  stage('DECIDED', decided),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Right panel: attempt details and risk checks
  // -------------------------------------------------------------------------

  Widget _console(int t, _Act act) {
    final a = act.attempt;
    if (a == null) return _box(child: const SizedBox.expand());
    bool after(int ms) => t >= act.start + ms;
    final credsOk = a.outcome == 'success' || a.outcome == 'challenged';

    Widget row(String k, String v, bool show, {Color color = LabColors.text}) =>
        SizedBox(
          height: 30,
          child: show
              ? Row(
                  children: [
                    SizedBox(width: 110, child: Text(k, style: LabText.label())),
                    Expanded(
                      child: Text(
                        v,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LabText.code(size: 13, color: color),
                      ),
                    ),
                  ],
                )
              : null,
        );

    Widget check(String label, int delay, String result, Color color) {
      final started = t >= act.hit + delay - 500;
      final done = t >= act.hit + delay;
      return SizedBox(
        height: 36,
        child: !started
            ? null
            : Row(
                children: [
                  Expanded(
                    child: Text(label, style: const TextStyle(fontSize: 13.5)),
                  ),
                  if (done)
                    Text(
                      result,
                      style: LabText.code(
                        size: 12.5,
                        color: color,
                        weight: FontWeight.w700,
                      ),
                    )
                  else
                    const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                ],
              ),
      );
    }

    // Labels only exist on suspicious attempts, so their presence means the
    // device and location were not recognised.
    final unknownDevice = a.deviceLabel != null;
    final unknownPlace = a.locationLabel != null;

    return _box(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('LOGIN ATTEMPT', style: LabText.label()),
            const SizedBox(height: 10),
            row('ACCOUNT', a.username, after(300)),
            row('PASSWORD', a.passwordMasked, after(700)),
            row('DEVICE', a.deviceLabel ?? 'not reported', after(1100),
                color: LabColors.amber),
            row('LOCATION', a.locationLabel ?? 'not reported', after(1500),
                color: LabColors.amber),
            row(
              'CREDENTIALS',
              credsOk ? 'VALID' : 'INVALID',
              t >= act.hit,
              color: credsOk ? LabColors.red : LabColors.green,
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text('RISK CHECKS', style: LabText.label()),
            const SizedBox(height: 10),
            if (act.scan) ...[
              check('Device recognised?', 500, unknownDevice ? 'NO' : 'YES',
                  unknownDevice ? LabColors.amber : LabColors.green),
              check('Location familiar?', 1200, unknownPlace ? 'NO' : 'YES',
                  unknownPlace ? LabColors.amber : LabColors.green),
              check('Credentials valid?', 1900, credsOk ? 'YES' : 'NO',
                  LabColors.text),
              const SizedBox(height: 10),
              if (t >= act.scanEnd)
                Text(
                  'Step-up verification required before access.',
                  style: LabText.code(
                    size: 12.5,
                    color: LabColors.amber,
                    weight: FontWeight.w700,
                  ),
                ),
            ] else if (t >= act.hit)
              const Text(
                'Suspicious-login detection is off for this run. No risk checks were made.',
                style: TextStyle(
                  color: LabColors.muted,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // Full-screen moments
  // -------------------------------------------------------------------------

  Widget _cover(Color color, double opacity, List<Widget> children) =>
      ColoredBox(
        color: Color.alphaBlend(
          color.withValues(alpha: .1),
          LabColors.bg,
        ).withValues(alpha: opacity),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: children,
        ),
      );

  Widget _headline(String text, Color color, int since) {
    final p = (since / 500).clamp(0.0, 1.0);
    final jitter = since < 700
        ? math.sin(since / 17) * 7 * (1 - since / 700)
        : 0.0;
    Widget layer(Color c, double dx) => Transform.translate(
      offset: Offset(dx, 0),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: LabText.code(
          size: 68,
          color: c,
          weight: FontWeight.w800,
          letterSpacing: 4,
        ),
      ),
    );
    return Transform.scale(
      scale: 1 + (1 - Curves.easeOutCubic.transform(p)) * .6,
      child: SizedBox(
        width: 1200,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Stack(
            children: [
              layer(LabColors.red.withValues(alpha: .55), -jitter),
              layer(LabColors.green.withValues(alpha: .55), jitter),
              layer(color, 0),
            ],
          ),
        ),
      ),
    );
  }

  Widget _intro(int t) {
    final a = widget.comparison.baseline.attempts.isEmpty
        ? null
        : widget.comparison.baseline.attempts.first;
    final script = [
      '> target account ..... ${a?.username ?? 'lab.user'}',
      '> credential ......... VALID (fictional fixture)',
      '> device ............. ${a?.deviceLabel ?? 'unrecognised browser'}',
      '> location ........... ${a?.locationLabel ?? 'unknown'}',
      '> protections ........ OFF',
      '> starting simulated sign-in…',
    ].join('\n');
    final typed = (t / 1900 * script.length).clamp(0, script.length).floor();
    return _cover(LabColors.red, 1, [
      _headline('SUSPICIOUS LOGIN', LabColors.text, t),
      const SizedBox(height: 36),
      SizedBox(
        width: 900,
        height: 190,
        child: Text(
          '${script.substring(0, typed)}█',
          style: LabText.code(size: 19, color: LabColors.red, height: 1.7),
        ),
      ),
    ]);
  }

  Widget _baselineResult(int since) {
    final won = widget.comparison.baseline.attackerSucceeded;
    final color = won ? LabColors.red : LabColors.green;
    return _cover(color, .94, [
      Icon(won ? Icons.lock_open : Icons.lock, size: 110, color: color),
      const SizedBox(height: 20),
      _headline(won ? 'ACCOUNT COMPROMISED' : 'LOGIN REJECTED', color, since),
      const SizedBox(height: 18),
      Text(
        won
            ? 'A valid password from an unknown device was enough. Nobody asked questions.'
            : 'The simulated sign-in was not accepted.',
        style: const TextStyle(fontSize: 22, color: LabColors.muted),
      ),
    ]);
  }

  Widget _switching(int since) => _cover(LabColors.green, 1, [
    const Icon(Icons.shield, size: 100, color: LabColors.green),
    const SizedBox(height: 20),
    _headline('SAME LOGIN AGAIN', LabColors.green, since),
    const SizedBox(height: 18),
    const Text(
      'This time with your saved server-side protections.',
      style: TextStyle(fontSize: 22, color: LabColors.muted),
    ),
  ]);

  Widget _finale(int since) {
    if (since < 600) return const SizedBox.shrink();
    final run = widget.comparison.protectedRun;
    final won = run.attackerSucceeded;
    final challenged = run.overallOutcome == 'challenged';
    final color = won
        ? LabColors.red
        : challenged
        ? LabColors.amber
        : LabColors.green;
    return _cover(color, .95, [
      Icon(won ? Icons.gpp_bad : Icons.verified_user, size: 110, color: color),
      const SizedBox(height: 20),
      _headline(
        won
            ? 'ACCOUNT COMPROMISED'
            : challenged
            ? 'STEP-UP REQUIRED'
            : 'ATTACK STOPPED',
        color,
        since - 600,
      ),
      const SizedBox(height: 18),
      SizedBox(
        width: 900,
        child: Text(
          widget.comparison.verdict,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 21, color: LabColors.muted),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        '${run.challengedCount} challenged  ·  ${run.blockedCount} blocked  ·  ${run.successCount} accepted',
        style: LabText.code(size: 17),
      ),
      const SizedBox(height: 34),
      FilledButton(onPressed: _close, child: const Text('Show full results')),
    ]);
  }
}

// ---------------------------------------------------------------------------
// Painters
// ---------------------------------------------------------------------------

/// Radar rings, a sweeping line, scanlines and a pulsing coloured edge.
class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.t, this.color, this.danger);
  final int t;
  final Color color;
  final double danger;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = LabColors.green.withValues(alpha: .07);
    for (final r in [150.0, 280.0, 420.0, 580.0]) {
      canvas.drawCircle(center, r, ring);
    }
    final angle = t / 900;
    for (var k = 0; k < 6; k++) {
      final a = angle - k * .05;
      canvas.drawLine(
        center,
        center + Offset(math.cos(a), math.sin(a)) * 760,
        Paint()
          ..strokeWidth = 2
          ..color = LabColors.green.withValues(alpha: .16 - k * .025),
      );
    }
    final line = Paint()..color = Colors.black.withValues(alpha: .22);
    for (var y = 0.0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
    if (danger > 0) {
      final pulse = .65 + .35 * math.sin(t / 255);
      final rect = Offset.zero & size;
      canvas.drawRect(
        rect,
        Paint()
          ..shader = RadialGradient(
            radius: .85,
            colors: [
              Colors.transparent,
              color.withValues(alpha: .3 * danger * pulse),
            ],
            stops: const [.55, 1],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) =>
      old.t != t || old.color != color || old.danger != danger;
}

/// Dotted map, the arcing sign-in path, packet, shield and scan rings.
class _MapPainter extends CustomPainter {
  _MapPainter({
    required this.t,
    required this.act,
    required this.color,
    required this.owned,
  });
  final int t;
  final _Act act;
  final Color color;
  final bool owned;

  @override
  void paint(Canvas canvas, Size size) {
    Offset pt(Offset f) => Offset(f.dx * size.width, f.dy * size.height);
    final home = pt(_homeAt), server = pt(_serverAt), attacker = pt(_attackerAt);

    final dot = Paint()..color = LabColors.lineStrong.withValues(alpha: .35);
    for (var x = 14.0; x < size.width; x += 28) {
      for (var y = 14.0; y < size.height; y += 28) {
        canvas.drawCircle(Offset(x, y), 1.2, dot);
      }
    }

    // Trusted path from the real user.
    canvas.drawLine(
      home,
      server,
      Paint()
        ..strokeWidth = 2
        ..color = owned ? LabColors.dim : LabColors.green.withValues(alpha: .5),
    );

    // Arc from the unknown device to the server.
    final control = Offset(
      (attacker.dx + server.dx) / 2,
      math.min(attacker.dy, server.dy) - size.height * .2,
    );
    final path = Path()
      ..moveTo(attacker.dx, attacker.dy)
      ..quadraticBezierTo(control.dx, control.dy, server.dx, server.dy);
    final metric = path.computeMetrics().first;
    final len = metric.length;
    final running = t >= act.start && t < act.end;

    if (owned) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = LabColors.red.withValues(alpha: .3),
      );
    }
    final wire = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = owned ? LabColors.red : LabColors.lineStrong;
    final shift = running ? (t / 18) % 16 : 0.0;
    for (var d = -16.0 + shift; d < len; d += 16) {
      final s = math.max(0.0, d), e = math.min(d + 8, len);
      if (e <= s) continue;
      canvas.drawPath(metric.extractPath(s, e), wire);
    }

    final stop = act.scan ? .78 : 1.0;
    Offset onPath(double f) => metric.getTangentForOffset(len * f)!.position;

    // Packet travelling in.
    if (t >= act.start && t < act.hit) {
      final p =
          Curves.easeInOut.transform((t - act.start) / (act.hit - act.start)) *
          stop;
      for (var k = 0; k < 10; k++) {
        final q = p - k * .022;
        if (q < 0) break;
        canvas.drawCircle(
          onPath(q),
          10 - k * .8,
          Paint()..color = LabColors.red.withValues(alpha: 1 - k * .1),
        );
      }
    }

    // Burst when the server answers.
    if (t >= act.hit) {
      final p = ((t - act.hit) / 1300).clamp(0.0, 1.0);
      final origin = onPath(stop);
      canvas.drawCircle(
        origin,
        10 + p * 52,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 1 - p),
      );
      for (var k = 0; k < 14; k++) {
        final a = math.pi * 2 * k / 14;
        final dir = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(
          origin + dir * (14 + p * 60),
          origin + dir * (24 + p * 76),
          Paint()
            ..strokeWidth = 2.5
            ..color = color.withValues(alpha: 1 - p),
        );
      }
    }

    // Shield and scan rings when the risk engine is active.
    if (act.scan && t >= act.hit) {
      final s = ((t - act.hit) / 450).clamp(0.0, 1.0);
      final a = math.atan2(attacker.dy - server.dy, attacker.dx - server.dx);
      final arc = Rect.fromCircle(center: server, radius: 100 + (1 - s) * 60);
      for (final (width, alpha) in [(16.0, .16), (4.0, .95)]) {
        canvas.drawArc(
          arc,
          a - .8,
          1.6,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round
            ..color = LabColors.green.withValues(alpha: alpha * s),
        );
      }
      if (t < act.scanEnd) {
        for (var k = 0; k < 3; k++) {
          final p = (((t - act.hit) / 900) + k / 3) % 1;
          canvas.drawCircle(
            server,
            34 + p * 150,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = LabColors.amber.withValues(alpha: (1 - p) * .5),
          );
        }
      }
    }

    // Stolen session streaming back to the attacker.
    if (owned) {
      for (var k = 0; k < 4; k++) {
        final q = 1 - ((t / 900 + k / 4) % 1);
        canvas.drawCircle(onPath(q), 6, Paint()..color = LabColors.red);
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.t != t || old.owned != owned || old.color != color;
}