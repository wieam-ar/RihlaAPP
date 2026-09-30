import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rihla/data/models/category.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rihla/data/servives/ads_service.dart';

// ════════════════════════════════════════════════════════════
//  DESIGN TOKENS — glass dashboard, same language as onboarding
// ════════════════════════════════════════════════════════════
abstract final class _T {
  static const bg = Colors.white;
  static const ink = Color(0xFF1B211D);
  static const line = Color(0xFFE7E4DC);
  static const slate = Color(0xFF3E4E63);
  static const emerald = Color(0xFF2E6F57);
  static const emeraldDeep = Color(0xFF163A2D);
  static const emeraldGlow = Color(0xFF6FA98D);
  static const gold = Color(0xFFD8C89B);
  static const goldDeep = Color(0xFFC9A961);
  static const sky = Color(0xFF8FB4D9);
  static const rose = Color(0xFFC4705F);

  static const textHi = Color(0xFF1B211D);
  static const textMid = Color(0xFF6C7268);
  static const textLow = Color(0xFF9CA097);

  static const curve = Curves.easeOutCubic;
}

abstract final class _S {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 16.0;
  static const lg = 24.0;
  static const xl = 32.0;
}

class HomeScreen extends StatefulWidget {
  final List<Category> categories;
  const HomeScreen({super.key, required this.categories});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  Map<String, int> _doneCounts = {};
  Map<String, int> _totalCounts = {};
  Map<int, int> _monthlyDone = {};

  int _totalTasks = 0;
  int _totalDone = 0;
  int _streakDays = 0;
  List<_DayBar> _weekBars = [];

  bool _loading = true; // only true for the very first load
  bool _hasLoadedOnce = false;
  String? _error;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  String get _userPrefix => 'rihla_tasks_${_uid}_';

  String? get _firstName {
    final n = FirebaseAuth.instance.currentUser?.displayName?.trim();
    if (n == null || n.isEmpty) return null;
    return n.split(' ').first;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _entrance.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadAll();
  }

