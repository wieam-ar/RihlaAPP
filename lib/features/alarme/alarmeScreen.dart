import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla/data/servives/ads_service.dart';

abstract final class _C {
  static const bg = Color(0xFFF8F6F0);
  static const primary = Color(0xFF1C5340);
  static const primaryDeep = Color(0xFF163A2D);
  static const accent = Color(0xFFC8974A);
  static const longBreak = Color(0xFF2A9D72);
  static const cardBg = Colors.white;
  static const textDark = Color(0xFF1A1A1A);
  static const textSub = Color(0xFF7A9E92);
  static const disabled = Color(0xFFBFCECB);
  static const danger = Color(0xFFC4705F);

  static LinearGradient gradFor(TimerPhase p) {
    switch (p) {
      case TimerPhase.work:
        return const LinearGradient(
          colors: [Color(0xFF1C5340), Color(0xFF2A9D72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case TimerPhase.shortBreak:
        return const LinearGradient(
          colors: [Color(0xFFC8974A), Color(0xFFE8B96A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case TimerPhase.longBreak:
        return const LinearGradient(
          colors: [Color(0xFF2A9D72), Color(0xFF2D6A4F)],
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
      '$workMinutes دقيقة عمل · استراحة $shortBreakMinutes دقائق';

  PomodoroModel copyWith({
    String? label,
    int? workMinutes,
    int? shortBreakMinutes,
    int? longBreakMinutes,
    int? sessionsBeforeLongBreak,
    int? completedSessions,
  }) =>
      PomodoroModel(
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

class PomodoroApp extends StatelessWidget {
  const PomodoroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const PomodoroScreen();
  }
}

class PomodoroScreen extends StatefulWidget {
  const PomodoroScreen({super.key});

  @override
  State<PomodoroScreen> createState() => _PomodoroScreenState();
}

class _PomodoroScreenState extends State<PomodoroScreen> {
  final List<PomodoroModel> _tasks = [
    PomodoroModel(
      id: '1',
      label: 'تلاوة وحفظ القرآن',
      workMinutes: 25,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
    ),
    PomodoroModel(
      id: '2',
      label: 'العمل والتركيز العميق',
      workMinutes: 50,
      shortBreakMinutes: 10,
      longBreakMinutes: 20,
    ),
    PomodoroModel(
      id: '3',
      label: 'القراءة والطلب العلمي',
      workMinutes: 30,
      shortBreakMinutes: 5,
      longBreakMinutes: 15,
    ),
  ];

  late String _selectedId = _tasks.first.id;
  Timer? _ticker;
  TimerPhase _phase = TimerPhase.work;
  late int _totalSeconds = _tasks.first.workMinutes * 60;
  late int _secondsLeft = _totalSeconds;
  bool _isRunning = false;
  int _cycleCount = 0;

  PomodoroModel get _selectedTask =>
      _tasks.firstWhere((t) => t.id == _selectedId, orElse: () => _tasks.first);

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _selectTask(PomodoroModel t) {
    if (_isRunning) return;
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
      InterstitialAdManager.instance.maybeShow();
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
    InterstitialAdManager.instance.maybeShow();
    _completePhase(skipped: true);
  }

  void _completePhase({bool skipped = false}) {
    InterstitialAdManager.instance.maybeShow();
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

    final int nextMinutes = next == TimerPhase.work
        ? task.workMinutes
        : (next == TimerPhase.shortBreak
            ? task.shortBreakMinutes
            : task.longBreakMinutes);

    setState(() {
      _phase = next;
      _totalSeconds = nextMinutes * 60;
      _secondsLeft = _totalSeconds;
    });
  }

  String _phaseLabel(TimerPhase p) {
    switch (p) {
      case TimerPhase.work:
        return 'جلسة تركيز ورقي';
      case TimerPhase.shortBreak:
        return 'استراحة قصيرة';
      case TimerPhase.longBreak:
        return 'استراحة طويلة';
    }
  }

  String _fmt(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final task = _selectedTask;
    final themeColor = _C.colorFor(_phase);
    final progress = _totalSeconds == 0 ? 0.0 : 1 - (_secondsLeft / _totalSeconds);

    return Scaffold(
      backgroundColor: _C.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'مؤقت التركيز والإنجاز',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: _C.primary,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              const SizedBox(height: 10),

              // Mode Banner Badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: themeColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: themeColor.withOpacity(0.3)),
                ),
                child: Text(
                  _phaseLabel(_phase),
                  style: GoogleFonts.amiri(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: themeColor,
                  ),
                ),
              ),

              const Spacer(),

              // Circular Countdown Timer Display
              SizedBox(
                width: 240,
                height: 240,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 240,
                      height: 240,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 10,
                        backgroundColor: themeColor.withOpacity(0.12),
                        valueColor: AlwaysStoppedAnimation<Color>(themeColor),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _fmt(_secondsLeft),
                          style: GoogleFonts.lato(
                            fontSize: 52,
                            fontWeight: FontWeight.w900,
                            color: _C.textDark,
                          ),
                        ),
                        Text(
                          task.label,
                          style: GoogleFonts.amiri(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _C.textSub,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Control Actions (Play, Reset, Skip)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded, size: 28),
                    color: _C.textSub,
                    onPressed: _reset,
                  ),
                  const SizedBox(width: 20),
                  GestureDetector(
                    onTap: _toggleRun,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        gradient: _C.gradFor(_phase),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: themeColor.withOpacity(0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  IconButton(
                    icon: const Icon(Icons.skip_next_rounded, size: 28),
                    color: _C.textSub,
                    onPressed: _skip,
                  ),
                ],
              ),

              const SizedBox(height: 30),

              // Task Preset Selector
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'جلسات التركيز المتاحة:',
                  style: GoogleFonts.amiri(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _C.primary,
                  ),
                ),
              ),
              const SizedBox(height: 10),

              SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _tasks.length,
                  itemBuilder: (context, index) {
                    final t = _tasks[index];
                    final isSel = t.id == _selectedId;
                    return GestureDetector(
                      onTap: () => _selectTask(t),
                      child: Container(
                        margin: const EdgeInsets.only(left: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSel ? _C.primary : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSel ? _C.primary : const Color(0xFFE8E2D9),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.label,
                              style: GoogleFonts.amiri(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isSel ? Colors.white : _C.textDark,
                              ),
                            ),
                            Text(
                              t.durationLabel,
                              style: GoogleFonts.lato(
                                fontSize: 10,
                                color: isSel
                                    ? Colors.white.withOpacity(0.8)
                                    : _C.textSub,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }
}
