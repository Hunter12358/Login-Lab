import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/api_models.dart';
import '../../core/theme/app_theme.dart';

/// Full-screen cinematic replay of a finished credential-stuffing comparison.
///
/// Presentation only: it sends nothing and decides nothing. Every outcome,
/// counter and reason on screen comes from the [SimulationComparison] the
/// backend already returned. The whole scene is a pure function of one finite
/// [AnimationController], so it can be paused, skipped and replayed.
Future<void> showCredentialStuffingReplay(
  BuildContext context,
  SimulationComparison comparison,
) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: Colors.black,
  transitionDuration: const Duration(milliseconds: 250),
  pageBuilder: (context, _, _) =>
      CredentialStuffingReplay(comparison: comparison),
  transitionBuilder: (context, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

/// Weak, reused passwords of the lab's fixed credential-stuffing fixture, in
/// order. `null` marks a slot that is deliberately NOT shipped in the frontend
/// (it equals a real demo password), so it is always drawn masked.
const List<String?> _knownPasswords = [
  '123456',
  'password',
  'qwerty123',
  'admin123',
  'Summer2025!',
  'letmein',
  null,
  'Password1!',
  'Winter2024!',
  'Welcome2024!',
  null,
];

const _masked = '••••••••';
const _glyphs =
    r'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghkmnpqrstuvwxyz0123456789!@#$%&*?';

String _guessText(SimulationRun run, int i) {
  if (run.attempts.length != _knownPasswords.length) return _masked;
  if (run.attempts[i].outcome == 'success') return _masked;
  return _knownPasswords[i] ?? _masked;
}

Color _outcomeColor(String outcome) => switch (outcome) {
  'success' => LabColors.red,
  'blocked' || 'challenged' => LabColors.amber,
  _ => LabColors.muted,
};

String _outcomeWord(SimulationAttempt a) => switch (a.outcome) {
  'success' => 'ACCESS GRANTED',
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

List<String> _targetNames(SimulationRun run) {
  final seen = <String>[];
  for (final a in run.attempts) {
    if (!seen.contains(a.username)) seen.add(a.username);
  }
  if (seen.isEmpty) seen.add('lab.user');
  return seen.take(2).toList();
}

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

  /// Moment the credential reaches the account and the answer is revealed.
  int get hit => start + (length * .6).round();
}

class _Act {
  _Act(this.run, this.start) {
    var at = start;
    var blockedSeen = 0;
    for (final attempt in run.attempts) {
      // Show the first couple of blocks slowly, then let the rest hammer fast.
      var length = 380;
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

  /// 0..1 shield strength around [name], rising once a protection engaged.
  double shield(String name, int t) {
    for (var i = 0; i < slots.length; i++) {
      final a = run.attempts[i];
      if (a.protection != null &&
          (a.username == name || a.protection == 'rate_limit')) {
        return ((t - slots[i].hit) / 450).clamp(0.0, 1.0);
      }
    }
    return 0.0;
  }

  bool owned(String name, int t) {
    for (var i = 0; i < slots.length; i++) {
      final a = run.attempts[i];
      if (a.outcome == 'success' && a.username == name && t >= slots[i].hit) {
        return true;
      }
    }
    return false;
  }

  /// Most recent protection that has answered for [name] by time [t].
  String? protectionFor(String name, int t) {
    String? found;
    for (var i = 0; i < slots.length; i++) {
      final a = run.attempts[i];
      if (t >= slots[i].hit &&
          a.protection != null &&
          (a.username == name || a.protection == 'rate_limit')) {
        found = a.protection;
      }
    }
    return found;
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

class CredentialStuffingReplay extends StatefulWidget {
  const CredentialStuffingReplay({super.key, required this.comparison});
  final SimulationComparison comparison;

  @override
  State<CredentialStuffingReplay> createState() =>
      _CredentialStuffingReplayState();
}

class _CredentialStuffingReplayState extends State<CredentialStuffingReplay>
    with SingleTickerProviderStateMixin {
  late final _Timeline _line = _Timeline(widget.comparison);
  late final List<String> _names = _targetNames(widget.comparison.baseline);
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
        // A fixed 16:9 stage that scales to any projector or window.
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
        key: const ValueKey('stuffing-replay-close'),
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

  // -------------------------------------------------------------------------
  // Network: combo list -> bot swarm -> two target accounts
  // -------------------------------------------------------------------------

  static const _listRight = 236.0;

  Offset _hub(Size s) => Offset(s.width * .5, s.height / 2);
  Offset _target(Size s, int k) =>
      Offset(s.width - 109, s.height * (k == 0 ? .27 : .73));

  Widget _network(int t, _Act act) {
    final attempts = act.run.attempts;
    final i = attempts.isEmpty ? 0 : act.current(t);
    final slot = act.slots.isEmpty ? null : act.slots[i];
    final attempt = attempts.isEmpty ? null : attempts[i];
    final running = t >= act.start && t < act.end;

    final shields = [for (final n in _names) act.shield(n, t)];
    final owned = [for (final n in _names) act.owned(n, t)];
    final strongest = shields.fold<double>(0, math.max);
    var engagedName = 'PROTECTION';
    for (var k = 0; k < _names.length; k++) {
      final p = act.protectionFor(_names[k], t);
      if (p != null) engagedName = _protectionName(p);
    }
    var targetIndex = 0;
    if (attempt != null) {
      final idx = _names.indexOf(attempt.username);
      targetIndex = idx < 0 ? 0 : idx;
    }

    return _box(
      child: LayoutBuilder(
        builder: (context, box) {
          final size = Size(box.maxWidth, box.maxHeight);
          final hub = _hub(size);
          final targets = [
            for (var k = 0; k < _names.length; k++) _target(size, k),
          ];
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _SwarmPainter(
                    t: t,
                    slot: slot,
                    outcome: attempt?.outcome ?? 'failure',
                    targetIndex: targetIndex,
                    shields: shields,
                    owned: owned,
                    running: running,
                    hub: hub,
                    targets: targets,
                    listRight: _listRight,
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 16,
                bottom: 16,
                width: 220,
                child: _comboList(t, act),
              ),
              Positioned(
                left: hub.dx - 85,
                top: hub.dy - 42,
                width: 170,
                child: _node(
                  Icons.hub,
                  'BOT SWARM',
                  'simulated · local',
                  LabColors.red,
                ),
              ),
              for (var k = 0; k < _names.length; k++)
                Positioned(
                  left: targets[k].dx - 85,
                  top: targets[k].dy - 42,
                  width: 170,
                  child: _targetNode(act, _names[k], t, shields[k]),
                ),
              if (strongest > 0)
                Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: Transform.scale(
                      scale:
                          1 +
                          (1 - Curves.easeOutBack.transform(strongest)) * .8,
                      child: _stamp(
                        '$engagedName ENGAGED',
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

  Widget _targetNode(_Act act, String name, int t, double shield) {
    final owned = act.owned(name, t);
    final color = owned
        ? LabColors.red
        : shield > 0
        ? LabColors.green
        : LabColors.text;
    final icon = owned
        ? Icons.lock_open
        : shield > 0
        ? Icons.shield
        : Icons.person;
    final title = owned
        ? 'COMPROMISED'
        : shield > 0
        ? _protectionName(act.protectionFor(name, t))
        : 'ACCOUNT';
    return _node(icon, title, name, color);
  }

  Widget _node(IconData icon, String title, String detail, Color color) =>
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LabText.code(
              size: 13,
              color: color,
              weight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LabText.code(size: 12, color: LabColors.muted),
          ),
        ],
      );

  Widget _comboList(int t, _Act act) {
    final attempts = act.run.attempts;
    final cur = attempts.isEmpty ? -1 : act.current(t);
    final done = act.answered(t);
    const rows = 11;
    final first = attempts.length <= rows
        ? 0
        : (cur - 5).clamp(0, attempts.length - rows);
    final last = math.min(attempts.length, first + rows);
    return ClipRect(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('LEAKED COMBO LIST', style: LabText.label(size: 11)),
          const SizedBox(height: 3),
          Text(
            'fictional · ${attempts.length} pairs',
            style: LabText.code(size: 11, color: LabColors.dim),
          ),
          const SizedBox(height: 10),
          for (var i = first; i < last; i++)
            Container(
              height: 25,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: i == cur && i >= done
                    ? LabColors.amber.withValues(alpha: .14)
                    : Colors.transparent,
                border: Border(
                  left: BorderSide(
                    color: i < done
                        ? _outcomeColor(attempts[i].outcome)
                        : LabColors.line,
                    width: 2,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    '${i + 1}'.padLeft(2, '0'),
                    style: LabText.code(size: 11, color: LabColors.dim),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${attempts[i].username}:${_guessText(act.run, i)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LabText.code(
                        size: 11.5,
                        color: i < done
                            ? _outcomeColor(attempts[i].outcome)
                            : (i == cur ? LabColors.text : LabColors.muted),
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

  // -------------------------------------------------------------------------
  // Current credential pair + console
  // -------------------------------------------------------------------------

  Widget _cracker(int t, _Act act) {
    if (act.slots.isEmpty) return const SizedBox(height: 230);
    final i = act.current(t);
    final slot = act.slots[i];
    final attempt = act.run.attempts[i];
    final revealed = t >= slot.hit;
    final color = revealed ? _outcomeColor(attempt.outcome) : LabColors.text;
    final word = _guessText(act.run, i);

    // Password characters spin and then lock in from left to right.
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
                'TESTING REUSED CREDENTIAL  ${i + 1} / ${act.slots.length}',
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
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: attempt.username,
                                style: LabText.code(
                                  size: 44,
                                  color: LabColors.muted,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text: '  :  ',
                                style: LabText.code(
                                  size: 44,
                                  color: LabColors.amber,
                                  weight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text: shown.toString(),
                                style: LabText.code(
                                  size: 44,
                                  color: color,
                                  weight: FontWeight.w700,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (revealed) _stamp(_outcomeWord(attempt), color, 18),
                  ],
                ),
              ),
              SizedBox(
                height: 36,
                child: Text(
                  revealed ? attempt.reason : 'Trying this pair on the account…',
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
    final taken = <String>{
      for (final a in act.run.attempts.take(done))
        if (a.outcome == 'success') a.username,
    };
    final first = math.max(0, done - 15);
    return _box(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _counter('REJECTED', count('failure'), LabColors.muted),
                _counter('BLOCKED', count('blocked'), LabColors.amber),
                _counter('SUCCESS', count('success'), LabColors.red),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('ACCOUNTS TAKEN OVER', style: LabText.label()),
                const Spacer(),
                Text(
                  '${taken.length} / ${_names.length}',
                  style: LabText.code(
                    size: 16,
                    weight: FontWeight.w700,
                    color: taken.isEmpty ? LabColors.dim : LabColors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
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
                        size: 11,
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
    final base = widget.comparison.baseline;
    final script = [
      '> source ............ leaked combo list (fictional)',
      '> pairs loaded ...... ${base.attemptCount}',
      '> targets ........... ${_names.join(', ')}',
      '> protections ....... OFF',
      '> replaying reused logins…',
    ].join('\n');
    final typed = (t / 1900 * script.length).clamp(0, script.length).floor();
    return _cover(LabColors.red, 1, [
      _headline('CREDENTIAL STUFFING', LabColors.text, t),
      const SizedBox(height: 36),
      SizedBox(
        width: 700,
        height: 180,
        child: Text(
          '${script.substring(0, typed)}█',
          style: LabText.code(size: 20, color: LabColors.red, height: 1.7),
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
        won ? 'ACCOUNT TAKEN OVER' : 'ATTACK FAILED',
        color,
        since - 500,
      ),
      const SizedBox(height: 18),
      Text(
        won
            ? 'With protections off, a reused password opened a real account.'
            : 'The simulated attacker did not get in.',
        style: const TextStyle(fontSize: 22, color: LabColors.muted),
      ),
    ]);
  }

  Widget _switching(int since) => _cover(LabColors.green, 1, [
    const Icon(Icons.shield, size: 100, color: LabColors.green),
    const SizedBox(height: 20),
    _headline('SAME LIST AGAIN', LabColors.green, since),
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
            ? 'ACCOUNT TAKEN OVER'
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

/// Falling "dump file" characters, scanlines and a coloured edge pulse.
class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.t, this.color, this.danger);
  final int t;
  final Color color;
  final double danger;

  static final List<TextPainter> _chars = [
    for (final alpha in [.22, .09])
      for (final c in '@:.#01xX*'.split(''))
        TextPainter(
          text: TextSpan(
            text: c,
            style: LabText.code(
              size: 14,
              color: LabColors.amber.withValues(alpha: alpha),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (var column = 0; column < 52; column++) {
      final speed = .06 + (column * 37 % 11) * .013;
      final head = (t * speed + column * 211) % (size.height + 240);
      for (var k = 0; k < 9; k++) {
        final index = (column * 7 + k * 3 + t ~/ 140) % 9;
        _chars[index + (k < 3 ? 0 : 9)].paint(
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

/// The wires between combo list, bot swarm and the two target accounts: guess
/// packets, the shields they bounce off, and the burst when an account answers.
class _SwarmPainter extends CustomPainter {
  _SwarmPainter({
    required this.t,
    required this.slot,
    required this.outcome,
    required this.targetIndex,
    required this.shields,
    required this.owned,
    required this.running,
    required this.hub,
    required this.targets,
    required this.listRight,
  });
  final int t;
  final _Slot? slot;
  final String outcome;
  final int targetIndex;
  final List<double> shields;
  final List<bool> owned;
  final bool running;
  final Offset hub;
  final List<Offset> targets;
  final double listRight;

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    final d = b - a;
    final len = d.distance;
    if (len < 1) return;
    final u = d / len;
    final shift = running ? (t / 16) % 18 : 0.0;
    for (var x = -18.0 + shift; x < len; x += 18) {
      final s = math.max(0.0, x);
      final e = math.min(len, x + 9);
      if (e > s) canvas.drawLine(a + u * s, a + u * e, paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // List -> hub feed line.
    final feedStart = Offset(listRight, hub.dy);
    final feedEnd = Offset(hub.dx - 46, hub.dy);
    _dashed(
      canvas,
      feedStart,
      feedEnd,
      Paint()
        ..color = LabColors.lineStrong
        ..strokeWidth = 2,
    );

    // Proxy dots orbiting the hub.
    for (var k = 0; k < 8; k++) {
      final angle = t / 600 + k * math.pi / 4;
      canvas.drawCircle(
        hub + Offset(math.cos(angle), math.sin(angle)) * 62,
        3.5,
        Paint()..color = LabColors.red.withValues(alpha: .7),
      );
    }

    // Hub -> target wires and shields.
    for (var k = 0; k < targets.length; k++) {
      final target = targets[k];
      final dir = (target - hub) / (target - hub).distance;
      _dashed(
        canvas,
        hub + dir * 46,
        target - dir * 48,
        Paint()
          ..color = owned[k] ? LabColors.red : LabColors.lineStrong
          ..strokeWidth = 2,
      );
      final shield = shields[k];
      if (shield > 0) {
        final toHub = math.atan2(hub.dy - target.dy, hub.dx - target.dx);
        final arc = Rect.fromCircle(
          center: target,
          radius: 62 + (1 - shield) * 40,
        );
        for (final (width, alpha) in [(14.0, .16), (4.0, .95)]) {
          canvas.drawArc(
            arc,
            toHub - math.pi * .42,
            math.pi * .84,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = width
              ..strokeCap = StrokeCap.round
              ..color = LabColors.green.withValues(alpha: alpha * shield),
          );
        }
      }
    }

    final s = slot;
    if (s == null || !running || targets.isEmpty) return;
    final ti = targetIndex.clamp(0, targets.length - 1);
    final target = targets[ti];
    final dir = (target - hub) / (target - hub).distance;
    final blocked = outcome == 'blocked';
    final start = hub + dir * 46;
    final stop = target - dir * (blocked ? 78 : 50);
    final color = outcome == 'success'
        ? LabColors.red
        : blocked || outcome == 'challenged'
        ? LabColors.amber
        : LabColors.muted;

    if (t < s.hit) {
      final p = ((t - s.start) / (s.hit - s.start)).clamp(0.0, 1.0);
      if (p < .3) {
        // The credential leaves the combo list for the swarm.
        final pos = Offset.lerp(feedStart, feedEnd, p / .3)!;
        canvas.drawRect(
          Rect.fromCenter(center: pos, width: 16, height: 10),
          Paint()..color = LabColors.amber,
        );
      } else {
        final q = (p - .3) / .7;
        for (var j = 0; j < 9; j++) {
          final qq = q - j * .04;
          if (qq < 0) break;
          canvas.drawCircle(
            Offset.lerp(start, stop, qq)!,
            8 - j * .7,
            Paint()..color = LabColors.red.withValues(alpha: 1 - j * .11),
          );
        }
      }
    } else {
      final p = ((t - s.hit) / (s.start + s.length - s.hit)).clamp(0.0, 1.0);
      canvas.drawCircle(
        stop,
        10 + p * 46,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color.withValues(alpha: 1 - p),
      );
      final backAngle = math.atan2(hub.dy - stop.dy, hub.dx - stop.dx);
      for (var k = 0; k < 14; k++) {
        // Blocked packets shatter back toward the swarm.
        final angle = blocked
            ? backAngle - math.pi * .4 + math.pi * .8 * k / 13
            : math.pi * 2 * k / 14;
        final d = Offset(math.cos(angle), math.sin(angle));
        canvas.drawLine(
          stop + d * (14 + p * 60),
          stop + d * (24 + p * 76),
          Paint()
            ..strokeWidth = 2.5
            ..color = color.withValues(alpha: 1 - p),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_SwarmPainter old) => true;
}