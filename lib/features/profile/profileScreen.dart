import 'dart:io';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/features/auth/login/loginScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class _T {
  static const bg = Color(0xFFF8F6F0);
  static const ink = Color(0xFF1B211D);
  static const textMid = Color(0xFF6C7268);
  static const textLow = Color(0xFF9CA097);
  static const line = Color(0xFFE7E4DC);

  static const emerald = Color(0xFF1C5340);
  static const emeraldDeep = Color(0xFF163A2D);
  static const emeraldGlow = Color(0xFF2A9D72);
  static const gold = Color(0xFFC8974A);
  static const goldDeep = Color(0xFFC9A961);
  static const slate = Color(0xFF3E4E63);
  static const danger = Color(0xFFC4523F);
  static const dangerDeep = Color(0xFFA3382B);

  static const curve = Curves.easeOutCubic;
}

class Profilescreen extends StatefulWidget {
  const Profilescreen({super.key});

  @override
  State<Profilescreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<Profilescreen>
    with SingleTickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _displayName = '';
  String _email = '';
  String _phone = '';
  String _bio = '';
  String? _localImagePath;

  bool _loading = true;
  bool _saving = false;
  bool _deletingAccount = false;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  User? get _currentUser => _auth.currentUser;
  String get _uid => _currentUser?.uid ?? 'guest';

  String get _keyName => 'profile_name_$_uid';
  String get _keyPhone => 'profile_phone_$_uid';
  String get _keyBio => 'profile_bio_$_uid';
  String get _keyImage => 'profile_image_$_uid';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final user = _auth.currentUser;

    if (!mounted) return;

