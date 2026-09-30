import 'dart:io';
import 'dart:ui';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rihla/features/auth/login/loginScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ════════════════════════════════════════════════════════════
//  DESIGN TOKENS — same white + glass language as the dashboard
// ════════════════════════════════════════════════════════════
abstract final class _T {
  static const bg = Colors.white;
  static const ink = Color(0xFF1B211D);
  static const textMid = Color(0xFF6C7268);
  static const textLow = Color(0xFF9CA097);
  static const line = Color(0xFFE7E4DC);

  static const emerald = Color(0xFF2E6F57);
  static const emeraldDeep = Color(0xFF163A2D);
  static const emeraldGlow = Color(0xFF6FA98D);
  static const gold = Color(0xFFD8C89B);
  static const goldDeep = Color(0xFFC9A961);
  static const sky = Color(0xFF8FB4D9);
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

  // ---------------------------------------------------------------------------
  // LOAD PROFILE
  // ---------------------------------------------------------------------------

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

  // ---------------------------------------------------------------------------
  // SAVE PROFILE
  // ---------------------------------------------------------------------------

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
      } catch (_) {
        // Local profile data is still saved.
      }

      if (!mounted) return;
      setState(() {
        _displayName = name;
        _phone = phone;
        _bio = bio;
        _saving = false;
      });
      _showSnack('Profile updated ✓', success: true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showError('Unable to update your profile.');
    }
  }

  // ---------------------------------------------------------------------------
  // PICK PROFILE IMAGE
  // ---------------------------------------------------------------------------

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
      _showError('Unable to select the image.');
    }
  }

  // ---------------------------------------------------------------------------
  // SNACKS
  // ---------------------------------------------------------------------------

  void _showSnack(String message, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? _T.emerald : _T.danger,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showError(String message) => _showSnack(message);

  // ---------------------------------------------------------------------------
  // SIGN OUT
  // ---------------------------------------------------------------------------

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        title: const Text(
          'Sign out?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _T.ink),
        ),
        content: const Text(
          'You will be returned to the login screen.',
          style: TextStyle(color: _T.textMid, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel',
                style: TextStyle(color: _T.textMid, fontWeight: FontWeight.w600)),
          ),
          ElevatedButton(
            style: _dangerButtonStyle(),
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
                _showError('Unable to sign out.');
              }
            },
            child: const Text('Sign out',
                style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  ButtonStyle _dangerButtonStyle() => ElevatedButton.styleFrom(
    backgroundColor: _T.danger,
    foregroundColor: Colors.white,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  );

  // ---------------------------------------------------------------------------
  // DELETE ACCOUNT CONFIRMATION
  // ---------------------------------------------------------------------------

  void _confirmDeleteAccount() {
    if (_deletingAccount) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: _T.danger, size: 28),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Delete account?',
                  style: TextStyle(fontWeight: FontWeight.w800, color: _T.ink),
                ),
              ),
            ],
          ),
          content: const Text(
            'This action is permanent. Your account, your tasks and your '
                'local profile data will be deleted. You will not be able '
                'to recover this account after deletion.',
            style: TextStyle(color: _T.textMid, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel',
                  style: TextStyle(
                      color: _T.textMid, fontWeight: FontWeight.w600)),
            ),
            ElevatedButton(
              style: _dangerButtonStyle(),
              onPressed: () {
                Navigator.pop(dialogContext);
                _deleteAccount();
              },
              child: const Text('Delete account',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // DELETE ACCOUNT
  // ---------------------------------------------------------------------------

  Future<void> _deleteAccount() async {
    if (_deletingAccount) return;

    final user = _auth.currentUser;
    if (user == null) {
      _showError('No authenticated user found.');
      return;
    }

    // IMPORTANT: capture these BEFORE user.delete(). After deletion
    // `_uid` becomes 'guest', which used to make the cleanup remove the
    // wrong keys and leave the real user's data on the device.
    final uid = user.uid;
    final imagePath = _localImagePath;

    setState(() => _deletingAccount = true);

    try {
      await user.delete();
      await _clearLocalUserData(uid, imagePath);

      if (!mounted) return;
      _showSuccessAndGoToLogin('Your account has been permanently deleted.');
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _deletingAccount = false);

      if (e.code == 'requires-recent-login') {
        await _showReauthenticationDialog();
        return;
      }
      _showFirebaseDeleteError(e);
    } catch (_) {
      if (mounted) setState(() => _deletingAccount = false);
      _showError('Something went wrong while deleting your account.');
    }
  }

  // ---------------------------------------------------------------------------
  // RE-AUTHENTICATION
  // ---------------------------------------------------------------------------

  Future<void> _showReauthenticationDialog() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final email = user.email;
    if (email == null || email.isEmpty) {
      _showError('Please sign in again before deleting your account.');
      return;
    }

    final uid = user.uid;
    final imagePath = _localImagePath;

    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    bool obscurePassword = true;
    bool isSubmitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26)),
              title: const Text(
                'Confirm your password',
                style: TextStyle(fontWeight: FontWeight.w800, color: _T.ink),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'For security, you need to sign in again before '
                          'deleting your account.',
                      style: TextStyle(color: _T.textMid, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      email,
                      style: const TextStyle(
                          fontWeight: FontWeight.w700, color: _T.emerald),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      enabled: !isSubmitting,
                      decoration: _fieldDecoration(
                        'Password',
                        Icons.lock_outline_rounded,
                        suffix: IconButton(
                          onPressed: isSubmitting
                              ? null
                              : () => setDialogState(
                                  () => obscurePassword = !obscurePassword),
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            color: _T.textLow,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Password is required';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                  isSubmitting ? null : () => Navigator.pop(dialogContext),
                  child: const Text('Cancel',
                      style: TextStyle(color: _T.textMid)),
                ),
                ElevatedButton(
                  style: _dangerButtonStyle(),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) return;

                    setDialogState(() => isSubmitting = true);

                    try {
                      final credential = EmailAuthProvider.credential(
                        email: email,
                        password: passwordController.text,
                      );
                      await user.reauthenticateWithCredential(credential);
                      await user.delete();
                      await _clearLocalUserData(uid, imagePath);

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }
                      if (!mounted) return;

                      setState(() => _deletingAccount = false);
                      _showSuccessAndGoToLogin(
                          'Your account has been permanently deleted.');
                    } on FirebaseAuthException catch (e) {
                      setDialogState(() => isSubmitting = false);

                      String message;
                      switch (e.code) {
                        case 'wrong-password':
                        case 'invalid-credential':
                          message = 'The password is incorrect.';
                          break;
                        case 'user-mismatch':
                          message =
                          'The credentials do not match this account.';
                          break;
                        case 'too-many-requests':
                          message =
                          'Too many attempts. Please try again later.';
                          break;
                        default:
                          message =
                              e.message ?? 'Authentication failed.';
                      }
                      _showError(message);
                    } catch (_) {
                      setDialogState(() => isSubmitting = false);
                      _showError('Unable to verify your password.');
                    }
                  },
                  child: isSubmitting
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white),
                  )
                      : const Text('Confirm & delete',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            );
          },
        );
      },
    );

    passwordController.dispose();
  }

  // ---------------------------------------------------------------------------
  // CLEAR LOCAL DATA (profile + tasks of the deleted user)
  // ---------------------------------------------------------------------------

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

      // Also wipe this user's tasks (same prefix as TaskStorage).
      final taskPrefix = 'rihla_tasks_${uid}_';
      final taskKeys =
      prefs.getKeys().where((k) => k.startsWith(taskPrefix)).toList();
      for (final k in taskKeys) {
        await prefs.remove(k);
      }

      if (imagePath != null && imagePath.isNotEmpty) {
        try {
          final file = File(imagePath);
          if (await file.exists()) await file.delete();
        } catch (_) {
          // Ignore local file deletion errors.
        }
      }
    } catch (_) {
      // Firebase deletion already succeeded; local cleanup is best-effort.
    }
  }

  // ---------------------------------------------------------------------------
  // FIREBASE DELETE ERROR
  // ---------------------------------------------------------------------------

  void _showFirebaseDeleteError(FirebaseAuthException e) {
    String message;
    switch (e.code) {
      case 'user-not-found':
        message = 'This account no longer exists.';
        break;
      case 'network-request-failed':
        message = 'Network error. Please check your internet connection.';
        break;
      case 'too-many-requests':
        message = 'Too many requests. Please try again later.';
        break;
      default:
        message = e.message ?? 'Unable to delete your account.';
    }
    _showError(message);
  }

  // ---------------------------------------------------------------------------
  // SUCCESS
  // ---------------------------------------------------------------------------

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

  // ---------------------------------------------------------------------------
  // EDIT PROFILE
  // ---------------------------------------------------------------------------

  void _showEditSheet() {
    final nameCtrl = TextEditingController(text: _displayName);
    final phoneCtrl = TextEditingController(text: _phone);
    final bioCtrl = TextEditingController(text: _bio);
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: Colors.black.withOpacity(0.35),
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
                const Text(
                  'Edit profile',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: _T.ink,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Update how you appear in Rihla.',
                  style: TextStyle(fontSize: 13, color: _T.textMid),
                ),
                const SizedBox(height: 20),
                _sheetField(
                  controller: nameCtrl,
                  label: 'Full name',
                  icon: Icons.person_outline_rounded,
                  validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                _sheetField(
                  controller: phoneCtrl,
                  label: 'Phone',
                  icon: Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                _sheetField(
                  controller: bioCtrl,
                  label: 'Bio',
                  icon: Icons.edit_note_rounded,
                  maxLines: 3,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _T.emerald,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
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
                    child: const Text(
                      'Save changes',
                      style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      nameCtrl.dispose();
      phoneCtrl.dispose();
      bioCtrl.dispose();
    });
  }

  InputDecoration _fieldDecoration(String label, IconData icon,
      {Widget? suffix}) {
    OutlineInputBorder border(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: c, width: w),
    );
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _T.textLow),
      prefixIcon: Icon(icon, color: _T.emerald, size: 20),
      suffixIcon: suffix,
      filled: true,
      fillColor: _T.emerald.withOpacity(0.05),
      border: border(_T.line),
      enabledBorder: border(_T.line),
      focusedBorder: border(_T.emerald, 1.5),
      errorBorder: border(_T.danger),
      focusedErrorBorder: border(_T.danger, 1.5),
    );
  }

  Widget _sheetField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      validator: validator,
      style: const TextStyle(
        fontSize: 15,
        color: _T.ink,
        fontWeight: FontWeight.w500,
      ),
      decoration: _fieldDecoration(label, icon),
    );
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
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
                  ? const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _T.emerald,
                ),
              )
                  : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Reveal(
                      controller: _entrance,
                      order: 0,
                      child: const Padding(
                        padding: EdgeInsets.only(bottom: 16),
                        child: Text(
                          'Profile',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _T.ink,
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                    ),
                    _Reveal(
                        controller: _entrance,
                        order: 1,
                        child: _buildHeroCard()),
                    const SizedBox(height: 16),
                    _Reveal(
                        controller: _entrance,
                        order: 2,
                        child: _buildInfoCard()),
                    const SizedBox(height: 16),
                    _Reveal(
                        controller: _entrance,
                        order: 3,
                        child: _buildAccountCard()),
                    const SizedBox(height: 16),
                    _Reveal(
                        controller: _entrance,
                        order: 4,
                        child: _buildActionsCard()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HERO (avatar + name + edit)
  // ---------------------------------------------------------------------------

  Widget _buildHeroCard() {
    return _Glass(
      radius: 30,
      tint: _T.emerald,
      topOpacity: 0.96,
      bottomOpacity: 0.84,
      borderColor: Colors.white.withOpacity(0.28),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Stack(
              children: [
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.22),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: _localImagePath != null
                          ? Image.file(
                        File(_localImagePath!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _defaultAvatar(),
                      )
                          : _defaultAvatar(),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.18),
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: const Icon(Icons.camera_alt_rounded,
                          size: 15, color: _T.emerald),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _displayName.isEmpty ? 'Your name' : _displayName,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _email,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: Colors.white.withOpacity(0.75),
                fontWeight: FontWeight.w500,
              ),
            ),
            if (_bio.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                _bio,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Colors.white.withOpacity(0.85),
                ),
              ),
            ],
            const SizedBox(height: 18),
            GestureDetector(
              onTap: _showEditSheet,
              child: Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withOpacity(0.4)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.edit_rounded, color: Colors.white, size: 15),
                    SizedBox(width: 8),
                    Text(
                      'Edit profile',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultAvatar() {
    final initials = _displayName.trim().isNotEmpty
        ? _displayName
        .trim()
        .split(RegExp(r'\s+'))
        .map((e) => e.isNotEmpty ? e[0] : '')
        .take(2)
        .join()
        : (_email.isNotEmpty ? _email[0] : '?');

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_T.emeraldGlow, _T.emeraldDeep],
        ),
      ),
      child: Center(
        child: Text(
          initials.toUpperCase(),
          style: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PERSONAL INFO
  // ---------------------------------------------------------------------------

  Widget _buildInfoCard() {
    return _Glass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Personal info'),
          const SizedBox(height: 8),
          _infoRow(Icons.person_rounded, 'Name',
              _displayName.isEmpty ? '—' : _displayName),
          _divider(),
          _infoRow(Icons.email_outlined, 'Email', _email.isEmpty ? '—' : _email),
          _divider(),
          _infoRow(Icons.phone_outlined, 'Phone', _phone.isEmpty ? '—' : _phone),
          if (_bio.isNotEmpty) ...[
            _divider(),
            _infoRow(Icons.edit_note_rounded, 'Bio', _bio),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACCOUNT DETAILS
  // ---------------------------------------------------------------------------

  Widget _buildAccountCard() {
    final user = _auth.currentUser;

    String fmt(DateTime? dt) =>
        dt == null ? '—' : '${dt.day}/${dt.month}/${dt.year}';

    final uid = _uid;
    final shortUid = uid.length >= 8 ? '${uid.substring(0, 8)}...' : uid;
    final verified = user?.emailVerified == true;

    return _Glass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Account details'),
          const SizedBox(height: 8),
          _infoRow(Icons.fingerprint_rounded, 'User ID', shortUid,
              small: true),
          _divider(),
          _infoRow(Icons.calendar_today_outlined, 'Member since',
              fmt(user?.metadata.creationTime)),
          _divider(),
          _infoRow(Icons.login_rounded, 'Last login',
              fmt(user?.metadata.lastSignInTime)),
          _divider(),
          _infoRow(
            verified ? Icons.verified_rounded : Icons.cancel_outlined,
            'Email verified',
            verified ? 'Verified ✓' : 'Not verified',
            valueColor: verified ? _T.emerald : _T.danger,
            iconColor: verified ? _T.emerald : _T.danger,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTIONS
  // ---------------------------------------------------------------------------

  Widget _buildActionsCard() {
    return _Glass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        children: [
          _actionTile(
            icon: Icons.edit_rounded,
            color: _T.emerald,
            title: 'Edit profile',
            subtitle: 'Update name, phone & bio',
            onTap: _showEditSheet,
          ),
          _divider(),
          _actionTile(
            icon: Icons.photo_library_outlined,
            color: _T.slate,
            title: 'Change photo',
            subtitle: 'Pick from your gallery',
            onTap: _pickImage,
          ),
          _divider(),
          _actionTile(
            icon: Icons.logout_rounded,
            color: _T.danger,
            title: 'Sign out',
            subtitle: 'Log out of your account',
            onTap: _confirmSignOut,
            titleColor: _T.danger,
          ),
          _divider(),
          _actionTile(
            icon: Icons.delete_forever_rounded,
            color: _T.dangerDeep,
            title: 'Delete account',
            subtitle: 'Permanently delete your account and data',
            onTap: _deletingAccount ? () {} : _confirmDeleteAccount,
            titleColor: _T.dangerDeep,
          ),
          if (_deletingAccount) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                color: _T.emerald,
                backgroundColor: _T.emerald.withOpacity(0.12),
                minHeight: 4,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Deleting your account...',
              style: TextStyle(
                fontSize: 12,
                color: _T.textMid,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SMALL PIECES
  // ---------------------------------------------------------------------------

  Widget _sectionTitle(String text) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: _T.textMid,
        letterSpacing: 1.0,
      ),
    );
  }

  Widget _infoRow(
      IconData icon,
      String label,
      String value, {
        Color? valueColor,
        Color iconColor = _T.emerald,
        bool small = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.10),
              shape: BoxShape.circle,
              border: Border.all(color: iconColor.withOpacity(0.18)),
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: _T.textLow,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: small ? 12.5 : 14.5,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? _T.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    return _Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(0.10),
                shape: BoxShape.circle,
                border: Border.all(color: color.withOpacity(0.18)),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: titleColor ?? _T.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: _T.textMid,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: _T.textLow, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Divider(height: 1, color: _T.line.withOpacity(0.8));
}

// ════════════════════════════════════════════════════════════
//  Tap feedback wrapper (soft scale, like the dashboard cards)
// ════════════════════════════════════════════════════════════
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  const _Pressable({required this.child, required this.onTap});

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _scale = 0.98),
      onTapUp: (_) => setState(() => _scale = 1),
      onTapCancel: () => setState(() => _scale = 1),
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Backdrop — plain white + soft colour glows (gives the frosted
//  cards something to blur, so they actually look like glass)
// ════════════════════════════════════════════════════════════
class _GlassBackdrop extends StatelessWidget {
  const _GlassBackdrop();

  @override
  Widget build(BuildContext context) {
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
            top: 420,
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
//  Glass surface — blur + white gradient + hairline border + soft shadow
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
    this.padding = const EdgeInsets.all(16),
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
            width: double.infinity,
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
  final Widget child;
  const _Reveal({
    required this.controller,
    required this.order,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final start = (order / 5) * 0.5;
    final end = (start + 0.5).clamp(0.0, 1.0);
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