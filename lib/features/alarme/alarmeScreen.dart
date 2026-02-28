import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ════════════════════════════════════════════════════════════
//  ENTRY POINT  –  retire main() si tu intègres dans un projet
// ════════════════════════════════════════════════════════════
void main() {
  WidgetsFlutterBinding.ensureInitialized();
   SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white, // Barre du haut
      statusBarIconBrightness: Brightness.dark, // Icônes noires
      
      systemNavigationBarColor: Colors.white, // Barre du bas
      systemNavigationBarIconBrightness: Brightness.dark, // Icônes noires
    ),
  );

  runApp(const Alarmescreen());
}

class Alarmescreen extends StatelessWidget {
  const Alarmescreen({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'Roboto', useMaterial3: true),
    home: const AlarmScreen(),
  );
}

// ════════════════════════════════════════════════════════════
//  CONSTANTES DE THÈME
// ════════════════════════════════════════════════════════════
abstract final class _C {
  static const bg = Color.fromARGB(255, 255, 255, 255);
  static const primary = Color(0xFF3A7D6C);
  static const primaryDeep = Color(0xFF1E4D42);
  static const accent = Color(0xFFE8885A);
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
}


//  MODÈLE
class AlarmModel {
  String id;
  String label;
  TimeOfDay time;
  bool isEnabled;
  List<bool> days; // Lun–Dim

  AlarmModel({
    required this.id,
    required this.label,
    required this.time,
    this.isEnabled = true,
    List<bool>? days,
  }) : days = days ?? List.filled(7, false);

  String get displayTime {
    final h = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String get period => time.period == DayPeriod.am ? 'AM' : 'PM';

  String get daysLabel {
    const n = ['Lu', 'Ma', 'Me', 'Je', 'Ve', 'Sa', 'Di'];
    final active = [
      for (int i = 0; i < 7; i++)
        if (days[i]) n[i],
    ];
    if (active.isEmpty) return 'Une fois';
    if (active.length == 7) return 'Tous les jours';
    if (active.length == 5 && !days[5] && !days[6]) return 'Semaine';
    if (active.length == 2 && days[5] && days[6]) return 'Week-end';
    return active.join(' · ');
  }
}

// ════════════════════════════════════════════════════════════
//  ÉCRAN PRINCIPAL
// ════════════════════════════════════════════════════════════
class AlarmScreen extends StatefulWidget {
  const AlarmScreen({super.key});
  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen>
    with TickerProviderStateMixin {
  final List<AlarmModel> _alarms = [
    AlarmModel(
      id: '1',
      label: 'Salat Fajar',
      time: const TimeOfDay(hour: 4, minute: 0),
      isEnabled: true,
      days: [true, true, true, true, true, true, true],
    ),
    AlarmModel(
      id: '2',
      label: 'Lunch Time',
      time: const TimeOfDay(hour: 13, minute: 0),
      isEnabled: true,
      days: [true, true, true, true, true, false, false],
    ),
    AlarmModel(
      id: '3',
      label: 'Night Skin Care',
      time: const TimeOfDay(hour: 20, minute: 0),
      isEnabled: false,
    ),
  ];

  late final AnimationController _bannerAnim;
  Timer? _clockTimer;
  String _liveTime = '';
  bool _alarmFiring = false;

  @override
  void initState() {
    super.initState();
    _bannerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
    _updateClock();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _updateClock();
      _checkFiring();
    });
  }

  void _updateClock() {
    final now = DateTime.now();
    final t = TimeOfDay.now();
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = now.minute.toString().padLeft(2, '0');
    final s = now.second.toString().padLeft(2, '0');
    final p = now.hour < 12 ? 'AM' : 'PM';
    setState(() => _liveTime = '$h:$m:$s $p');
  }

  void _checkFiring() {
    if (_alarmFiring) return;
    if (DateTime.now().second != 0) return;
    final now = TimeOfDay.now();
    for (final a in _alarms) {
      if (a.isEnabled &&
          a.time.hour == now.hour &&
          a.time.minute == now.minute) {
        _alarmFiring = true;
        _showFiringDialog(a);
        break;
      }
    }
  }

  @override
  void dispose() {
    _bannerAnim.dispose();
    _clockTimer?.cancel();
    super.dispose();
  }

  // ── actions ─────────────────────────────────────────────────
  void _toggle(AlarmModel a, bool v) => setState(() => a.isEnabled = v);

  void _delete(AlarmModel a) {
    HapticFeedback.lightImpact();
    setState(() => _alarms.remove(a));
  }