  static int _dateKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  Future<void> _loadAll() async {
    if (!mounted) return;
    // Spinner only on the first load — refreshes update silently so
    // pull-to-refresh keeps working and nothing flashes.
    if (!_hasLoadedOnce) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final now = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      final knownIds = widget.categories.map((c) => c.id).toSet();

      final Map<String, int> doneToday = {};
      final Map<String, int> totalToday = {};
      final Map<int, int> monthly = {};
      final Map<int, int> donePerDate = {};
      final Map<int, int> totalPerDate = {};
      int globalTotal = 0, globalDone = 0;

      final prefix = _userPrefix;
      for (final key in prefs.getKeys()) {
        if (!key.startsWith(prefix)) continue;

        // key = prefix + categoryId + _year_month_day
        final parts = key.substring(prefix.length).split('_');
        if (parts.length < 4) continue;
        final day = int.tryParse(parts[parts.length - 1]);
        final month = int.tryParse(parts[parts.length - 2]);
        final year = int.tryParse(parts[parts.length - 3]);
        if (day == null || month == null || year == null) continue;
        final catId = parts.sublist(0, parts.length - 3).join('_');
        if (!knownIds.contains(catId)) continue;

        final raw = prefs.getString(key);
        if (raw == null) continue;

        List decoded;
        try {
          decoded = jsonDecode(raw) as List;
        } catch (_) {
          continue; // skip corrupt entry instead of crashing the screen
        }
        if (decoded.isEmpty) continue;

        final total = decoded.length;
        final done =
            decoded.where((e) => e is Map && e['isDone'] == true).length;

        globalTotal += total;
        globalDone += done;

        final dk = year * 10000 + month * 100 + day;
        donePerDate[dk] = (donePerDate[dk] ?? 0) + done;
        totalPerDate[dk] = (totalPerDate[dk] ?? 0) + total;

        if (year == now.year && month == now.month) {
          if (done > 0) monthly[day] = (monthly[day] ?? 0) + done;
          if (day == now.day) {
            doneToday[catId] = (doneToday[catId] ?? 0) + done;
            totalToday[catId] = (totalToday[catId] ?? 0) + total;
          }
        }
      }

      // Streak: if nothing is done yet today, the streak is still alive
      // from yesterday — don't reset it to 0 in the morning.
      int streak = 0;
      DateTime cursor = DateTime(now.year, now.month, now.day);
      if ((donePerDate[_dateKey(cursor)] ?? 0) == 0) {
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }
      while ((donePerDate[_dateKey(cursor)] ?? 0) > 0) {
        streak++;
        cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
      }

      final List<_DayBar> weekBars = [];
      for (int i = 6; i >= 0; i--) {
        final d = DateTime(now.year, now.month, now.day - i);
        final k = _dateKey(d);
        weekBars.add(_DayBar(
          label: _shortDay(d.weekday),
          done: donePerDate[k] ?? 0,
          total: totalPerDate[k] ?? 0,
          isToday: i == 0,
        ));
      }

      if (!mounted) return;
      setState(() {
        _doneCounts = doneToday;
        _totalCounts = totalToday;
        _monthlyDone = monthly;
        _totalTasks = globalTotal;
        _totalDone = globalDone;
        _streakDays = streak;
        _weekBars = weekBars;
        _loading = false;
        _error = null;
      });
      if (!_hasLoadedOnce) {
        _hasLoadedOnce = true;
        _entrance.forward(from: 0);
      }
    } catch (e) {
      debugPrint('HomeScreen error: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  String _shortDay(int weekday) =>
      const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'][weekday - 1];

  String _monthName(int month) => const [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ][month - 1];

  String _fullWeekday(int weekday) => const [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday',
    'Friday', 'Saturday', 'Sunday',
  ][weekday - 1];

  String _greeting(int hour) {
    if (hour < 5) return 'Good night';
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  int get _totalDoneToday => _doneCounts.values.fold(0, (a, b) => a + b);
  int get _totalTasksToday => _totalCounts.values.fold(0, (a, b) => a + b);
  double get _todayProgress =>
      _totalTasksToday == 0 ? 0.0 : _totalDoneToday / _totalTasksToday;

  // ───────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: _T.bg,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: _T.bg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const _GlassBackdrop(),
            SafeArea(
              bottom: false,
              child: _loading
                  ? const _LoadingState()
                  : _error != null
                  ? _buildErrorState()
                  : RefreshIndicator(
                color: _T.emerald,
                backgroundColor: Colors.white,
                onRefresh: _loadAll,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                      _S.lg, _S.sm, _S.lg, _S.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Reveal(
                          controller: _entrance,
                          order: 0,
                          of: 6,
                          child: _buildHeader()),
                      const SizedBox(height: _S.lg),
                      _Reveal(
                          controller: _entrance,
                          order: 1,
                          of: 6,
                          child: _buildBannerCard()),
                      const SizedBox(height: _S.md),
                      _Reveal(
                          controller: _entrance,
                          order: 2,
                          of: 6,
                          child: _buildStatsRow()),
                      const SizedBox(height: _S.md),
                      _Reveal(
                          controller: _entrance,
                          order: 3,
                          of: 6,
                          child: _buildWeekChart()),
                      const SizedBox(height: _S.lg),
                      _Reveal(
                        controller: _entrance,
                        order: 4,
                        of: 6,
                        child: _buildSectionLabel('Categories',
                            trailing: '${widget.categories.length}'),
                      ),
                      const SizedBox(height: _S.sm + 4),
                      _Reveal(
                          controller: _entrance,
                          order: 4,
                          of: 6,
                          child: _buildCategoryRow()),
                      const SizedBox(height: _S.lg),
                      _Reveal(
                        controller: _entrance,
                        order: 5,
                        of: 6,
                        child: _buildSectionLabel('Monthly progress',
                            trailing:
                            _monthName(DateTime.now().month)),
                      ),
                      const SizedBox(height: _S.sm + 4),
                      _Reveal(
                          controller: _entrance,
                          order: 5,
                          of: 6,
                          child: _buildMonthlyHeatmap()),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: const ColoredBox(
          color: _T.bg,
          child: SafeArea(top: false, child: BannerAdWidget()),
        ),
      ),
    );
  }

  // ── Header
  Widget _buildHeader() {
    final now = DateTime.now();
    final name = _firstName;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name == null
                    ? _greeting(now.hour)
                    : '${_greeting(now.hour)}, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _T.textHi,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${_fullWeekday(now.weekday)}, ${_monthName(now.month)} ${now.day}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _T.textMid,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: _S.md),
        _Glass(
          radius: 22,
          padding: EdgeInsets.zero,
          child: const SizedBox(
            width: 44,
            height: 44,
            child: Icon(Icons.person_outline_rounded,
                color: _T.emerald, size: 22),
          ),
        ),
      ],
    );
  }

