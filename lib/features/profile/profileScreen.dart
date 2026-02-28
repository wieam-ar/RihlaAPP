import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rihla_app/data/servives/task_storage.dart';

// ─── Profile Storage ──────────────────────────────────────────────────────────
class ProfileStorage {
  static const _keyName = 'rihla_profile_name';
  static const _keyAvatar = 'rihla_profile_avatar'; // emoji string

  static Future<String> getName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyName) ?? 'Traveler';
  }

  static Future<void> saveName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyName, name);
  }

  static Future<String> getAvatar() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAvatar) ?? '🧑';
  }

  static Future<void> saveAvatar(String emoji) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAvatar, emoji);
  }

  static Future<void> resetAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith('rihla_tasks_'));
    for (final k in keys) {
      await prefs.remove(k);
    }
  }
}

// ─── Profile Screen ───────────────────────────────────────────────────────────
class Profilescreen extends StatefulWidget {
  const Profilescreen({super.key});

  @override
  State<Profilescreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<Profilescreen> {
  String _name = 'Traveler';
  String _avatar = '🧑';

  // Stats
  int _totalTasks = 0;
  int _totalDone = 0;
  int _streakDays = 0;
  List<_DayBar> _weekBars = [];

  bool _loading = true;

  final List<String> _avatarOptions = [
    '🧑', '👩', '🧔', '👳', '🧕', '👨‍💻', '🧑‍🎓', '👨‍⚕️',
    '🦁', '🐯', '🦊', '🐺', '🦅', '🌙', '⭐', '🌿',
  ];

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() => _loading = true);
    final name = await ProfileStorage.getName();
    final avatar = await ProfileStorage.getAvatar();
    final stats = await _computeStats();
    if (mounted) {
      setState(() {
        _name = name;
        _avatar = avatar;
        _totalTasks = stats['totalTasks']!;
        _totalDone = stats['totalDone']!;
        _streakDays = stats['streak']!;
        _weekBars = stats['weekBars'] as List<_DayBar>;
        _loading = false;
      });
    }
  }

  Future<Map<String, dynamic>> _computeStats() async {
    final prefs = await SharedPreferences.getInstance();
    final allKeys = prefs.getKeys().where((k) => k.startsWith('rihla_tasks_'));

    int totalTasks = 0, totalDone = 0;

    // Parse all keys → group by date
    final Map<String, int> donePerDate = {};
    final Map<String, int> totalPerDate = {};

    for (final key in allKeys) {
      final raw = prefs.getString(key);
      if (raw == null) continue;
      final List decoded = jsonDecode(raw);
      if (decoded.isEmpty) continue;

      // key format: rihla_tasks_{catId}_{year}_{month}_{day}
      final parts = key.split('_');
      if (parts.length < 6) continue;
      final dateStr = '${parts[parts.length - 3]}-${parts[parts.length - 2]}-${parts[parts.length - 1]}';

      totalTasks += decoded.length;
      final done = decoded.where((e) => e['isDone'] == true).length;
      totalDone += done;

      donePerDate[dateStr] = (donePerDate[dateStr] ?? 0) + done;
      totalPerDate[dateStr] = (totalPerDate[dateStr] ?? 0) + decoded.length;
    }

    // Streak: count consecutive days ending today where done > 0
    int streak = 0;
    DateTime cursor = DateTime.now();
    while (true) {
      final key = '${cursor.year}-${cursor.month}-${cursor.day}';
      final done = donePerDate[key] ?? 0;
      final total = totalPerDate[key] ?? 0;
      if (total > 0 && done > 0) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }

    // Last 7 days bars
    final List<_DayBar> weekBars = [];
    for (int i = 6; i >= 0; i--) {
      final d = DateTime.now().subtract(Duration(days: i));
      final key = '${d.year}-${d.month}-${d.day}';
      final done = donePerDate[key] ?? 0;
      final total = totalPerDate[key] ?? 0;
      weekBars.add(_DayBar(
        label: _shortDay(d.weekday),
        done: done,
        total: total,
        isToday: i == 0,
      ));
    }

    return {
      'totalTasks': totalTasks,
      'totalDone': totalDone,
      'streak': streak,
      'weekBars': weekBars,
    };
  }

  String _shortDay(int weekday) {
    const d = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
    return d[weekday - 1];
  }

  // ── Edit name ───────────────────────────────────────────────────────────────
  void _editName() {
    final ctrl = TextEditingController(text: _name);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Your name',
            style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Enter your name...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF2D6A4F), width: 2),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2D6A4F),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              final v = ctrl.text.trim();
              if (v.isNotEmpty) {
                await ProfileStorage.saveName(v);
                setState(() => _name = v);
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ── Pick avatar ─────────────────────────────────────────────────────────────
  void _pickAvatar() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Choose avatar',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A2E))),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 8,
              shrinkWrap: true,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: _avatarOptions.map((emoji) {
                final selected = emoji == _avatar;
                return GestureDetector(
                  onTap: () async {
                    await ProfileStorage.saveAvatar(emoji);
                    setState(() => _avatar = emoji);
                    if (mounted) Navigator.pop(context);
                    HapticFeedback.selectionClick();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFD4E9D7)
                          : const Color(0xFFF5F3EF),
                      borderRadius: BorderRadius.circular(12),
                      border: selected
                          ? Border.all(color: const Color(0xFF2D6A4F), width: 2)
                          : null,
                    ),
                    child: Center(
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ── Reset data ──────────────────────────────────────────────────────────────
  void _confirmReset() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Reset all data?',
            style: TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E))),
        content: const Text(
          'This will permanently delete all your tasks and progress. This cannot be undone.',
          style: TextStyle(color: Color(0xFF888888), height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              await ProfileStorage.resetAll();
              if (mounted) {
                Navigator.pop(context);
                _loadAll();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('All data reset ✓'),
                    backgroundColor: Colors.red.shade400,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                );
              }
            },
            child: const Text('Reset', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  // ── Build ───────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EF),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.only(bottom: 40),
                child: Column(
                  children: [
                    _buildTopBar(),
                    _buildStatsRow(),
                    const SizedBox(height: 16),
                    _buildWeekChart(),
                    const SizedBox(height: 16),
                    _buildSettingsSection(),
                  ],
                ),
              ),
      ),
    );
  }

  // ── Top bar with avatar + name ───────────────────────────────────────────
  Widget _buildTopBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      decoration: const BoxDecoration(
        color: Color(0xFF2D6A4F),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Column(
        children: [
          // Avatar
          GestureDetector(
            onTap: _pickAvatar,
            child: Stack(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withOpacity(0.5), width: 2.5),
                  ),
                  child: Center(
                    child: Text(_avatar, style: const TextStyle(fontSize: 44)),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.edit_rounded,
                        size: 14, color: Color(0xFF2D6A4F)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Name + edit
          GestureDetector(
            onTap: _editName,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.edit_rounded, size: 13, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rihla Member',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white.withOpacity(0.65),
            ),
          ),
        ],
      ),
    );
  }

  // ── 3 stat cards ─────────────────────────────────────────────────────────
  Widget _buildStatsRow() {
    final completionRate = _totalTasks == 0
        ? 0
        : ((_totalDone / _totalTasks) * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Row(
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
      ),
    );
  }

  // ── Weekly chart ─────────────────────────────────────────────────────────
  Widget _buildWeekChart() {
    final maxDone = _weekBars.fold<int>(
        1, (prev, b) => b.done > prev ? b.done : prev);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This week',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tasks completed per day',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFFAAAAAA),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 110,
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
                                fontWeight: FontWeight.w800,
                                color: allDone
                                    ? const Color(0xFF2D6A4F)
                                    : const Color(0xFF888888),
                              ),
                            ),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            height: 70 * frac + (bar.total == 0 ? 4 : 0),
                            decoration: BoxDecoration(
                              color: bar.total == 0
                                  ? const Color(0xFFEEEEEE)
                                  : allDone
                                      ? const Color(0xFF2D6A4F)
                                      : const Color(0xFF2D6A4F).withOpacity(0.35),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            bar.label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: bar.isToday
                                  ? FontWeight.w900
                                  : FontWeight.w600,
                              color: bar.isToday
                                  ? const Color(0xFF2D6A4F)
                                  : const Color(0xFF888888),
                            ),
                          ),
                          if (bar.isToday)
                            Container(
                              margin: const EdgeInsets.only(top: 3),
                              width: 5,
                              height: 5,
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
      ),
    );
  }

  // ── Settings section ──────────────────────────────────────────────────────
  Widget _buildSettingsSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            _SettingsTile(
              icon: Icons.person_rounded,
              iconColor: const Color(0xFF2D6A4F),
              iconBg: const Color(0xFFD4E9D7),
              title: 'Edit name',
              subtitle: _name,
              onTap: _editName,
            ),
            _divider(),
            _SettingsTile(
              icon: Icons.face_rounded,
              iconColor: const Color(0xFF1A4A7A),
              iconBg: const Color(0xFFD6E4F7),
              title: 'Change avatar',
              subtitle: 'Tap to pick a new one',
              onTap: _pickAvatar,
            ),
            _divider(),
            _SettingsTile(
              icon: Icons.delete_forever_rounded,
              iconColor: Colors.red.shade600,
              iconBg: Colors.red.shade50,
              title: 'Reset all data',
              subtitle: 'Delete all tasks & progress',
              onTap: _confirmReset,
              trailing: Icon(Icons.chevron_right_rounded,
                  color: Colors.red.shade300, size: 22),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => const Divider(height: 1, indent: 68, color: Color(0xFFF0EEEA));
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String emoji, value, label;
  final Color color, textColor;

  const _StatCard({
    required this.emoji,
    required this.value,
    required this.label,
    required this.color,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: textColor.withOpacity(0.65),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor, iconBg;
  final String title, subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _SettingsTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A2E))),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFFAAAAAA))),
                ],
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right_rounded,
                    color: Colors.grey.shade300, size: 22),
          ],
        ),
      ),
    );
  }
}

// ─── Helper model ─────────────────────────────────────────────────────────────
class _DayBar {
  final String label;
  final int done;
  final int total;
  final bool isToday;

  const _DayBar({
    required this.label,
    required this.done,
    required this.total,
    required this.isToday,
  });
}