  Future<void> _openSheet({AlarmModel? existing}) async {
    HapticFeedback.selectionClick();
    final result = await showModalBottomSheet<AlarmModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AlarmSheet(existing: existing),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (existing != null) {
        final idx = _alarms.indexOf(existing);
        if (idx != -1) _alarms[idx] = result;
      } else {
        _alarms.add(result);
      }
      _alarms.sort(
        (a, b) => (a.time.hour * 60 + a.time.minute).compareTo(
          b.time.hour * 60 + b.time.minute,
        ),
      );
    });
  }

  void _showFiringDialog(AlarmModel a) {
    if (_alarmFiring) return;

    _alarmFiring = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _FiringDialog(
        alarm: a,
        onDismiss: () {
          _alarmFiring = false;

          if (Navigator.of(dialogContext).canPop()) {
            Navigator.of(dialogContext).pop();
          }
        },
      ),
    );
  }

  // ── build ────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: _buildTopBar()),
            SliverToBoxAdapter(child: _buildBanner()),
            SliverToBoxAdapter(child: _buildSectionTitle()),
            if (_alarms.isEmpty)
              SliverFillRemaining(child: _buildEmpty())
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _AlarmTile(
                    key: ValueKey(_alarms[i].id),
                    alarm: _alarms[i],
                    index: i,
                    onToggle: (v) => _toggle(_alarms[i], v),
                    onDelete: () => _delete(_alarms[i]),
                    onTap: () => _openSheet(existing: _alarms[i]),
                  ),
                  childCount: _alarms.length,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      floatingActionButton: _AddFab(onTap: () => _openSheet()),
    );
  }

  // ── sous-widgets ─────────────────────────────────────────────
  Widget _buildTopBar() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _C.primaryDeep,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.nightlight_round,
            color: Colors.white,
            size: 22,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'Rihla',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: _C.textDark,
            letterSpacing: -0.5,
          ),
        ),
        const Spacer(),
        Text(
          _liveTime,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _C.textSub,
            letterSpacing: 0.5,
          ),
        ),
      ],
    ),
  );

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
          height: 130,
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
              Positioned(right: -20, top: -30, child: _oval(130, 0.06)),
              Positioned(right: 30, bottom: -40, child: _oval(100, 0.05)),
              Padding(
                padding: const EdgeInsets.all(22),
                child: Row(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: _C.primaryDeep,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.hourglass_bottom_rounded,
                        color: _C.accent,
                        size: 36,
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Get Started',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Reste à l\'heure. Configure tes alarmes et ne rate plus rien.',
                            style: TextStyle(
                              color: Colors.white.withAlpha(178),
                              fontSize: 12.5,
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

  Widget _buildSectionTitle() => Padding(
    padding: const EdgeInsets.fromLTRB(24, 28, 24, 4),
    child: Text(
      '${_alarms.length} Alarme${_alarms.length != 1 ? 's' : ''}',
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _C.textSub,
        letterSpacing: 0.8,
      ),
    ),
  );

  Widget _buildEmpty() => const Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.alarm_off_rounded, size: 56, color: _C.disabled),
      SizedBox(height: 14),
      Text(
        'Aucune alarme',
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
  );
}

// ════════════════════════════════════════════════════════════
//  TILE ALARME
// ════════════════════════════════════════════════════════════
class _AlarmTile extends StatefulWidget {
  final AlarmModel alarm;
  final int index;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const _AlarmTile({
    super.key,
    required this.alarm,
    required this.index,
    required this.onToggle,
    required this.onDelete,
    required this.onTap,
  });

  @override
  State<_AlarmTile> createState() => _AlarmTileState();
}

class _AlarmTileState extends State<_AlarmTile>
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
    final a = widget.alarm;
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
                color: a.isEnabled
                    ? _C.primary.withAlpha(31)
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Column(
                children: [
                  // ── Ligne principale ──
                  InkWell(
                    onTap: widget.onTap,
                    borderRadius: BorderRadius.circular(22),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 18, 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Barre accent
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 4,
                            height: 56,
                            margin: const EdgeInsets.only(right: 16),
                            decoration: BoxDecoration(
                              color: a.isEnabled ? _C.primary : _C.disabled,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          // Heure + label
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      a.displayTime,
                                      style: TextStyle(
                                        fontSize: 40,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -2,
                                        height: 1,
                                        color: a.isEnabled
                                            ? _C.textDark
                                            : _C.disabled,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 5),
                                      child: Text(
                                        a.period,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: a.isEnabled
                                              ? _C.primary
                                              : _C.disabled,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        a.label,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: a.isEnabled
                                              ? _C.textSub
                                              : _C.disabled,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: a.isEnabled
                                            ? _C.primary.withAlpha(26)
                                            : _C.bg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        a.daysLabel,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                          color: a.isEnabled
                                              ? _C.primary
                                              : _C.disabled,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          _CustomSwitch(
                            value: a.isEnabled,
                            onChanged: widget.onToggle,
                          ),
                        ],
                      ),
                    ),
                  ),
                  // ── Zone suppression ──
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
                              'Supprimer l\'alarme',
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
//  SWITCH PERSONNALISÉ
// ════════════════════════════════════════════════════════════
class _CustomSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  const _CustomSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () {
      HapticFeedback.selectionClick();
      onChanged(!value);
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
      width: 54,
      height: 30,
      decoration: BoxDecoration(
        color: value ? _C.primary : const Color(0xFFDDE6E4),
        borderRadius: BorderRadius.circular(15),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.all(3),
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
      ),
    ),
  );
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
//  BOTTOM SHEET AJOUT / ÉDITION
// ════════════════════════════════════════════════════════════
class _AlarmSheet extends StatefulWidget {
  final AlarmModel? existing;
  const _AlarmSheet({this.existing});
  @override
  State<_AlarmSheet> createState() => _AlarmSheetState();
}

