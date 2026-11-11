import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rihla/data/models/category.dart';
import 'package:rihla/data/models/task.dart';
import 'package:rihla/data/servives/task_storage.dart';
import 'package:rihla/data/servives/ads_service.dart';


class DayScreen extends StatefulWidget {
  final Category category;
  final int year;
  final int month;
  final int day;

  const DayScreen({
    super.key,
    required this.category,
    required this.year,
    required this.month,
    required this.day,
  });

  @override
  State<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends State<DayScreen> {
  List<Task> _tasks = [];
  bool _loading = true;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  final List<String> _weekDays = [
    'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
  ];

  @override
  void initState() {
    super.initState();
    _loadTasks();
     SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white, // top bar
      statusBarIconBrightness: Brightness.dark, // icons black
      
      systemNavigationBarColor: Colors.white, // bottom bar
      systemNavigationBarIconBrightness: Brightness.dark, // icons black
    ),
  );

  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadTasks() async {
    final tasks = await TaskStorage.loadTasks(
      widget.category.id, widget.year, widget.month, widget.day,
    );
    setState(() {
      _tasks = tasks;
      _loading = false;
    });
  }

  Future<void> _saveTasks() async {
    await TaskStorage.saveTasks(
      widget.category.id, widget.year, widget.month, widget.day, _tasks,
    );
  }

  void _addTask() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    final task = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: text,
      createdAt: DateTime.now(),
    );
    setState(() => _tasks.add(task));
    _controller.clear();
    _saveTasks();
    HapticFeedback.lightImpact();
    InterstitialAdManager.instance.maybeShow();
  }

  void _toggleTask(int index) {
    setState(() {
      _tasks[index] = _tasks[index].copyWith(isDone: !_tasks[index].isDone);
    });
    _saveTasks();
    HapticFeedback.selectionClick();
    InterstitialAdManager.instance.maybeShow();
  }

  void _deleteTask(int index) {
    setState(() => _tasks.removeAt(index));
    _saveTasks();
    HapticFeedback.mediumImpact();
    InterstitialAdManager.instance.maybeShow();
  }

  void _editTask(int index) {
    final task = _tasks[index];
    final editController = TextEditingController(text: task.title);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Edit Task', style: TextStyle(color: widget.category.iconColor, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: editController,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Task title...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: widget.category.cardColor, width: 2),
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
              backgroundColor: widget.category.cardColor,
              foregroundColor: widget.category.iconColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final newText = editController.text.trim();
              if (newText.isNotEmpty) {
                setState(() => _tasks[index] = _tasks[index].copyWith(title: newText));
                _saveTasks();
              }
              Navigator.pop(context);
            },
            child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    final date = DateTime(widget.year, widget.month, widget.day);
    final weekDay = _weekDays[date.weekday - 1];
    final doneTasks = _tasks.where((t) => t.isDone).length;
    final total = _tasks.length;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F3EF),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, cat, weekDay, doneTasks, total),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _tasks.isEmpty
                      ? _buildEmptyState(cat)
                      : _buildTaskList(cat),
            ),
            _buildAddTaskBar(cat),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, Category cat, String weekDay, int done, int total) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cat.cardColor, cat.cardColor.withOpacity(0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: cat.cardColor.withOpacity(0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$weekDay',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: cat.iconColor,
                      ),
                    ),
                    Text(
                      '${widget.day} ${_months[widget.month - 1]} ${widget.year}',
                      style: TextStyle(
                        fontSize: 13,
                        color: cat.iconColor.withOpacity(0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      '${total == 0 ? 0 : ((done / total) * 100).round()}%',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: cat.iconColor,
                      ),
                    ),
                    Text(
                      '$done/$total',
                      style: TextStyle(
                        fontSize: 10,
                        color: cat.iconColor.withOpacity(0.7),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (total > 0) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                minHeight: 8,
                backgroundColor: Colors.white.withOpacity(0.3),
                valueColor: AlwaysStoppedAnimation<Color>(
                  done == total ? const Color(0xFF2D6A4F) : Colors.white,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyState(Category cat) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: cat.cardColor.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Text(cat.emoji, style: const TextStyle(fontSize: 52)),
          ),
          const SizedBox(height: 20),
          const Text(
            'No tasks yet!',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A2E),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first task below\nand stay productive 🚀',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskList(Category cat) {
    final pendingTasks = _tasks.where((t) => !t.isDone).toList();
    final doneTasks = _tasks.where((t) => t.isDone).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        if (pendingTasks.isNotEmpty) ...[
          _sectionLabel('⏳ Pending (${pendingTasks.length})'),
          const SizedBox(height: 10),
          ...pendingTasks.map((task) {
            final index = _tasks.indexOf(task);
            return _TaskTile(
              task: task,
              category: cat,
              onToggle: () => _toggleTask(index),
              onDelete: () => _deleteTask(index),
              onEdit: () => _editTask(index),
            );
          }),
          const SizedBox(height: 20),
        ],
        if (doneTasks.isNotEmpty) ...[
          _sectionLabel('✅ Done (${doneTasks.length})'),
          const SizedBox(height: 10),
          ...doneTasks.map((task) {
            final index = _tasks.indexOf(task);
            return _TaskTile(
              task: task,
              category: cat,
              onToggle: () => _toggleTask(index),
              onDelete: () => _deleteTask(index),
              onEdit: () => _editTask(index),
            );
          }),
        ],
      ],
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Color(0xFF888888),
        letterSpacing: 0.3,
      ),
    );
  }

  Widget _buildAddTaskBar(Category cat) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3EF),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cat.cardColor.withOpacity(0.5), width: 1.5),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _addTask(),
                decoration: InputDecoration(
                  hintText: 'Write a new task...',
                  hintStyle: TextStyle(
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                ),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A2E),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: _addTask,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [cat.cardColor, cat.cardColor.withOpacity(0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: cat.cardColor.withOpacity(0.5),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Icon(Icons.add_rounded, color: cat.iconColor, size: 28),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  final Task task;
  final Category category;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _TaskTile({
    required this.task,
    required this.category,
    required this.onToggle,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white, size: 26),
      ),
      onDismissed: (_) => onDelete(),
      child: GestureDetector(
        onLongPress: onEdit,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: task.isDone
                ? const Color(0xFF2D6A4F).withOpacity(0.08)
                : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: task.isDone
                  ? const Color(0xFF2D6A4F).withOpacity(0.3)
                  : category.cardColor.withOpacity(0.25),
              width: 1.5,
            ),
            boxShadow: task.isDone
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: task.isDone
                        ? const Color(0xFF2D6A4F)
                        : Colors.transparent,
                    border: Border.all(
                      color: task.isDone
                          ? const Color(0xFF2D6A4F)
                          : category.cardColor,
                      width: 2.5,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: task.isDone
                      ? const Icon(Icons.check_rounded,
                          color: Colors.white, size: 16)
                      : null,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: task.isDone
                        ? const Color(0xFF2D6A4F)
                        : const Color(0xFF1A1A2E),
                    decoration: task.isDone
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                    decorationColor: const Color(0xFF2D6A4F),
                  ),
                ),
              ),
              GestureDetector(
                onTap: onEdit,
                child: Icon(
                  Icons.edit_rounded,
                  color: Colors.grey.shade400,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}