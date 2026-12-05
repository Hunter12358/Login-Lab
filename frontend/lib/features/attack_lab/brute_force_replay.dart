import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/api_models.dart';
import '../../core/theme/app_theme.dart';

/// Full-screen cinematic replay of a finished brute-force comparison.
///
/// This is presentation only: it sends nothing and decides nothing. Every
/// outcome, counter and reason on screen comes from the [SimulationComparison]
/// the backend already returned. The whole scene is a pure function of one
/// finite [AnimationController], so it can be paused, skipped and replayed.
Future<void> showBruteForceReplay(
  BuildContext context,
  SimulationComparison comparison,
) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: Colors.black,
  transitionDuration: const Duration(milliseconds: 250),
  pageBuilder: (context, _, _) => BruteForceReplay(comparison: comparison),
  transitionBuilder: (context, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

/// The wrong guesses of the lab's fixed brute-force fixture, in order. The
/// valid password is deliberately not shipped in the frontend; the 21st
/// guess is always drawn masked.
const _wrongGuesses = [
  'password',
  'Password1',
  '12345678',
  'qwerty123',
  'letmein',
  'Welcome1',
  'Summer2024',
  'admin123',
  'iloveyou',
  'football',
  'monkey123',
  'changeme',
  'LoginLab1!',
  'passw0rd',
  'October!2025',
  'trustno1',
  'abc12345',
  'winter2024',
  'P@ssword',
  'Student123!',
];

const _masked = '••••••••';
const _glyphs =
    r'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghkmnpqrstuvwxyz0123456789!@#$%&*?';

String _guessText(SimulationRun run, int i) =>
    run.attempts.length == _wrongGuesses.length + 1 &&
        i < _wrongGuesses.length &&
        run.attempts[i].outcome != 'success'
    ? _wrongGuesses[i]
    : _masked;

Color _outcomeColor(String outcome) => switch (outcome) {
  'success' => LabColors.green,
  'blocked' || 'challenged' => LabColors.amber,
  _ => LabColors.red,
};

String _outcomeWord(SimulationAttempt a) => switch (a.outcome) {
  'success' => 'MATCH FOUND',
  'blocked' => 'BLOCKED',
  'challenged' => 'CHALLENGED',
  _ => 'REJECTED',
};

String _protectionName(String? protection) => switch (protection) {
  'rate_limit' => 'RATE LIMIT',
  'account_lockout' => 'ACCOUNT LOCKOUT',
  'suspicious_login' => 'STEP-UP CHECK',
  _ => 'PROTECTION',
};

// ---------------------------------------------------------------------------
// Timeline
// ---------------------------------------------------------------------------

const _introMs = 2800;
const _outroMs = 3400;
const _switchMs = 1800;
const _finaleMs = 2200;

class _Slot {
  const _Slot(this.start, this.length);
  final int start, length;

  /// Moment the guess packet reaches the server and the answer is revealed.
  int get hit => start + (length * .6).round();
}

class _Act {
  _Act(this.run, this.start) {
    var at = start;
    var blockedSeen = 0;
    for (final attempt in run.attempts) {
      // Show the first couple of blocks slowly, then let the rest hammer
      // against the shield quickly.
      var length = 420;
      if (attempt.outcome == 'blocked') {
        length = blockedSeen++ < 2 ? 800 : 230;
      } else if (attempt.protection != null) {
        length = 900;
      } else if (attempt.outcome == 'success') {
        length = 1100;
      }
      slots.add(_Slot(at, length));
      at += length;
    }
    end = at;
  }
  final SimulationRun run;
  final int start;
  final List<_Slot> slots = [];
  late final int end;

  int current(int t) {
    for (var i = slots.length - 1; i >= 0; i--) {
      if (t >= slots[i].start) return i;
    }
    return 0;
  }

  int answered(int t) => slots.where((s) => t >= s.hit).length;

  /// Time at which a protection first engaged, or null if none did.
  int? get shieldAt {
    for (var i = 0; i < slots.length; i++) {
      if (run.attempts[i].protection != null) return slots[i].hit;
    }
    return null;
  }
}

class _Timeline {
  _Timeline(SimulationComparison c) {
    baseline = _Act(c.baseline, _introMs);
    guarded = _Act(c.protectedRun, baseline.end + _outroMs + _switchMs);
    total = guarded.end + _finaleMs;
  }
  late final _Act baseline, guarded;
  late final int total;

  int get switchStart => baseline.end + _outroMs;

  /// Where "skip" jumps to from time [t].
  int nextChapter(int t) {
    for (final mark in [_introMs, baseline.end, switchStart, guarded.start]) {
      if (t < mark) return mark;
    }
    return t < guarded.end ? guarded.end : total;
  }
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class BruteForceReplay extends StatefulWidget {
  const BruteForceReplay({super.key, required this.comparison});
  final SimulationComparison comparison;

  @override
  State<BruteForceReplay> createState() => _BruteForceReplayState();
}

class _BruteForceReplayState extends State<BruteForceReplay>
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
        // A fixed 16:9 stage that scales up or down to any projector or window.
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
    final inProtected = t >= _line.switchStart;
    final act = inProtected ? _line.guarded : _line.baseline;
    final breachAt = _line.baseline.end;
    final breached = widget.comparison.baseline.attackerSucceeded;

    // One short, decaying shake when the unprotected account falls.
    final sinceBreach = t - breachAt;
    final shake = breached && sinceBreach >= 0 && sinceBreach < 600
        ? math.sin(sinceBreach / 22) * 12 * (1 - sinceBreach / 600)
        : 0.0;

    final danger = !inProtected
        ? (t >= breachAt && breached ? 1.0 : .45)
        : (widget.comparison.protectedRun.attackerSucceeded ? .8 : .0);

    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _BackdropPainter(
              t,
              inProtected && !widget.comparison.protectedRun.attackerSucceeded
                  ? LabColors.green
                  : LabColors.red,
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
                              _cracker(t, act),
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
        if (t >= breachAt && t < _line.switchStart)
          Positioned.fill(child: _baselineResult(t - breachAt)),
        if (inProtected && t < _line.guarded.start)
          Positioned.fill(child: _switching(t - _line.switchStart)),
        if (t >= _line.guarded.end)
          Positioned.fill(child: _finale(t - _line.guarded.end)),
        // Controls sit above every overlay so they always stay clickable.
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
        key: const ValueKey('replay-close'),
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

  Widget _network(int t, _Act act) {
    final i = act.current(t);
    final slot = act.slots.isEmpty ? null : act.slots[i];
    final attempt = slot == null ? null : act.run.attempts[i];
    final shieldAt = act.shieldAt;
    final shield = shieldAt == null
        ? 0.0
        : ((t - shieldAt) / 450).clamp(0.0, 1.0);
    final owned = act.run.attackerSucceeded && t >= act.end;
    final target = act.run.attempts.isEmpty
        ? 'lab.user'
        : act.run.attempts[i].username;
    return _box(
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _LinkPainter(
                t: t,
                slot: slot,
                outcome: attempt?.outcome ?? 'failure',
                shield: shield,
                owned: owned,
                running: t >= act.start && t < act.end,
              ),
            ),
          ),
          _node(
            Alignment.centerLeft,
            Icons.terminal,
            'ATTACKER',
            'simulated bot',
            LabColors.red,
          ),
          _node(
            Alignment.centerRight,
            owned
                ? Icons.lock_open
                : shield > 0
                ? Icons.shield
                : Icons.dns,
            owned ? 'COMPROMISED' : 'LOGIN SERVER',
            target,
            owned
                ? LabColors.red
                : shield > 0
                ? LabColors.green
                : LabColors.text,
          ),
          if (shield > 0)
            Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Transform.scale(
                  scale: 1 + (1 - Curves.easeOutBack.transform(shield)) * .8,
                  child: _stamp(
                    '${_protectionName(_engaged(act, t))} ENGAGED',
                    LabColors.amber,
                    22,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Name of the most recent protection that has answered by time [t].
  String? _engaged(_Act act, int t) {
    String? name;
    for (var i = 0; i < act.slots.length; i++) {
      if (t >= act.slots[i].hit) name = act.run.attempts[i].protection ?? name;
    }
    return name;
  }

  Widget _node(
    Alignment alignment,
    IconData icon,
    String title,
    String detail,
    Color color,
  ) => Align(
    alignment: alignment,
    child: SizedBox(
      width: 170,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: LabColors.panel2,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
              boxShadow: [
                BoxShadow(color: color.withValues(alpha: .3), blurRadius: 28),
              ],
            ),
            child: Icon(icon, size: 42, color: color),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: LabText.code(
              size: 14,
              color: color,
              weight: FontWeight.w700,
              letterSpacing: 1.4,
            ),
          ),
          Text(detail, style: LabText.code(size: 12, color: LabColors.muted)),
        ],
      ),
    ),
  );

  Widget _cracker(int t, _Act act) {
    if (act.slots.isEmpty) return const SizedBox(height: 230);
    final i = act.current(t);
    final slot = act.slots[i];
    final attempt = act.run.attempts[i];
    final revealed = t >= slot.hit;
    final color = revealed ? _outcomeColor(attempt.outcome) : LabColors.text;
    final word = _guessText(act.run, i);

    // Characters spin and then lock in from left to right.
    final progress = ((t - slot.start) / (slot.hit - slot.start)).clamp(
      0.0,
      1.0,
    );
    final locked = (progress * word.length).floor();
    final random = math.Random(t ~/ 45 + i * 97);
    final shown = StringBuffer();
    for (var k = 0; k < word.length; k++) {
      shown.write(
        revealed || (k < locked && word != _masked)
            ? word[k]
            : _glyphs[random.nextInt(_glyphs.length)],
      );
    }
    final done = act.answered(t);
    return SizedBox(
      height: 230,
      child: _box(
        border: revealed ? color : LabColors.lineStrong,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TRYING PASSWORD  ${i + 1} / ${act.slots.length}',
                style: LabText.label(size: 12),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 76,
                child: Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          shown.toString(),
                          style: LabText.code(
                            size: 54,
                            color: color,
                            weight: FontWeight.w700,
                            letterSpacing: 3,
                          ),
                        ),
                      ),
                    ),
                    if (revealed) _stamp(_outcomeWord(attempt), color, 20),
                  ],
                ),
              ),
              SizedBox(
                height: 36,
                child: Text(
                  revealed ? attempt.reason : 'Sending guess…',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: LabColors.muted, fontSize: 13),
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  for (var k = 0; k < act.slots.length; k++)
                    Expanded(
                      child: Container(
                        height: 16,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: k < done
                              ? _outcomeColor(act.run.attempts[k].outcome)
                              : LabColors.panel2,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _console(int t, _Act act) {
    final done = act.answered(t);
    int count(String outcome) =>
        act.run.attempts.take(done).where((a) => a.outcome == outcome).length;
    final first = math.max(0, done - 17);
    return _box(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _counter('REJECTED', count('failure'), LabColors.red),
                _counter('BLOCKED', count('blocked'), LabColors.amber),
                _counter('SUCCESS', count('success'), LabColors.green),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Text('ATTACK LOG', style: LabText.label()),
            const SizedBox(height: 10),
            for (var i = first; i < done; i++)
              SizedBox(
                height: 24,
                child: Row(
                  children: [
                    Text(
                      '#${'${i + 1}'.padLeft(2, '0')}  ',
                      style: LabText.code(size: 13, color: LabColors.dim),
                    ),
                    Expanded(
                      child: Text(
                        '${act.run.attempts[i].username}:${_guessText(act.run, i)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: LabText.code(size: 13),
                      ),
                    ),
                    Text(
                      _outcomeWord(act.run.attempts[i]),
                      style: LabText.code(
                        size: 12,
                        color: _outcomeColor(act.run.attempts[i].outcome),
                        weight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            if (t >= act.start && t < act.end)
              Text(
                (t ~/ 350).isEven ? '> █' : '>',
                style: LabText.code(size: 13, color: LabColors.green),
              ),
          ],
        ),
      ),
    );
  }

  Widget _counter(String label, int value, Color color) => Expanded(
    child: Column(
      children: [
        Text(
          '$value',
          style: LabText.code(
            size: 40,
            color: value == 0 ? LabColors.dim : color,
            weight: FontWeight.w700,
          ),
        ),
        Text(label, style: LabText.label()),
      ],
    ),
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

  /// Large headline that slams in, with a brief red/green split as it lands.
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
    final username = widget.comparison.baseline.attempts.isEmpty
        ? 'lab.user'
        : widget.comparison.baseline.attempts.first.username;
    final script = [
      '> target account ........ $username',
      '> wordlist .............. ${widget.comparison.baseline.attemptCount} guesses',
      '> protections ........... OFF',
      '> starting simulated attack…',
    ].join('\n');
    final typed = (t / 1900 * script.length).clamp(0, script.length).floor();
    return _cover(LabColors.red, 1, [
      _headline('BRUTE FORCE ATTACK', LabColors.text, t),
      const SizedBox(height: 36),
      SizedBox(
        width: 620,
        height: 150,
        child: Text(
          '${script.substring(0, typed)}█',
          style: LabText.code(size: 21, color: LabColors.red, height: 1.7),
        ),
      ),
    ]);
  }

  Widget _baselineResult(int since) {
    // Let the final answer register before the screen takes over.
    if (since < 500) return const SizedBox.shrink();
    final won = widget.comparison.baseline.attackerSucceeded;
    final color = won ? LabColors.red : LabColors.green;
    return _cover(color, .94, [
      Icon(won ? Icons.lock_open : Icons.lock, size: 110, color: color),
      const SizedBox(height: 20),
      _headline(
        won ? 'ACCOUNT COMPROMISED' : 'ATTACK FAILED',
        color,
        since - 500,
      ),
      const SizedBox(height: 18),
      Text(
        won
            ? 'With protections off, the simulated attacker got in.'
            : 'The simulated attacker did not get in.',
        style: const TextStyle(fontSize: 22, color: LabColors.muted),
      ),
    ]);
  }

  Widget _switching(int since) => _cover(LabColors.green, 1, [
    const Icon(Icons.shield, size: 100, color: LabColors.green),
    const SizedBox(height: 20),
    _headline('SAME ATTACK AGAIN', LabColors.green, since),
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
        '${run.failedCount} rejected  ·  ${run.blockedCount} blocked  ·  ${run.successCount} successful',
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

/// Falling characters, scanlines and a coloured edge that pulses slowly.
class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.t, this.color, this.danger);
  final int t;
  final Color color;
  final double danger;

  static final List<TextPainter> _chars = [
    for (final alpha in [.22, .09])
      for (final c in '01ABCDEF#%'.split(''))
        TextPainter(
          text: TextSpan(
            text: c,
            style: LabText.code(
              size: 14,
              color: LabColors.green.withValues(alpha: alpha),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var column = 0; column < 52; column++) {
      final speed = .07 + (column * 37 % 11) * .014;
      final head = (t * speed + column * 211) % (size.height + 240);
      for (var k = 0; k < 9; k++) {
        final index = (column * 7 + k * 3 + t ~/ 140) % 10;
        _chars[index + (k < 3 ? 0 : 10)].paint(
          canvas,
          Offset(column * 25.0 + 4, head - k * 18),
        );
      }
    }
    final line = Paint()..color = Colors.black.withValues(alpha: .22);
    for (var y = 0.0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), line);
    }
    if (danger > 0) {
      // About one pulse every 1.6 s: dramatic without strobing.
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

/// The wire between attacker and server: guess packets, the shield they
/// bounce off, and the burst when the server answers.
class _LinkPainter extends CustomPainter {
  _LinkPainter({
    required this.t,
    required this.slot,
    required this.outcome,
    required this.shield,
    required this.owned,
    required this.running,
  });
  final int t;
  final _Slot? slot;
  final String outcome;
  final double shield;
  final bool owned, running;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2 - 22;
    const from = 150.0;
    final server = size.width - 150;
    final wall = server - 58;

    final wire = Paint()
      ..color = owned ? LabColors.red : LabColors.lineStrong
      ..strokeWidth = 2;
    for (var x = from; x < server; x += 18) {
      final shift = running ? (t / 16) % 18 : 0;
      canvas.drawLine(
        Offset(x + shift, y),
        Offset(math.min(x + shift + 9, server), y),
        wire,
      );
    }

    if (shield > 0) {
      final arc = Rect.fromCircle(
        center: Offset(size.width - 85, y),
        radius: 88 + (1 - shield) * 70,
      );
      for (final (width, alpha) in [(16.0, .16), (4.0, .95)]) {
        canvas.drawArc(
          arc,
          math.pi * .62,
          math.pi * .76,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeCap = StrokeCap.round
            ..color = LabColors.green.withValues(alpha: alpha * shield),
        );
      }
    }

    final s = slot;
    if (s == null || !running) return;
    final blocked = outcome == 'blocked';
    final stop = blocked ? wall : server - 46;
    final color = _outcomeColor(outcome);

    if (t < s.hit) {
      final p = (t - s.start) / (s.hit - s.start);
      for (var k = 0; k < 9; k++) {
        final q = p - k * .035;
        if (q < 0) break;
        canvas.drawCircle(
          Offset(from + (stop - from) * q, y),
          9 - k * .8,
          Paint()..color = LabColors.red.withValues(alpha: 1 - k * .11),
        );
      }
    } else {
      final p = ((t - s.hit) / (s.start + s.length - s.hit)).clamp(0.0, 1.0);
      final origin = Offset(stop, y);
      canvas.drawCircle(
        origin,
        10 + p * 46,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 1 - p),
      );
      for (var k = 0; k < 14; k++) {
        // Blocked packets shatter back toward the attacker.
        final angle = blocked
            ? math.pi * (.6 + .8 * k / 13)
            : math.pi * 2 * k / 14;
        final direction = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          origin + direction * (14 + p * 60),
          origin + direction * (24 + p * 76),
          Paint()
            ..strokeWidth = 2.5
            ..color = color.withValues(alpha: 1 - p),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinkPainter old) =>
      old.t != t || old.shield != shield || old.owned != owned;
}