class _AlarmSheetState extends State<_AlarmSheet> {
  late TimeOfDay _time;
  late TextEditingController _labelCtrl;
  late List<bool> _days;

  static const _dayNames = ['Lu', 'Ma', 'Me', 'Je', 'Ve', 'Sa', 'Di'];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _time = e?.time ?? TimeOfDay.now();
    _labelCtrl = TextEditingController(text: e?.label ?? '');
    _days = e != null ? List<bool>.from(e.days) : List.filled(7, false);
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _C.primary,
            onPrimary: Colors.white,
            surface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (t != null) setState(() => _time = t);
  }

  void _save() {
    final label = _labelCtrl.text.trim().isEmpty
        ? 'Alarme'
        : _labelCtrl.text.trim();
    Navigator.of(context).pop(
      AlarmModel(
        id:
            widget.existing?.id ??
            DateTime.now().millisecondsSinceEpoch.toString(),
        label: label,
        time: _time,
        isEnabled: widget.existing?.isEnabled ?? true,
        days: List<bool>.from(_days),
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Poignée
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
                  ? 'Modifier l\'alarme'
                  : 'Nouvelle alarme',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: _C.textDark,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 24),

            // ── Sélecteur d'heure ──
            GestureDetector(
              onTap: _pickTime,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: _C.primary.withAlpha(18),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _C.primary.withAlpha(51),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          _time.hourOfPeriod == 0
                              ? '12'
                              : _time.hourOfPeriod.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w900,
                            color: _C.textDark,
                            letterSpacing: -2,
                            height: 1,
                          ),
                        ),
                        const Text(
                          ':',
                          style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w900,
                            color: _C.primary,
                            height: 1.05,
                          ),
                        ),
                        Text(
                          _time.minute.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w900,
                            color: _C.textDark,
                            letterSpacing: -2,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            _time.period == DayPeriod.am ? 'AM' : 'PM',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _C.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 14,
                          color: _C.textSub,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Appuie pour changer l\'heure',
                          style: TextStyle(
                            fontSize: 11,
                            color: _C.textSub,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),

            // ── Label ──
            TextField(
              controller: _labelCtrl,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: _C.textDark,
              ),
              decoration: InputDecoration(
                labelText: 'Nom de l\'alarme',
                labelStyle: const TextStyle(color: _C.textSub, fontSize: 13),
                filled: true,
                fillColor: _C.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _C.primary, width: 1.5),
                ),
                prefixIcon: const Icon(
                  Icons.label_rounded,
                  color: _C.primary,
                  size: 20,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
              ),
            ),
            const SizedBox(height: 18),

            // ── Répétition ──
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Répéter',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _C.textSub,
                  letterSpacing: 0.6,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(7, (i) {
                final on = _days[i];
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _days[i] = !_days[i]);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: on ? _C.primary : _C.bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: on ? _C.primary : _C.disabled,
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        _dayNames[i],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: on ? Colors.white : _C.textSub,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 28),

            // ── Boutons ──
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
    );
  }
}

// ════════════════════════════════════════════════════════════
//  DIALOG ALARME QUI SONNE
// ════════════════════════════════════════════════════════════
class _FiringDialog extends StatefulWidget {
  final AlarmModel alarm;
  final VoidCallback onDismiss;
  const _FiringDialog({required this.alarm, required this.onDismiss});
  @override
  State<_FiringDialog> createState() => _FiringDialogState();
}

class _FiringDialogState extends State<_FiringDialog>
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

  @override
  Widget build(BuildContext context) {
    final a = widget.alarm;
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
                  gradient: _C.grad,
                  boxShadow: [
                    BoxShadow(
                      color: _C.primary.withAlpha(102),
                      blurRadius: 20,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.alarm_rounded,
                  color: Colors.white,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'RÉVEIL !',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _C.primary,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  a.displayTime,
                  style: const TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.w900,
                    color: _C.textDark,
                    letterSpacing: -2,
                    height: 1,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8, left: 6),
                  child: Text(
                    a.period,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: _C.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              a.label,
              style: const TextStyle(
                fontSize: 15,
                color: _C.textSub,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: widget.onDismiss,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: _C.grad,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: _C.primary.withAlpha(90),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Text(
                      'Arrêter',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
