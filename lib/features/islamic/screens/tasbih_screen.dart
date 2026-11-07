import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/features/islamic/models/dhikr_model.dart';
import 'package:rihla/features/islamic/services/tasbih_storage_service.dart';
import 'package:rihla/features/islamic/widgets/tasbih_counter_widget.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  int _count = 0;
  int _target = 33;
  List<TasbihPreset> _presets = [];
  TasbihPreset _selectedPreset = TasbihStorageService.defaultPresets.first;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    final allPresets = await TasbihStorageService.loadAllPresets();
    final sessionData = await TasbihStorageService.loadCurrentSession();

    final savedPresetId = sessionData['presetId'] as String;
    final foundPreset = allPresets.firstWhere(
      (p) => p.id == savedPresetId,
      orElse: () => allPresets.first,
    );

    if (mounted) {
      setState(() {
        _presets = allPresets;
        _selectedPreset = foundPreset;
        _count = sessionData['count'] as int;
        _target = sessionData['target'] as int;
        _isLoading = false;
      });
    }
  }

  void _onTapCount() {
    setState(() {
      _count++;
    });

    TasbihStorageService.recordCountIncrement(amount: 1);
    TasbihStorageService.saveCurrentSession(
      count: _count,
      target: _target,
      presetId: _selectedPreset.id,
    );

    if (_count == _target) {
      HapticFeedback.heavyImpact();
      _showCompletionDialog();
    }
  }

  void _resetCounter() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'إعادة ضبط العداد',
          style: GoogleFonts.amiri(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
        content: Text(
          'هل ترغب في إعادة ضبط العداد لهذا الذكر إلى الصفر؟',
          style: GoogleFonts.lato(fontSize: 14, color: const Color(0xFF5A6B65)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'إلغاء',
              style: GoogleFonts.lato(color: Colors.grey),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC4705F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _count = 0);
              TasbihStorageService.saveCurrentSession(
                count: 0,
                target: _target,
                presetId: _selectedPreset.id,
              );
            },
            child: const Text('تأكيد الضبط',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showCompletionDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFF2A9D72),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.stars_rounded,
                  color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            Text(
              'تقبّل الله منك!',
              style: GoogleFonts.amiri(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1C5340),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'لقد أتممت القارئ المطلوب ($_target تكرار) من ${_selectedPreset.arabicText}',
              textAlign: TextAlign.center,
              style: GoogleFonts.lato(
                fontSize: 14,
                color: const Color(0xFF5A6B65),
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1C5340),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 12),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('متابعة التسبيح',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  void _selectPreset(TasbihPreset preset) {
    setState(() {
      _selectedPreset = preset;
      _target = preset.defaultTarget;
      _count = 0;
    });
    TasbihStorageService.saveCurrentSession(
      count: 0,
      target: preset.defaultTarget,
      presetId: preset.id,
    );
  }

  void _changeTarget(int newTarget) {
    setState(() => _target = newTarget);
    TasbihStorageService.saveCurrentSession(
      count: _count,
      target: newTarget,
      presetId: _selectedPreset.id,
    );
  }

  void _showAddCustomDhikrDialog() {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController(text: '100');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'إضافة ذكر مخصص',
          style: GoogleFonts.amiri(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'نص الذكر (بالعربية)',
                hintText: 'مثال: لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللَّهِ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: targetCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'العدد المستهدف',
                hintText: '100',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2A9D72),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              final text = titleCtrl.text.trim();
              final targetVal = int.tryParse(targetCtrl.text) ?? 100;
              if (text.isNotEmpty) {
                final newPreset = TasbihPreset(
                  id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                  arabicText: text,
                  transliteration: text,
                  defaultTarget: targetVal,
                  isCustom: true,
                );
                await TasbihStorageService.addCustomPreset(newPreset);
                if (ctx.mounted) Navigator.pop(ctx);
                _loadState();
              }
            },
            child: const Text('حفظ الذكر',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8F6F0),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF2A9D72)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1C5340)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'السبحة الإلكترونية',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: Color(0xFFC8974A)),
            tooltip: 'إضافة ذكر مخصص',
            onPressed: _showAddCustomDhikrDialog,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Presets Selector Bar
            _buildPresetsSelector(),

            const Spacer(),

            // Interactive Counter Ring
            TasbihCounterWidget(
              count: _count,
              target: _target,
              dhikrText: _selectedPreset.arabicText,
              transliteration: _selectedPreset.transliteration,
              onTapCount: _onTapCount,
            ),

            const Spacer(),

            // Target Selector Pills & Reset Button
            _buildBottomControls(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetsSelector() {
    return SizedBox(
      height: 48,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _presets.length,
        itemBuilder: (context, index) {
          final preset = _presets[index];
          final isSelected = preset.id == _selectedPreset.id;
          return GestureDetector(
            onTap: () => _selectPreset(preset),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1C5340) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF1C5340)
                      : const Color(0xFFE8E2D9),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: const Color(0xFF1C5340).withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        )
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  preset.arabicText,
                  style: GoogleFonts.amiri(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : const Color(0xFF1A1A1A),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBottomControls() {
    final targetsList = [33, 100, 500, 1000];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'الهدف:',
                style: GoogleFonts.amiri(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF7A9E92),
                ),
              ),
              const SizedBox(width: 10),
              ...targetsList.map((t) {
                final isSelected = _target == t;
                return GestureDetector(
                  onTap: () => _changeTarget(t),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFC8974A)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFC8974A)
                            : const Color(0xFFE8E2D9),
                      ),
                    ),
                    child: Text(
                      '$t',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF1A1A1A),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          const SizedBox(height: 16),
          IconButton(
            onPressed: _resetCounter,
            icon: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE8E2D9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Icon(
                Icons.refresh_rounded,
                color: Color(0xFFC4705F),
                size: 22,
              ),
            ),
            tooltip: 'إعادة ضبط العداد',
          ),
        ],
      ),
    );
  }
}
