import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ════════════════════════════════════════════════════════════
//  ENTRY POINT – retire main() si tu intègres dans un projet
// ════════════════════════════════════════════════════════════
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const PomodoroApp());
}

class PomodoroApp extends StatelessWidget {
  const PomodoroApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Roboto', useMaterial3: true),
    home: const PomodoroScreen(),
  );
}

// ════════════════════════════════════════════════════════════
//  CONSTANTES DE THÈME
// ════════════════════════════════════════════════════════════
abstract final class _C {
  static const bg = Color.fromARGB(255, 255, 255, 255);
  static const primary = Color(0xFF3A7D6C); // travail
  static const primaryDeep = Color(0xFF1E4D42);
  static const accent = Color(0xFFE8885A); // pause courte
  static const longBreak = Color(0xFF4A90D9); // pause longue
  static const cardBg = Colors.white;
  static const textDark = Color(0xFF0F2E28);
  static const textSub = Color(0xFF7A9992);
  static const disabled = Color(0xFFBFCECB);
  static const danger = Color(0xFFE05C5C);

  static const grad = LinearGradient(
    colors: [Color(0xFF3A8C78), Color(0xFF2D6B5A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient gradFor(TimerPhase p) {
    switch (p) {
      case TimerPhase.work:
        return grad;
      case TimerPhase.shortBreak:
        return const LinearGradient(
          colors: [Color(0xFFEF9A6B), Color(0xFFE8885A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case TimerPhase.longBreak:
        return const LinearGradient(
          colors: [Color(0xFF5FA3E8), Color(0xFF4A90D9)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  static Color colorFor(TimerPhase p) {
    switch (p) {
      case TimerPhase.work:
        return primary;
      case TimerPhase.shortBreak:
        return accent;
      case TimerPhase.longBreak:
        return longBreak;
    }
  }
}

enum TimerPhase { work, shortBreak, longBreak }

// ════════════════════════════════════════════════════════════
//  MODÈLE
// ════════════════════════════════════════════════════════════
class PomodoroModel {
  final String id;
  final String label;
  final int workMinutes;
  final int shortBreakMinutes;
  final int longBreakMinutes;
  final int sessionsBeforeLongBreak;
  final int completedSessions;

  PomodoroModel({
    required this.id,
    required this.label,
    this.workMinutes = 25,
    this.shortBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.sessionsBeforeLongBreak = 4,
    this.completedSessions = 0,
  });

  String get durationLabel =>
      '$workMinutes min · pause ${shortBreakMinutes}min';

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'workMinutes': workMinutes,
    'shortBreakMinutes': shortBreakMinutes,
    'longBreakMinutes': longBreakMinutes,
    'sessionsBeforeLongBreak': sessionsBeforeLongBreak,
    'completedSessions': completedSessions,
  };

  factory PomodoroModel.fromJson(Map<String, dynamic> json) => PomodoroModel(
    id: json['id'] ?? '',
    label: json['label'] ?? '',
    workMinutes: json['workMinutes'] ?? 25,
    shortBreakMinutes: json['shortBreakMinutes'] ?? 5,
    longBreakMinutes: json['longBreakMinutes'] ?? 15,
    sessionsBeforeLongBreak: json['sessionsBeforeLongBreak'] ?? 4,
    completedSessions: json['completedSessions'] ?? 0,
  );

  PomodoroModel copyWith({
    String? label,
    int? workMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsBeforeLongBreak,
    int? completedSessions,
  }) => PomodoroModel(
    id: id,
    label: label ?? this.label,
    workMinutes: workMinutes ?? this.workMinutes,
    shortBreakMinutes: shortBreakMinutes ?? this.shortBreakMinutes,
    longBreakMinutes: longBreakMinutes ?? this.longBreakMinutes,
    sessionsBeforeLongBreak:
    sessionsBeforeLongBreak ?? this.sessionsBeforeLongBreak,
    completedSessions: completedSessions ?? this.completedSessions,
  );
}

// ════════════════════════════════════════════════════════════
//  ÉCRAN PRINCIPAL
// ════════════════════════════════════════════════════════════
class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});
  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen>
    with TickerProviderStateMixin {
  final List<PomodoroModel> _tasks = [
    PomodoroModel(
      id: '1',
      label: 'Révisions',
      workMinutes: 25,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
    ),
    PomodoroModel(
      id: '2',
      label: 'Deep Work',
      workMinutes: 50,
      shortBreakMinutes: 10,
      longBreakMinutes: 20,
    ),
    PomodoroModel(
      id: '3',
      label: 'Lecture',
      workMinutes: 30,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
    ),
  ];

  late String _selectedId = _tasks.first.id;
  late final AnimationController _bannerAnim;

  Timer? _ticker;
  TimerPhase _phase = TimerPhase.work;
  late int _totalSeconds = _tasks.first.workMinutes * 60;
  late int _secondsLeft = _totalSeconds;
  bool _isRunning = false;
  int _cycleCount = 0; // sessions de travail complétées dans le cycle actuel

  PomodoroModel get _selectedTask =>
      _tasks.firstWhere((t) => t.id == _selectedId, orElse: () => _tasks.first);

  @override
  void initState() {
    super.initState();
    _bannerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _bannerAnim.dispose();
    _ticker?.cancel();
    super.dispose();
  }

  // ── logique du minuteur ────────────────────────────────────
  int _minutesFor(TimerPhase p, PomodoroModel t) {
    switch (p) {
      case TimerPhase.work:
        return t.workMinutes;
      case TimerPhase.shortBreak:
        return t.shortBreakMinutes;
      case TimerPhase.longBreak:
        return t.longBreakMinutes;
    }
  }

  void _selectTask(PomodoroModel t) {
    if (_isRunning) return; // évite de changer pendant une session active
    HapticFeedback.selectionClick();
    setState(() {
      _selectedId = t.id;
      _phase = TimerPhase.work;
      _cycleCount = 0;
      _totalSeconds = t.workMinutes * 60;
      _secondsLeft = _totalSeconds;
    });
  }

  void _toggleRun() {
    HapticFeedback.mediumImpact();
    if (_isRunning) {
      _ticker?.cancel();
      setState(() => _isRunning = false);
    } else {
      setState(() => _isRunning = true);
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    if (_secondsLeft <= 1) {
      setState(() => _secondsLeft = 0);
      _ticker?.cancel();
      _isRunning = false;
      _completePhase();
    } else {
      setState(() => _secondsLeft -= 1);
    }
  }

  void _reset() {
    HapticFeedback.lightImpact();
    _ticker?.cancel();
    setState(() {
      _isRunning = false;
      _phase = TimerPhase.work;
      _cycleCount = 0;
      _totalSeconds = _selectedTask.workMinutes * 60;
      _secondsLeft = _totalSeconds;
    });
  }

  void _skip() {
    HapticFeedback.selectionClick();
    _ticker?.cancel();
    setState(() => _isRunning = false);
    _completePhase(skipped: true);
  }

  void _completePhase({bool skipped = false}) {
    final task = _selectedTask;
    TimerPhase next;

    if (_phase == TimerPhase.work) {
      _cycleCount += 1;
      if (!skipped) {
        final idx = _tasks.indexWhere((t) => t.id == task.id);
        if (idx != -1) {
          setState(() {
            _tasks[idx] = task.copyWith(
              completedSessions: task.completedSessions + 1,
            );
          });
        }
      }
      next = (_cycleCount % task.sessionsBeforeLongBreak == 0)
          ? TimerPhase.longBreak
          : TimerPhase.shortBreak;
    } else {
      next = TimerPhase.work;
    }

    if (!skipped) {
      _showCompleteDialog(previousPhase: _phase, nextPhase: next);
    }

    setState(() {
      _phase = next;
      _totalSeconds = _minutesFor(next, task) * 60;
      _secondsLeft = _totalSeconds;
    });
  }

  void _showCompleteDialog({
    required TimerPhase previousPhase,
    required TimerPhase nextPhase,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _CompleteDialog(
        previousPhase: previousPhase,
        nextPhase: nextPhase,
        onStart: () {
          if (Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
          setState(() => _isRunning = true);
          _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
        },
        onLater: () {
          if (Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
        },
      ),
    );
  }

  // ── gestion des tâches / presets ───────────────────────────
  Future<void> _openSheet({PomodoroModel? existing}) async {
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<PomodoroModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _TaskSheet(existing: existing),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (existing != null) {
        final idx = _tasks.indexOf(existing);
        if (idx != -1) _tasks[idx] = result;
        if (_selectedId == existing.id) {
          _selectedId = result.id;
          if (!_isRunning) {
            _phase = TimerPhase.work;
            _cycleCount = 0;
            _totalSeconds = result.workMinutes * 60;
            _secondsLeft = _totalSeconds;
          }
        }
      } else {
        _tasks.add(result);
      }
    });
  }

  void _delete(PomodoroModel t) {
    HapticFeedback.lightImpact();
    setState(() {
      _tasks.remove(t);
      if (_tasks.isEmpty) return;
      if (_selectedId == t.id) {
        _selectedId = _tasks.first.id;
        if (!_isRunning) {
          _phase = TimerPhase.work;
          _cycleCount = 0;
          _totalSeconds = _tasks.first.workMinutes * 60;
          _secondsLeft = _totalSeconds;
        }
      }
    });
  }

  String _phaseLabel(TimerPhase p) {
    switch (p) {
      case TimerPhase.work:
        return 'FOCUS';
      case TimerPhase.shortBreak:
        return 'PAUSE COURTE';
      case TimerPhase.longBreak:
        return 'PAUSE LONGUE';
    }
  }

  String _formatTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // ── build ────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildBanner()),
            SliverToBoxAdapter(child: _buildTimer()),
            SliverToBoxAdapter(child: _buildSectionTitle()),
            if (_tasks.isEmpty)
              SliverToBoxAdapter(child: _buildEmpty())
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                      (_, i) => _TaskTile(
                    key: ValueKey(_tasks[i].id),
                    task: _tasks[i],
                    index: i,
                    selected: _tasks[i].id == _selectedId,
                    locked: _isRunning,
                    onSelect: () => _selectTask(_tasks[i]),
                    onEdit: () => _openSheet(existing: _tasks[i]),
                    onDelete: () => _delete(_tasks[i]),
                  ),
                  childCount: _tasks.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      floatingActionButton: _AddFab(onTap: () => _openSheet()),
    );
  }

  Widget _buildBanner() {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero)
          .animate(
        CurvedAnimation(parent: _bannerAnim, curve: Curves.easeOutCubic),
      ),
      child: FadeTransition(
        opacity: _bannerAnim,
        child: Container(
          margin: const EdgeInsets.fromLTRB(24, 20, 24, 0),
          height: 110,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF2D6B5A), Color(0xFF3A8C78)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: _C.primary.withAlpha(90),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(right: -20, top: -30, child: _oval(110, 0.06)),
              Positioned(right: 30, bottom: -40, child: _oval(90, 0.05)),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: _C.primaryDeep,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.timer_rounded,
                        color: _C.accent,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Reste concentré',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            'Choisis une tâche et lance ta session Pomodoro.',
                            style: TextStyle(
                              color: Colors.white.withAlpha(178),
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _oval(double size, double opacity) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withOpacity(opacity),
    ),
  );

  Widget _buildTimer() {
    final progress = _totalSeconds == 0
        ? 0.0
        : 1 - (_secondsLeft / _totalSeconds);
    final color = _C.colorFor(_phase);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 4),
      child: Column(
        children: [
          Text(
            _selectedTask.label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: _C.textSub,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 250,
            height: 250,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 250,
                  height: 250,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0.0, 1.0),
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    backgroundColor: color.withAlpha(28),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _phaseLabel(_phase),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: color,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatTime(_secondsLeft),
                      style: const TextStyle(
                        fontSize: 52,
                        fontWeight: FontWeight.w900,
                        color: _C.textDark,
                        letterSpacing: -2,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Session ${_cycleCount + 1} · ${_selectedTask.sessionsBeforeLongBreak} avant pause longue',
                      style: const TextStyle(fontSize: 11, color: _C.textSub),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundIconButton(
                icon: Icons.refresh_rounded,
                onTap: _reset,
                small: true,
              ),
              const SizedBox(width: 20),
              GestureDetector(
                onTap: _toggleRun,
                child: Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    gradient: _C.gradFor(_phase),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: color.withAlpha(110),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(
                    _isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
              ),
              const SizedBox(width: 20),
              _RoundIconButton(
                icon: Icons.skip_next_rounded,
                onTap: _skip,
                small: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 4),
    child: Text(
      '${_tasks.length} tâche${_tasks.length != 1 ? 's' : ''}',
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _C.textSub,
        letterSpacing: 0.8,
      ),
    ),
  );

  Widget _buildEmpty() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        Icon(Icons.playlist_add_rounded, size: 56, color: _C.disabled),
        SizedBox(height: 14),
        Text(
          'Aucune tâche',
          style: TextStyle(
            color: _C.textSub,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 6),
        Text(
          'Appuie sur + pour en ajouter une',
          style: TextStyle(color: _C.disabled, fontSize: 13),
        ),
      ],
    ),
  );
}

// ════════════════════════════════════════════════════════════
//  PETIT BOUTON ROND (reset / skip)
// ════════════════════════════════════════════════════════════
class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool small;
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: small ? 50 : 60,
      height: small ? 50 : 60,
      decoration: BoxDecoration(
        color: _C.bg,
        shape: BoxShape.circle,
        border: Border.all(color: _C.disabled, width: 1.5),
      ),
      child: Icon(icon, color: _C.textSub, size: small ? 22 : 26),
    ),
  );
}

// ════════════════════════════════════════════════════════════
//  TILE TÂCHE
// ════════════════════════════════════════════════════════════
class _TaskTile extends StatefulWidget {
  final PomodoroModel task;
  final int index;
  final bool selected;
  final bool locked;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TaskTile({
    super.key,
    required this.task,
    required this.index,
    required this.selected,
    required this.locked,
    required this.onSelect,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<_TaskTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enter;
  bool _revealed = false;

  @override
  void initState() {
    super.initState();
    _enter = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    Future.delayed(Duration(milliseconds: 80 * widget.index), () {
      if (mounted) _enter.forward();
    });
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.task;
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0.2, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: _enter, curve: Curves.easeOutCubic)),
      child: FadeTransition(
        opacity: _enter,
        child: GestureDetector(
          onLongPress: () {
            HapticFeedback.heavyImpact();
            setState(() => _revealed = !_revealed);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 7),
            decoration: BoxDecoration(
              color: _C.cardBg,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(13),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
              border: Border.all(
                color: widget.selected
                    ? _C.primary.withAlpha(120)
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(
                children: [
                  InkWell(
                    onTap: widget.locked ? null : widget.onSelect,
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 18, 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 4,
                            height: 52,
                            margin: const EdgeInsets.only(right: 16),
                            decoration: BoxDecoration(
                              color: widget.selected
                                  ? _C.primary
                                  : _C.disabled,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  t.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: widget.selected
                                        ? _C.textDark
                                        : _C.textSub,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: widget.selected
                                            ? _C.primary.withAlpha(26)
                                            : _C.bg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        t.durationLabel,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                          color: widget.selected
                                              ? _C.primary
                                              : _C.disabled,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '🔥 ${t.completedSessions}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: _C.textSub,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: widget.onEdit,
                            icon: const Icon(
                              Icons.edit_rounded,
                              color: _C.textSub,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 250),
                    crossFadeState: _revealed
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    firstChild: const SizedBox(width: double.infinity),
                    secondChild: InkWell(
                      onTap: () {
                        setState(() => _revealed = false);
                        widget.onDelete();
                      },
                      child: Container(
                        width: double.infinity,
                        color: _C.danger.withAlpha(20),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: _C.danger,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Supprimer la tâche',
                              style: TextStyle(
                                color: _C.danger,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  BOUTON FAB
// ════════════════════════════════════════════════════════════
class _AddFab extends StatefulWidget {
  final VoidCallback onTap;
  const _AddFab({required this.onTap});
  @override
  State<_AddFab> createState() => _AddFabState();
}

class _AddFabState extends State<_AddFab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _pressed = true),
    onTapUp: (_) {
      setState(() => _pressed = false);
      widget.onTap();
    },
    onTapCancel: () => setState(() => _pressed = false),
    child: AnimatedScale(
      scale: _pressed ? 0.92 : 1.0,
      duration: const Duration(milliseconds: 120),
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          gradient: _C.grad,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: _C.primary.withAlpha(115),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
      ),
    ),
  );
}

// ════════════════════════════════════════════════════════════
//  STEPPER RÉUTILISABLE (minutes / sessions)
// ════════════════════════════════════════════════════════════
class _Stepper extends StatelessWidget {
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  const _Stepper({
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 120,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: _C.bg,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _C.textDark,
            ),
          ),
        ),
        _stepBtn(Icons.remove_rounded, () {
          if (value > min) onChanged(value - 1);
        }),
        SizedBox(
          width: 40,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _C.primary,
            ),
          ),
        ),
        _stepBtn(Icons.add_rounded, () {
          if (value < max) onChanged(value + 1);
        }),
      ],
    ),
  );

  Widget _stepBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    child: Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: _C.primary.withAlpha(26),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: _C.primary),
    ),
  );
}

// ════════════════════════════════════════════════════════════
//  BOTTOM SHEET AJOUT / ÉDITION D'UNE TÂCHE
// ════════════════════════════════════════════════════════════
class _TaskSheet extends StatefulWidget {
  final PomodoroModel? existing;
  const _TaskSheet({this.existing});
  @override
  State<_TaskSheet> createState() => _TaskSheetState();
}

class _TaskSheetState extends State<_TaskSheet> {
  late TextEditingController _labelCtrl;
  late int _work;
  late int _shortBreak;
  late int _longBreak;
  late int _sessions;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _labelCtrl = TextEditingController(text: e?.label ?? '');
    _work = e?.workMinutes ?? 25;
    _shortBreak = e?.shortBreakMinutes ?? 5;
    _longBreak = e?.longBreakMinutes ?? 15;
    _sessions = e?.sessionsBeforeLongBreak ?? 4;
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final label = _labelCtrl.text.trim().isEmpty
        ? 'Tâche'
        : _labelCtrl.text.trim();
    Navigator.of(context).pop(
      PomodoroModel(
        id: widget.existing?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        label: label,
        workMinutes: _work,
        shortBreakMinutes: _shortBreak,
        longBreakMinutes: _longBreak,
        sessionsBeforeLongBreak: _sessions,
        completedSessions: widget.existing?.completedSessions ?? 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20, top: 10),
                decoration: BoxDecoration(
                  color: _C.disabled,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                widget.existing != null
                    ? 'Modifier la tâche'
                    : 'Nouvelle tâche',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: _C.textDark,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 22),
              TextField(
                controller: _labelCtrl,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _C.textDark,
                ),
                decoration: InputDecoration(
                  labelText: 'Nom de la tâche',
                  labelStyle: const TextStyle(
                    color: _C.textSub,
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: _C.bg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: _C.primary,
                      width: 1.5,
                    ),
                  ),
                  prefixIcon: const Icon(
                    Icons.edit_note_rounded,
                    color: _C.primary,
                    size: 20,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _Stepper(
                label: 'Durée de travail (min)',
                value: _work,
                min: 1,
                max: 180,
                onChanged: (v) => setState(() => _work = v),
              ),
              const SizedBox(height: 10),
              _Stepper(
                label: 'Pause courte (min)',
                value: _shortBreak,
                min: 1,
                max: 60,
                onChanged: (v) => setState(() => _shortBreak = v),
              ),
              const SizedBox(height: 10),
              _Stepper(
                label: 'Pause longue (min)',
                value: _longBreak,
                min: 1,
                max: 90,
                onChanged: (v) => setState(() => _longBreak = v),
              ),
              const SizedBox(height: 10),
              _Stepper(
                label: 'Sessions avant pause longue',
                value: _sessions,
                min: 1,
                max: 12,
                onChanged: (v) => setState(() => _sessions = v),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: _C.bg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Center(
                          child: Text(
                            'Annuler',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _C.textSub,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: GestureDetector(
                      onTap: _save,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          gradient: _C.grad,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: _C.primary.withAlpha(90),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            widget.existing != null
                                ? 'Mettre à jour'
                                : 'Enregistrer',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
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
}

// ════════════════════════════════════════════════════════════
//  DIALOG FIN DE PHASE (travail terminé / pause terminée)
// ════════════════════════════════════════════════════════════
class _CompleteDialog extends StatefulWidget {
  final TimerPhase previousPhase;
  final TimerPhase nextPhase;
  final VoidCallback onStart;
  final VoidCallback onLater;
  const _CompleteDialog({
    required this.previousPhase,
    required this.nextPhase,
    required this.onStart,
    required this.onLater,
  });

  @override
  State<_CompleteDialog> createState() => _CompleteDialogState();
}

class _CompleteDialogState extends State<_CompleteDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      lowerBound: 0.85,
      upperBound: 1.0,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  String get _title => widget.previousPhase == TimerPhase.work
      ? 'Session terminée ! 💪'
      : 'Pause terminée';

  String get _subtitle {
    switch (widget.nextPhase) {
      case TimerPhase.work:
        return 'Prêt à reprendre le travail ?';
      case TimerPhase.shortBreak:
        return 'Fais une petite pause bien méritée.';
      case TimerPhase.longBreak:
        return 'Tu as gagné une pause longue !';
    }
  }

  String get _btnLabel {
    switch (widget.nextPhase) {
      case TimerPhase.work:
        return 'Reprendre le travail';
      case TimerPhase.shortBreak:
        return 'Commencer la pause';
      case TimerPhase.longBreak:
        return 'Commencer la pause longue';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _C.colorFor(widget.nextPhase);
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      elevation: 0,
      backgroundColor: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _pulse,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _C.gradFor(widget.nextPhase),
                  boxShadow: [
                    BoxShadow(
                      color: color.withAlpha(102),
                      blurRadius: 20,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: Icon(
                  widget.previousPhase == TimerPhase.work
                      ? Icons.check_rounded
                      : Icons.bolt_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _C.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: _C.textSub,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: widget.onStart,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: _C.gradFor(widget.nextPhase),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: color.withAlpha(90),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      _btnLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: widget.onLater,
              child: const Text(
                'Plus tard',
                style: TextStyle(
                  color: _C.textSub,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}