import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rihla_app/data/models/category.dart';
import 'package:rihla_app/data/servives/task_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rihla_app/data/servives/ads_service.dart'; // ⬅️ ZID HADI (adapte l path l path dyal ads_service.dart 3andk)

// ════════════════════════════════════════════════════════════
//  TOKENS DE DESIGN — palette sobre, contrastée, sans pastel
// ════════════════════════════════════════════════════════════
abstract final class _T {
  static const paper = Color(0xFFF6F5F1); // fond général, beige très clair
  static const surface = Colors.white; // fond des cartes
  static const ink = Color(0xFF1B211D); // texte principal, presque noir chaud
  static const inkSub = Color(0xFF6C7268); // texte secondaire
  static const pine = Color(0xFF1F3B31); // vert profond, couleur de marque
  static const pineSoft = Color(0xFF4C6459); // vert atténué pour les barres
  static const gold = Color(0xFF8E6F3E); // bronze mat — accent "série"
  static const slate = Color(0xFF3E4E63); // bleu ardoise — accent "taux"
  static const line = Color(0xFFE2DFD6); // liserés / bordures fines
  static const danger = Color(0xFFA3453B);
}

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
    setState(() {
      _loading = true;
      _error = null;
    });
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
        totalPerDate[dateStr] = (totalPerDate[dateStr] ?? 0) + decoded.length;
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
      setState(() {
        _loading = false;
        _error = e.toString();
      });
    }
  }

  String _shortDay(int weekday) {
    const d = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    return d[weekday - 1];
  }

  String _monthName(int month) {
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return names[month - 1];
  }

  int get _totalDoneToday => _doneCounts.values.fold(0, (a, b) => a + b);
  int get _totalTasksToday => _totalCounts.values.fold(0, (a, b) => a + b);
  double get _todayProgress =>
      _totalTasksToday == 0 ? 0.0 : _totalDoneToday / _totalTasksToday;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _T.paper,
      body: SafeArea(
        child: _loading
            ? const Center(
          child: CircularProgressIndicator(
            color: _T.pine,
            strokeWidth: 2.5,
          ),
        )
            : _error != null
            ? _buildErrorState()
            : RefreshIndicator(
          color: _T.pine,
          onRefresh: _loadAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                _buildBannerCard(),
                const SizedBox(height: 18),
                _buildStatsRow(),
                const SizedBox(height: 14),
                _buildWeekChart(),
                const SizedBox(height: 26),
                _buildSectionLabel('Completed by category'),
                const SizedBox(height: 12),
                _buildCategoryRow(),
                const SizedBox(height: 26),
                _buildSectionLabel('Monthly progress'),
                const SizedBox(height: 12),
                _buildMonthlyChart(),
              ],
            ),
          ),
        ),
      ),
      // ⬇️ ZID HADI — banner ad, sticky f l bottom, ma katdkhlch f scroll
      bottomNavigationBar: const SafeArea(child: BannerAdWidget()),
    );
  }

  // ── bannière du jour ────────────────────────────────────────
  Widget _buildBannerCard() {
    final now = DateTime.now();
    final message = _totalTasksToday == 0
        ? 'No tasks scheduled today.'
        : _totalDoneToday == _totalTasksToday
        ? 'Everything on today\'s list is complete.'
        : '$_totalDoneToday of $_totalTasksToday tasks completed today.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 20, 22),
      decoration: BoxDecoration(
        color: _T.pine,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_shortDay(now.weekday) == 'Su' ? 'Sunday' : _fullWeekday(now.weekday)}, ${_monthName(now.month)} ${now.day}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xB3FFFFFF),
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Today\'s overview',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xCCFFFFFF),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 58,
                  height: 58,
                  child: CircularProgressIndicator(
                    value: _todayProgress.clamp(0.0, 1.0),
                    strokeWidth: 4,
                    strokeCap: StrokeCap.round,
                    backgroundColor: Colors.white.withOpacity(0.18),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFFD8C89B),
                    ),
                  ),
                ),
                Text(
                  '${(_todayProgress * 100).round()}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fullWeekday(int weekday) {
    const names = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday',
    ];
    return names[weekday - 1];
  }

  // ── rangée de statistiques ─────────────────────────────────
  Widget _buildStatsRow() {
    final completionRate =
    _totalTasks == 0 ? 0 : ((_totalDone / _totalTasks) * 100).round();
    return Row(
      children: [
        _StatCard(
          icon: Icons.local_fire_department_outlined,
          value: '$_streakDays',
          label: 'Day streak',
          accent: _T.gold,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.check_circle_outline,
          value: '$_totalDone',
          label: 'Tasks done',
          accent: _T.pine,
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.insights_outlined,
          value: '$completionRate%',
          label: 'Completion',
          accent: _T.slate,
        ),
      ],
    );
  }

  // ── graphique hebdomadaire ──────────────────────────────────
  Widget _buildWeekChart() {
    final maxDone =
    _weekBars.fold<int>(1, (prev, b) => b.done > prev ? b.done : prev);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _T.line, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'This week',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _T.ink,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Tasks completed per day',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _T.inkSub,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 118,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _weekBars.map((bar) {
                final frac = bar.total == 0 ? 0.0 : bar.done / maxDone;
                final allDone = bar.total > 0 && bar.done == bar.total;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (bar.done > 0)
                          Text(
                            '${bar.done}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: allDone ? _T.pine : _T.inkSub,
                            ),
                          ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          height: 66 * frac + (bar.total == 0 ? 3 : 0),
                          decoration: BoxDecoration(
                            color: bar.total == 0
                                ? _T.line
                                : allDone
                                ? _T.pine
                                : _T.pineSoft.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.only(top: 8),
                          decoration: bar.isToday
                              ? const Border(
                            top: BorderSide(color: _T.pine, width: 1.5),
                          ).toBoxDecoration()
                              : const BoxDecoration(),
                          child: Text(
                            bar.label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight:
                              bar.isToday ? FontWeight.w800 : FontWeight.w500,
                              color: bar.isToday ? _T.pine : _T.inkSub,
                            ),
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
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        color: _T.inkSub,
        letterSpacing: 0.4,
      ),
    );
  }

  // ── rangée de catégories ────────────────────────────────────
  Widget _buildCategoryRow() {
    if (widget.categories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: widget.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final cat = widget.categories[i];
          final doneCount = _doneCounts[cat.id] ?? 0;
          return Container(
            width: 96,
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(
              color: _T.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _T.line, width: 1),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$doneCount',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _T.ink,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  cat.name.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    color: _T.inkSub,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── graphique mensuel ───────────────────────────────────────
  Widget _buildMonthlyChart() {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    if (_monthlyDone.isEmpty) {
      return Container(
        height: 110,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _T.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _T.line, width: 1),
        ),
        child: const Text(
          'No completed tasks this month',
          style: TextStyle(color: _T.inkSub, fontSize: 13),
        ),
      );
    }

    final maxVal =
    _monthlyDone.values.fold(1, (prev, e) => e > prev ? e : prev).toDouble();

    return Container(
      height: 132,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: _T.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _T.line, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(daysInMonth, (i) {
          final day = i + 1;
          final val = _monthlyDone[day] ?? 0;
          final isToday = day == now.day;
          final barHeight = val == 0 ? 3.0 : (val / maxVal) * 84;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Container(
                height: barHeight,
                decoration: BoxDecoration(
                  color: val == 0
                      ? _T.line
                      : isToday
                      ? _T.pine
                      : _T.pineSoft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ── état d'erreur ───────────────────────────────────────────
  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: _T.danger.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: _T.danger,
                size: 28,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Something went wrong',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: _T.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: _T.inkSub),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _T.pine,
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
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

// ════════════════════════════════════════════════════════════
//  CARTE STATISTIQUE — icône ligne + accent, sans fond pastel
// ════════════════════════════════════════════════════════════
class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color accent;
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: _T.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _T.line, width: 1),
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: accent),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: _T.ink,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: _T.inkSub,
              ),
              textAlign: TextAlign.center,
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

// petit utilitaire pour transformer une Border en BoxDecoration inline
extension on Border {
  BoxDecoration toBoxDecoration() => BoxDecoration(border: this);
}