    setState(() {
      _email = user?.email ?? '';
      _displayName = prefs.getString(_keyName) ?? user?.displayName ?? '';
      _phone = prefs.getString(_keyPhone) ?? '';
      _bio = prefs.getString(_keyBio) ?? '';
      _localImagePath = prefs.getString(_keyImage);
      _loading = false;
    });
    _entrance.forward(from: 0);
  }

  Future<void> _saveProfile({
    required String name,
    required String phone,
    required String bio,
  }) async {
    if (_saving) return;
    setState(() => _saving = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyName, name);
      await prefs.setString(_keyPhone, phone);
      await prefs.setString(_keyBio, bio);

      try {
        await _auth.currentUser?.updateDisplayName(name);
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _displayName = name;
        _phone = phone;
        _bio = bio;
        _saving = false;
      });
      _showSnack('تم تحديث البيانات بنجاح ✓', success: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showError('تعذر تحديث بيانات الحساب.');
    }
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 600,
      );
      if (picked == null) return;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_keyImage, picked.path);

      if (!mounted) return;
      setState(() => _localImagePath = picked.path);
    } catch (_) {
      _showError('تعذر اختيار الصورة الشخصية.');
    }
  }

  void _showSnack(String message, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.amiri(fontWeight: FontWeight.w700),
        ),
        backgroundColor: success ? _T.emerald : _T.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showError(String message) => _showSnack(message);

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'تسجيل الخروج؟',
          style: GoogleFonts.amiri(fontWeight: FontWeight.w700, color: _T.ink),
        ),
        content: Text(
          'سيتم العودة إلى شاشة تسجيل الدخول.',
          style: GoogleFonts.lato(color: _T.textMid),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء', style: TextStyle(color: _T.textMid)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _T.danger,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                await _auth.signOut();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              } catch (_) {
                _showError('تعذر تسجيل الخروج.');
              }
            },
            child: const Text('تسجيل الخروج',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount() {
    if (_deletingAccount) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded,
                  color: _T.danger, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'حذف الحساب نهائياً؟',
                  style: GoogleFonts.amiri(
                      fontWeight: FontWeight.w700, color: _T.ink),
                ),
              ),
            ],
          ),
          content: Text(
            'هذا الإجراء نهائي ولا يمكن التراجع عنه. سيتم حذف جميع بياناتك ومحفوظاتك من التطبيق.',
            style: GoogleFonts.lato(color: _T.textMid, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء', style: TextStyle(color: _T.textMid)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _T.danger,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                _deleteAccount();
              },
              child: const Text('تأكيد الحذف',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteAccount() async {
    if (_deletingAccount) return;

    final user = _auth.currentUser;
    if (user == null) {
      _showError('لم يتم العثور على حساب مسجّل.');
      return;
    }

    final uid = user.uid;
    final imagePath = _localImagePath;

    setState(() => _deletingAccount = true);

    try {
      await user.delete();
      await _clearLocalUserData(uid, imagePath);

      if (!mounted) return;
      _showSuccessAndGoToLogin('تم حذف الحساب والبيانات بنجاح.');
    } catch (_) {
      if (mounted) setState(() => _deletingAccount = false);
      _showError('حدث خطأ أثناء محاولة حذف الحساب.');
    }
  }

  Future<void> _clearLocalUserData(String uid, String? imagePath) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in [
        'profile_name_$uid',
        'profile_phone_$uid',
        'profile_bio_$uid',
        'profile_image_$uid',
      ]) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  void _showSuccessAndGoToLogin(String message) {
    if (!mounted) return;
    _showSnack(message, success: true);

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
    });
  }

  void _showEditSheet() {
    final nameCtrl = TextEditingController(text: _displayName);
    final phoneCtrl = TextEditingController(text: _phone);
    final bioCtrl = TextEditingController(text: _bio);
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 16,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 32,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _T.line,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'تعديل البيانات الشخصية',
                  style: GoogleFonts.amiri(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: _T.ink,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'الاسم الكامل'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'الاسم مطلوب' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'رقم الهاتف'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: bioCtrl,
                  maxLines: 2,
                  decoration:
                      const InputDecoration(labelText: 'السيرة الشخصية / نبذة'),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _T.emerald,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            final name = nameCtrl.text.trim();
                            final phone = phoneCtrl.text.trim();
                            final bio = bioCtrl.text.trim();
                            Navigator.pop(ctx);
                            await _saveProfile(
                                name: name, phone: phone, bio: bio);
                          },
                    child: Text(
                      'حفظ التغييرات',
                      style: GoogleFonts.amiri(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _T.bg,
      bottomNavigationBar: const SafeArea(child: AdaptiveBannerAdWidget()),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _T.emerald),
              )
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'الملف الشخصي الحساب',
                      style: GoogleFonts.amiri(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: _T.ink,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildHeroCard(),
                    const SizedBox(height: 16),
                    _buildInfoCard(),
                    const SizedBox(height: 16),
                    _buildAccountCard(),
                    const SizedBox(height: 16),
                    _buildActionsCard(),
                    const SizedBox(height: 16),
                    _buildAdsFreeCard(),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildAdsFreeCard() {
    final active = AdsFreeManager.instance.isActive;
    final until = AdsFreeManager.instance.until;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _T.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _T.gold.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  color: _T.gold,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'شاهد إعلاناً وربح 3 ساعات بلا إعلانات',
                      style: GoogleFonts.amiri(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: _T.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      active && until != null
                          ? 'الإعلانات مخفية حتى: '
                              '${until.hour}:${until.minute.toString().padLeft(2, '0')}'
                          : 'تجربة كاملة بدون إعلانات لمدة 3 ساعات',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: _T.textMid,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _T.emerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                active
                    ? Icons.verified_rounded
                    : Icons.play_circle_fill_rounded,
                size: 20,
              ),
              label: Text(
                active ? 'كري مزيان، زيد 3 ساعات أخرى' : 'شاهد الإعلان الآن',
                style: GoogleFonts.lato(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () {
                RewardedAdManager.instance.show(
                  onUserEarnedReward: () {
                    AdsFreeManager.instance.grantHours(3);
                    if (!mounted) return;
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          '🎉 مبروك! 3 ساعات بلا إعلانات، تقبّل الله',
                          style: GoogleFonts.lato(
                              fontWeight: FontWeight.w700),
                        ),
                        backgroundColor: _T.emerald,
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [_T.emerald, _T.emeraldGlow],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _T.emerald.withOpacity(0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Stack(
            children: [
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: ClipOval(
                    child: _localImagePath != null
                        ? Image.file(File(_localImagePath!), fit: BoxFit.cover)
                        : _defaultAvatar(),
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      size: 14, color: _T.emerald),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _displayName.isEmpty ? 'المستخدم' : _displayName,
            style: GoogleFonts.amiri(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          Text(
            _email,
            style: GoogleFonts.lato(
              fontSize: 12,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.edit_rounded, color: Colors.white, size: 16),
            label: Text(
              'تعديل الملف الشخصي',
              style: GoogleFonts.amiri(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            onPressed: _showEditSheet,
          ),
        ],
      ),
    );
  }

  Widget _defaultAvatar() {
    return Container(
      color: const Color(0xFFC8974A),
      child: Center(
        child: Text(
          _displayName.isNotEmpty ? _displayName[0].toUpperCase() : '؟',
          style: GoogleFonts.amiri(
            fontSize: 32,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _T.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'البيانات الشخصية',
            style: GoogleFonts.amiri(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _T.emerald,
            ),
          ),
          const SizedBox(height: 10),
          _infoRow('الاسم الكامل', _displayName.isEmpty ? '—' : _displayName),
          _infoRow('البريد الإلكتروني', _email.isEmpty ? '—' : _email),
          _infoRow('رقم الهاتف', _phone.isEmpty ? '—' : _phone),
          if (_bio.isNotEmpty) _infoRow('السيرة / نبذة', _bio),
        ],
      ),
    );
  }

  Widget _buildAccountCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _T.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'تفاصيل الحساب',
            style: GoogleFonts.amiri(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: _T.emerald,
            ),
          ),
          const SizedBox(height: 10),
          _infoRow('معرّف الحساب', _uid.length > 10 ? '${_uid.substring(0, 10)}...' : _uid),
          _infoRow('حالة الحساب', 'مفعل ✓'),
        ],
      ),
    );
  }

  Widget _buildActionsCard() {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _T.line),
      ),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.logout_rounded, color: _T.danger),
            title: Text(
              'تسجيل الخروج',
              style: GoogleFonts.amiri(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _T.danger,
              ),
            ),
            onTap: _confirmSignOut,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete_forever_rounded, color: _T.dangerDeep),
            title: Text(
              'حذف الحساب نهائياً',
              style: GoogleFonts.amiri(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _T.dangerDeep,
              ),
            ),
            onTap: _confirmDeleteAccount,
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.amiri(fontSize: 14, color: _T.textMid),
          ),
          Text(
            value,
            style: GoogleFonts.amiri(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _T.ink,
            ),
          ),
        ],
      ),
    );
  }
}
