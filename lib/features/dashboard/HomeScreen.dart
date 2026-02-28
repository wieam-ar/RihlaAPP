import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rihla_app/data/models/category.dart';
import 'package:rihla_app/data/servives/task_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  final List<Category> categories;
  const HomeScreen({super.key, required this.categories});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  Map<String, int> _doneCounts = {};
  Map<String, int> _totalCounts = {};
  Map<int, int> _monthlyDone = {};

  int _totalTasks = 0;
  int _totalDone = 0;
  int _streakDays = 0;
  List<_DayBar> _weekBars = [];

  bool _loading = true;
  String? _error;

  // UID du user connecté
  String get _uid => FirebaseAuth.instance.currentUser?.uid ?? 'guest';
  // Préfixe spécifique à ce user
  String get _userPrefix => 'rihla_tasks_${_uid}_';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAll();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadAll();
    }
  }

  Future<void> _loadAll() async {
    if (!mounted) return;
    setState(() { _loading = true; _error = null; });
    try {
      final now = DateTime.now();
      final Map<String, int> done = {};
      final Map<String, int> total = {};

      // Tâches du jour par catégorie
      for (final cat in widget.categories) {
        final tasks = await TaskStorage.loadTasks(
            cat.id, now.year, now.month, now.day);
        total[cat.id] = tasks.length;
        done[cat.id] = tasks.where((t) => t.isDone).length;
      }

      // Données mensuelles
      final Map<int, int> monthly = {};
      for (final cat in widget.categories) {
        final catDone = await TaskStorage.doneCountForMonth(
            cat.id, now.year, now.month);
        catDone.forEach((day, count) {
          monthly[day] = (monthly[day] ?? 0) + count;
        });
      }

      // Stats globales — filtrer UNIQUEMENT les clés du user connecté
      final prefs = await SharedPreferences.getInstance();
      final allKeys = prefs.getKeys()
          .where((k) => k.startsWith(_userPrefix)) // 👈 filtre par UID
          .toList();

      int globalTotal = 0, globalDone = 0;
      final Map<String, int> donePerDate = {};
      final Map<String, int> totalPerDate = {};

      for (final key in allKeys) {
        final raw = prefs.getString(key);
        if (raw == null) continue;
        final List decoded = jsonDecode(raw);
        if (decoded.isEmpty) continue;

        // Format clé: rihla_tasks_{uid}_{catId}_{year}_{month}_{day}
        final parts = key.split('_');
        if (parts.length < 7) continue;

        final dateStr =
            '${parts[parts.length - 3]}-${parts[parts.length - 2]}-${parts[parts.length - 1]}';

        globalTotal += decoded.length;
        final d = decoded.where((e) => e['isDone'] == true).length;
        globalDone += d;
        donePerDate[dateStr] = (donePerDate[dateStr] ?? 0) + d;
        totalPerDate[dateStr] =
            (totalPerDate[dateStr] ?? 0) + decoded.length;
      }

      // Streak
      int streak = 0;
      DateTime cursor = now;
      while (true) {
        final key = '${cursor.year}-${cursor.month}-${cursor.day}';
        final d = donePerDate[key] ?? 0;
        final t = totalPerDate[key] ?? 0;
        if (t > 0 && d > 0) {
          streak++;
          cursor = cursor.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }

      // Barres semaine
      final List<_DayBar> weekBars = [];
      for (int i = 6; i >= 0; i--) {
        final d = now.subtract(Duration(days: i));
        final key = '${d.year}-${d.month}-${d.day}';
        weekBars.add(_DayBar(
          label: _shortDay(d.weekday),
          done: donePerDate[key] ?? 0,
          total: totalPerDate[key] ?? 0,
          isToday: i == 0,
        ));
      }

      if (!mounted) return;
      setState(() {
        _doneCounts = done;
        _totalCounts = total;
        _monthlyDone = monthly;
        _totalTasks = globalTotal;
        _totalDone = globalDone;
        _streakDays = streak;
        _weekBars = weekBars;
        _loading = false;
      });
    } catch (e) {
      debugPrint('HomeScreen error: $e');
      if (!mounted) return;
      setState(() { _loading = false; _error = e.toString(); });
    }
  }

  String _shortDay(int weekday) {
    const d = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    return d[weekday - 1];
  }

  int get _totalDoneToday =>
      _doneCounts.values.fold(0, (a, b) => a + b);
  int get _totalTasksToday =>
      _totalCounts.values.fold(0, (a, b) => a + b);
  double get _todayProgress =>
      _totalTasksToday == 0 ? 0.0 : _totalDoneToday / _totalTasksToday;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF2D6A4F)))
            : _error != null
                ? _buildErrorState()
                : RefreshIndicator(
                    color: const Color(0xFF2D6A4F),
                    onRefresh: _loadAll,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 20),
                          _buildBannerCard(),
                          const SizedBox(height: 16),
                          _buildProgressCard(),
                          const SizedBox(height: 20),
                          _buildStatsRow(),
                          const SizedBox(height: 16),
                          _buildWeekChart(),
                          const SizedBox(height: 24),
                          _buildSectionLabel('done tasks'),
                          const SizedBox(height: 12),
                          _buildCategoryRow(),
                          const SizedBox(height: 24),
                          _buildSectionLabel('Monthly progress'),
                          const SizedBox(height: 12),
                          _buildMonthlyChart(),
                        ],
                      ),
                    ),
                  ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: const Color(0xFF2D6A4F),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
              child: Text('🌿', style: TextStyle(fontSize: 18))),
        ),
        const SizedBox(width: 10),
        const Text('Rihla',
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E))),
      ],
    );
  }

  Widget _buildBannerCard() {
    final message = _totalTasksToday == 0
        ? 'No tasks today yet. Add some!'
        : _totalDoneToday == _totalTasksToday
            ? 'All done today! Great job 🎉'
            : 'You have $_totalTasksToday tasks today. Keep going!';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF2D6A4F),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2D6A4F).withOpacity(0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Get Started',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
                const SizedBox(height: 8),
                Text(message,
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.85),
                        height: 1.4)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Text('🏆', style: TextStyle(fontSize: 52)),
        ],
      ),
    );
  }

  Widget _buildProgressCard() {
    final percent = (_todayProgress * 100).round();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFD8F3DC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$percent%',
              style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 4),
          const Text("Today's progress",
              style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF2D6A4F),
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _todayProgress,
              minHeight: 10,
              backgroundColor: Colors.white.withOpacity(0.5),
              valueColor:
                  const AlwaysStoppedAnimation<Color>(Color(0xFF2D6A4F)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    final completionRate = _totalTasks == 0
        ? 0
        : ((_totalDone / _totalTasks) * 100).round();
    return Row(
      children: [
        _StatCard(
          emoji: '🔥',
          value: '$_streakDays',
          label: 'Day streak',
          color: const Color(0xFFFFF0D6),
          textColor: const Color(0xFF7A4A00),
        ),
        const SizedBox(width: 12),
        _StatCard(
          emoji: '✅',
          value: '$_totalDone',
          label: 'Tasks done',
          color: const Color(0xFFD4E9D7),
          textColor: const Color(0xFF2D6A4F),
        ),
        const SizedBox(width: 12),
        _StatCard(
          emoji: '📊',
          value: '$completionRate%',
          label: 'Rate',
          color: const Color(0xFFD6E4F7),
          textColor: const Color(0xFF1A4A7A),
        ),
      ],
    );
  }

  Widget _buildWeekChart() {
    final maxDone = _weekBars.fold<int>(
        1, (prev, b) => b.done > prev ? b.done : prev);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('This week',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A2E))),
          const SizedBox(height: 4),
          const Text('Tasks completed per day',
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFAAAAAA))),
          const SizedBox(height: 20),
          SizedBox(
            height: 125,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _weekBars.map((bar) {
                final frac =
                    bar.total == 0 ? 0.0 : bar.done / maxDone;
                final allDone =
                    bar.total > 0 && bar.done == bar.total;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (bar.done > 0)
                          Text('${bar.done}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: allDone
                                    ? const Color(0xFF2D6A4F)
                                    : const Color(0xFF888888),
                              )),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          height: 70 * frac +
                              (bar.total == 0 ? 4 : 0),
                          decoration: BoxDecoration(
                            color: bar.total == 0
                                ? const Color(0xFFEEEEEE)
                                : allDone
                                    ? const Color(0xFF2D6A4F)
                                    : const Color(0xFF2D6A4F)
                                        .withOpacity(0.35),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(bar.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: bar.isToday
                                  ? FontWeight.w900
                                  : FontWeight.w600,
                              color: bar.isToday
                                  ? const Color(0xFF2D6A4F)
                                  : const Color(0xFF888888),
                            )),
                        if (bar.isToday)
                          Container(
                            margin: const EdgeInsets.only(top: 3),
                            width: 5, height: 5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF2D6A4F),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(text,
        style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF888888)));
  }

  Widget _buildCategoryRow() {
    if (widget.categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: widget.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final cat = widget.categories[i];
          final doneCount = _doneCounts[cat.id] ?? 0;
          return Container(
            width: 90,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 2)),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$doneCount',
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A2E))),
                const SizedBox(height: 6),
                Text(cat.name.toLowerCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF888888),
                        fontWeight: FontWeight.w600)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthlyChart() {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    if (_monthlyDone.isEmpty) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: const Center(
          child: Text('No completed tasks this month',
              style: TextStyle(color: Color(0xFF888888), fontSize: 13)),
        ),
      );
    }

    final maxVal = _monthlyDone.values
        .fold(1, (prev, e) => e > prev ? e : prev)
        .toDouble();

    return Container(
      height: 140,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(daysInMonth, (i) {
          final day = i + 1;
          final val = _monthlyDone[day] ?? 0;
          final isToday = day == now.day;
          final barHeight = val == 0 ? 4.0 : (val / maxVal) * 88;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Container(
                height: barHeight,
                decoration: BoxDecoration(
                  color: val == 0
                      ? Colors.grey.shade200
                      : isToday
                          ? const Color(0xFF1B4332)
                          : const Color(0xFF2D6A4F),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 16),
            const Text('Something went wrong',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 8),
            Text(_error ?? 'Unknown error',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF888888))),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2D6A4F),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _loadAll,
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String emoji, value, label;
  final Color color, textColor;
  const _StatCard(
      {required this.emoji,
      required this.value,
      required this.label,
      required this.color,
      required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 6),
            Text(value,
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: textColor)),
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: textColor.withOpacity(0.65)),
                textAlign: TextAlign.center),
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
  const _DayBar(
      {required this.label,
      required this.done,
      required this.total,
      required this.isToday});
}