  // ── Hero
  Widget _buildBannerCard() {
    final message = _totalTasksToday == 0
        ? 'No tasks scheduled today.'
        : _totalDoneToday == _totalTasksToday
        ? 'Everything on today\'s list is complete.'
        : '$_totalDoneToday of $_totalTasksToday tasks completed today.';

    return _Glass(
      radius: 28,
      tint: _T.emerald,
      topOpacity: 0.96,
      bottomOpacity: 0.84,
      borderColor: Colors.white.withOpacity(0.28),
      padding: const EdgeInsets.all(_S.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'TODAY',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xB3FFFFFF),
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: _S.sm),
                const Text(
                  'Today\'s overview',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.4,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: _S.sm),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: Color(0xCCFFFFFF),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: _S.md),
          _ProgressRing(target: _todayProgress),
        ],
      ),
    );
  }

  // ── KPI row
  Widget _buildStatsRow() {
    final completionRate =
    _totalTasks == 0 ? 0 : ((_totalDone / _totalTasks) * 100).round();
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.local_fire_department_rounded,
            value: _streakDays,
            label: 'Day streak',
            accent: _T.goldDeep,
          ),
        ),
        const SizedBox(width: _S.sm + 2),
        Expanded(
          child: _StatCard(
            icon: Icons.check_circle_rounded,
            value: _totalDone,
            label: 'Tasks done',
            accent: _T.emerald,
          ),
        ),
        const SizedBox(width: _S.sm + 2),
        Expanded(
          child: _StatCard(
            icon: Icons.insights_rounded,
            value: completionRate,
            suffix: '%',
            label: 'Completion',
            accent: _T.slate,
          ),
        ),
      ],
    );
  }

  // ── Weekly chart
  Widget _buildWeekChart() {
    final maxDone =
    _weekBars.fold<int>(1, (prev, b) => b.done > prev ? b.done : prev);
    return _Glass(
      radius: 26,
      padding: const EdgeInsets.all(_S.md + 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'This week',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _T.ink,
                        letterSpacing: -0.2,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tasks completed per day',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _T.textMid,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.bar_chart_rounded, size: 20, color: _T.textLow),
            ],
          ),
          const SizedBox(height: _S.lg),
          SizedBox(
            height: 150,
            child: AnimatedBuilder(
              animation: _entrance,
              builder: (context, _) {
                final grow = _T.curve.transform(_entrance.value);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: List.generate(_weekBars.length, (i) {
                    final bar = _weekBars[i];
                    final frac = bar.done / maxDone;
                    final allDone = bar.total > 0 && bar.done == bar.total;
                    return Expanded(
                      child: Padding(
                        padding:
                        const EdgeInsets.symmetric(horizontal: _S.xs),
                        child: Column(
                          children: [
                            SizedBox(
                              height: 14,
                              child: Text(
                                bar.done > 0 ? '${bar.done}' : '',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: allDone ? _T.goldDeep : _T.textMid,
                                ),
                              ),
                            ),
                            const SizedBox(height: _S.xs),
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: _T.emerald
                                      .withOpacity(bar.isToday ? 0.10 : 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: bar.isToday
                                      ? Border.all(
                                      color: _T.emerald.withOpacity(0.25))
                                      : null,
                                ),
                                padding: const EdgeInsets.all(3),
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  heightFactor:
                                  (bar.done == 0 ? 0.04 : frac.clamp(0.08, 1.0)) *
                                      grow,
                                  widthFactor: 1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(9),
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: bar.done == 0
                                            ? [
                                          const Color(0xFFE2E0D8),
                                          const Color(0xFFECEAE3),
                                        ]
                                            : allDone
                                            ? [_T.gold, _T.goldDeep]
                                            : [
                                          _T.emeraldGlow,
                                          _T.emerald,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: _S.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: bar.isToday
                                  ? BoxDecoration(
                                color: _T.emerald,
                                borderRadius: BorderRadius.circular(20),
                              )
                                  : null,
                              child: Text(
                                bar.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: bar.isToday
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color:
                                  bar.isToday ? Colors.white : _T.textMid,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text, {String? trailing}) {
    return Row(
      children: [
        Text(
          text.toUpperCase(),
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: _T.textMid,
            letterSpacing: 1.0,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: _S.sm + 2),
          Expanded(
            child: Container(height: 1, color: _T.line),
          ),
          const SizedBox(width: _S.sm + 2),
          Text(
            trailing,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _T.textLow,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ],
    );
  }

  // ── Categories
  Widget _buildCategoryRow() {
    if (widget.categories.isEmpty) {
      return const _Glass(
        radius: 22,
        child: SizedBox(
          height: 56,
          child: Center(
            child: Text(
              'No categories yet',
              style: TextStyle(color: _T.textMid, fontSize: 13),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      height: 124,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: widget.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: _S.sm + 2),
        itemBuilder: (context, i) {
          final cat = widget.categories[i];
          return _CategoryTile(
            name: cat.name,
            doneCount: _doneCounts[cat.id] ?? 0,
            totalCount: _totalCounts[cat.id] ?? 0,
          );
        },
      ),
    );
  }

  // ── Monthly heatmap
  Widget _buildMonthlyHeatmap() {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    if (_monthlyDone.isEmpty) {
      return const _Glass(
        radius: 24,
        child: SizedBox(
          height: 72,
          child: Center(
            child: Text(
              'No completed tasks this month',
              style: TextStyle(color: _T.textMid, fontSize: 13),
            ),
          ),
        ),
      );
    }

    final maxVal =
    _monthlyDone.values.fold(1, (p, e) => e > p ? e : p).toDouble();
    final leadingEmpty = DateTime(now.year, now.month, 1).weekday - 1;
    final rows = ((leadingEmpty + daysInMonth) / 7).ceil();
    const weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return _Glass(
      radius: 26,
      padding: const EdgeInsets.all(_S.md + 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: weekdayLabels
                .map((l) => Expanded(
              child: Center(
                child: Text(
                  l,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _T.textLow,
                  ),
                ),
              ),
            ))
                .toList(),
          ),
          const SizedBox(height: _S.sm),
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rows * 7,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (context, index) {
              if (index < leadingEmpty || index >= leadingEmpty + daysInMonth) {
                return const SizedBox.shrink();
              }
              final day = index - leadingEmpty + 1;
              final val = _monthlyDone[day] ?? 0;
              final isToday = day == now.day;
              final ratio = (val / maxVal).clamp(0.0, 1.0);
              final color = val == 0
                  ? _T.emerald.withOpacity(0.06)
                  : Color.lerp(_T.emerald, _T.gold, ratio * ratio)!
                  .withOpacity(0.55 + ratio * 0.45);

              return Tooltip(
                message: val == 0
                    ? 'Day $day · no tasks completed'
                    : 'Day $day · $val completed',
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isToday
                          ? _T.emerald
                          : _T.emerald.withOpacity(0.06),
                      width: isToday ? 1.6 : 1,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: _S.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              const Text('Less',
                  style: TextStyle(fontSize: 10.5, color: _T.textLow)),
              const SizedBox(width: _S.xs + 2),
              ...List.generate(4, (i) {
                final r = i / 3;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: Color.lerp(_T.emerald, _T.gold, r * r)!
                          .withOpacity(0.55 + r * 0.45),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                );
              }),
              const SizedBox(width: _S.xs + 2),
              const Text('More',
                  style: TextStyle(fontSize: 10.5, color: _T.textLow)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(_S.lg),
        child: _Glass(
          radius: 28,
          padding: const EdgeInsets.all(_S.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _T.rose.withOpacity(0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.error_outline_rounded,
                    color: _T.rose, size: 28),
              ),
              const SizedBox(height: _S.md),
              const Text(
                'Something went wrong',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: _T.ink,
                ),
              ),
              const SizedBox(height: _S.sm),
              Text(
                _error ?? 'Unknown error',
                textAlign: TextAlign.center,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: _T.textMid),
              ),
              const SizedBox(height: _S.lg),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _T.emerald,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () {
                    _hasLoadedOnce = false;
                    _loadAll();
                  },
                  child: const Text('Retry',
                      style: TextStyle(fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Backdrop — onboarding photo + dark gradient + soft glows.
//  Falls back to the plain gradient if the asset is missing.
// ════════════════════════════════════════════════════════════
class _GlassBackdrop extends StatelessWidget {
  const _GlassBackdrop();

  @override
  Widget build(BuildContext context) {
    // Plain white, with a few soft colour glows so the frosted cards
    // have something to blur (that's what makes them look "glassy").
    return const IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: _T.bg),
          Positioned(
            top: -100,
            right: -80,
            child: _Orb(size: 320, color: _T.emeraldGlow, opacity: 0.35),
          ),
          Positioned(
            top: 330,
            left: -140,
            child: _Orb(size: 320, color: _T.gold, opacity: 0.35),
          ),
          Positioned(
            bottom: -60,
            right: -100,
            child: _Orb(size: 320, color: _T.sky, opacity: 0.30),
          ),
        ],
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;
  const _Orb({required this.size, required this.color, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(opacity), color.withOpacity(0)],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Glass surface — blur + white gradient tint + hairline border
//  (same recipe as the onboarding card)
// ════════════════════════════════════════════════════════════
class _Glass extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double blur;
  final Color tint;
  final double topOpacity;
  final double bottomOpacity;
  final Color? borderColor;

  const _Glass({
    required this.child,
    this.padding = const EdgeInsets.all(_S.md),
    this.radius = 22,
    this.blur = 18,
    this.tint = Colors.white,
    this.topOpacity = 0.78,
    this.bottomOpacity = 0.42,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: _T.emerald.withOpacity(0.12),
            blurRadius: 26,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tint.withOpacity(topOpacity),
                  tint.withOpacity(bottomOpacity),
                ],
              ),
              border: Border.all(
                color: borderColor ?? Colors.white.withOpacity(0.9),
                width: 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Reveal — fade + small lift, staggered, one shared timeline
// ════════════════════════════════════════════════════════════
class _Reveal extends StatelessWidget {
  final AnimationController controller;
  final int order;
  final int of;
  final Widget child;
  const _Reveal({
    required this.controller,
    required this.order,
    required this.of,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final start = (order / of) * 0.55;
    final end = (start + 0.45).clamp(0.0, 1.0);
    final interval = Interval(start, end, curve: _T.curve);
    return AnimatedBuilder(
      animation: controller,
      child: child,
      builder: (context, child) {
        final t = interval.transform(controller.value).clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * 14),
            child: child,
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Progress ring
// ════════════════════════════════════════════════════════════
class _ProgressRing extends StatelessWidget {
  final double target;
  const _ProgressRing({required this.target});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 900),
      curve: _T.curve,
      builder: (context, value, _) {
        return SizedBox(
          width: 72,
          height: 72,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 6,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white.withOpacity(0.18),
                  valueColor: const AlwaysStoppedAnimation<Color>(_T.gold),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${(value * 100).round()}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Text(
                      '%',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Color(0xB3FFFFFF),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ════════════════════════════════════════════════════════════
//  KPI card
// ════════════════════════════════════════════════════════════
class _StatCard extends StatefulWidget {
  final IconData icon;
  final int value;
  final String suffix;
  final String label;
  final Color accent;
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
    this.suffix = '',
  });

  @override
  State<_StatCard> createState() => _StatCardState();
}

class _StatCardState extends State<_StatCard> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.97),
      onTapUp: (_) => setState(() => _scale = 1),
      onTapCancel: () => setState(() => _scale = 1),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: _Glass(
          radius: 22,
          padding:
          const EdgeInsets.symmetric(vertical: _S.md, horizontal: _S.sm),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.accent.withOpacity(0.22),
                    shape: BoxShape.circle,
                    border:
                    Border.all(color: widget.accent.withOpacity(0.35)),
                  ),
                  child: Icon(widget.icon, size: 18, color: widget.accent),
                ),
                const SizedBox(height: _S.sm + 2),
                Text(
                  '${widget.value}${widget.suffix}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _T.ink,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: _T.textMid,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Category tile
// ════════════════════════════════════════════════════════════
class _CategoryTile extends StatefulWidget {
  final String name;
  final int doneCount;
  final int totalCount;
  const _CategoryTile({
    required this.name,
    required this.doneCount,
    required this.totalCount,
  });

  @override
  State<_CategoryTile> createState() => _CategoryTileState();
}

class _CategoryTileState extends State<_CategoryTile> {
  double _scale = 1;

  static const _palette = [
    _T.emerald,
    _T.goldDeep,
    _T.slate,
    _T.rose,
  ];
  static const _icons = [
    Icons.checklist_rounded,
    Icons.star_rounded,
    Icons.bolt_rounded,
    Icons.flag_rounded,
    Icons.favorite_rounded,
    Icons.work_rounded,
  ];

  // Stable across app runs (String.hashCode is not guaranteed to be).
  int get _hash =>
      widget.name.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x7fffffff);

  Color get _color => _palette[_hash % _palette.length];
  IconData get _icon => _icons[_hash % _icons.length];

  @override
  Widget build(BuildContext context) {
    final fraction = widget.totalCount == 0
        ? 0.0
        : (widget.doneCount / widget.totalCount).clamp(0.0, 1.0);

    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.97),
      onTapUp: (_) => setState(() => _scale = 1),
      onTapCancel: () => setState(() => _scale = 1),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: SizedBox(
          width: 124,
          child: _Glass(
            radius: 22,
            padding: const EdgeInsets.all(_S.md - 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _color.withOpacity(0.22),
                    shape: BoxShape.circle,
                    border: Border.all(color: _color.withOpacity(0.35)),
                  ),
                  child: Icon(_icon, size: 16, color: _color),
                ),
                const Spacer(),
                Text(
                  '${widget.doneCount}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _T.ink,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  widget.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _T.textMid,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: _S.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 4,
                    backgroundColor: _color.withOpacity(0.14),
                    valueColor: AlwaysStoppedAnimation<Color>(_color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Loading state
// ════════════════════════════════════════════════════════════
class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: _Glass(
        radius: 24,
        padding: EdgeInsets.symmetric(horizontal: _S.lg, vertical: _S.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(_T.emerald),
              ),
            ),
            SizedBox(height: _S.md),
            Text(
              'Loading your progress…',
              style: TextStyle(fontSize: 12.5, color: _T.textMid),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayBar {
  final String label;
  final int done, total;
  final bool isToday;
  const _DayBar({
    required this.label,
    required this.done,
    required this.total,
    required this.isToday,
  });
}