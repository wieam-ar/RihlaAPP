import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rihla/data/models/category.dart';
import 'package:rihla/data/servives/task_storage.dart';
import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/features/todolist/daysScreen.dart';

class MonthScreen extends StatefulWidget {
  final Category category;
  const MonthScreen({super.key, required this.category});

  @override
  State<MonthScreen> createState() => _MonthScreenState();
}

class _MonthScreenState extends State<MonthScreen> {
  late int _year;
  late int _month;
  Map<int, int> _taskCounts = {};
  Map<int, int> _doneCounts = {};
  bool _loading = true;

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  final List<String> _weekDays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
     SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white, // top bar
      statusBarIconBrightness: Brightness.dark, // icons black
      
      systemNavigationBarColor: Colors.white, // bottom bar
      systemNavigationBarIconBrightness: Brightness.dark, // icons black
    ),
  );

    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final counts = await TaskStorage.taskCountForMonth(widget.category.id, _year, _month);
    final done = await TaskStorage.doneCountForMonth(widget.category.id, _year, _month);
    setState(() {
      _taskCounts = counts;
      _doneCounts = done;
      _loading = false;
    });
  }

  void _prevMonth() {
    setState(() {
      if (_month == 1) {
        _month = 12;
        _year--;
      } else {
        _month--;
      }
    });
    _loadData();
    InterstitialAdManager.instance.maybeShow();
  }

  void _nextMonth() {
    setState(() {
      if (_month == 12) {
        _month = 1;
        _year++;
      } else {
        _month++;
      }
    });
    _loadData();
    InterstitialAdManager.instance.maybeShow();
  }

  int get _daysInMonth => DateTime(_year, _month + 1, 0).day;
  int get _firstWeekday => DateTime(_year, _month, 1).weekday % 7; // 0=Sun

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EF),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, cat),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          _buildMonthNavigator(cat),
                          const SizedBox(height: 20),
                          _buildWeekDayHeaders(),
                          const SizedBox(height: 8),
                          _buildCalendarGrid(context, cat),
                          const SizedBox(height: 24),
                          _buildLegend(),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, Category cat) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: cat.cardColor,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: cat.cardColor.withOpacity(0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.arrow_back_ios_new_rounded,
                  color: cat.iconColor, size: 18),
            ),
          ),
          const SizedBox(width: 14),
          Text(cat.emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                cat.name,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: cat.iconColor,
                ),
              ),
              Text(
                cat.description,
                style: TextStyle(
                  fontSize: 11,
                  color: cat.iconColor.withOpacity(0.7),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMonthNavigator(Category cat) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        GestureDetector(
          onTap: _prevMonth,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cat.cardColor.withOpacity(0.3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.chevron_left_rounded, color: cat.iconColor, size: 24),
          ),
        ),
        Column(
          children: [
            Text(
              _months[_month - 1],
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
                letterSpacing: -0.5,
              ),
            ),
            Text(
              '$_year',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF888888),
              ),
            ),
          ],
        ),
        GestureDetector(
          onTap: _nextMonth,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: cat.cardColor.withOpacity(0.3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.chevron_right_rounded, color: cat.iconColor, size: 24),
          ),
        ),
      ],
    );
  }

  Widget _buildWeekDayHeaders() {
    return Row(
      children: _weekDays.map((d) {
        return Expanded(
          child: Center(
            child: Text(
              d,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF888888),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCalendarGrid(BuildContext context, Category cat) {
    final totalCells = _firstWeekday + _daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Column(
      children: List.generate(rows, (row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final day = cellIndex - _firstWeekday + 1;
              if (day < 1 || day > _daysInMonth) {
                return const Expanded(child: SizedBox());
              }
              return Expanded(
                child: _DayCell(
                  day: day,
                  taskCount: _taskCounts[day] ?? 0,
                  doneCount: _doneCounts[day] ?? 0,
                  category: cat,
                  isToday: day == DateTime.now().day &&
                      _month == DateTime.now().month &&
                      _year == DateTime.now().year,
                  onTap: () async {
                    InterstitialAdManager.instance.maybeShow();
                    await Navigator.push(
                      context,
                      PageRouteBuilder(
                        transitionDuration: const Duration(milliseconds: 300),
                        pageBuilder: (_, animation, __) => SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(1, 0),
                            end: Offset.zero,
                          ).animate(CurvedAnimation(
                              parent: animation, curve: Curves.easeOutCubic)),
                          child: DayScreen(
                            category: cat,
                            year: _year,
                            month: _month,
                            day: day,
                          ),
                        ),
                      ),
                    );
                    _loadData();
                  },
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _legendItem(widget.category.cardColor.withOpacity(0.5), 'Has tasks'),
        const SizedBox(width: 20),
        _legendItem(const Color(0xFF2D6A4F), 'All done ✓'),
        const SizedBox(width: 20),
        _legendItem(Colors.grey.shade200, 'Empty day'),
      ],
    );
  }

  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 14, height: 14,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF888888), fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final int taskCount;
  final int doneCount;
  final Category category;
  final bool isToday;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.taskCount,
    required this.doneCount,
    required this.category,
    required this.isToday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasTasks = taskCount > 0;
    final bool allDone = hasTasks && doneCount == taskCount;

    Color bgColor;
    Color textColor;
    if (allDone) {
      bgColor = const Color(0xFF2D6A4F);
      textColor = Colors.white;
    } else if (hasTasks) {
      bgColor = category.cardColor.withOpacity(0.55);
      textColor = category.iconColor;
    } else {
      bgColor = Colors.grey.shade200;
      textColor = const Color(0xFF555555);
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.all(3),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: isToday
              ? Border.all(color: const Color(0xFF2D6A4F), width: 2.5)
              : null,
          boxShadow: hasTasks
              ? [BoxShadow(color: bgColor.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 3))]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$day',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: textColor,
              ),
            ),
            if (hasTasks) ...[
              const SizedBox(height: 2),
              Text(
                '$doneCount/$taskCount',
                style: TextStyle(
                  fontSize: 9,
                  color: textColor.withOpacity(0.85),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}