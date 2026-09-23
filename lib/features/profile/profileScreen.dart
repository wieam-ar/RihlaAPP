import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:rihla_app/features/auth/login/loginScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Profilescreen extends StatefulWidget {
  const Profilescreen({super.key});

  @override
  State<Profilescreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<Profilescreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String _displayName = '';
  String _email = '';
  String _phone = '';
  String _bio = '';
  String? _localImagePath;

  bool _loading = true;
  bool _saving = false;
  bool _deletingAccount = false;

  User? get _currentUser => _auth.currentUser;

  String get _uid => _currentUser?.uid ?? 'guest';

  String get _keyName => 'profile_name_$_uid';
  String get _keyPhone => 'profile_phone_$_uid';
  String get _keyBio => 'profile_bio_$_uid';
  String get _keyImage => 'profile_image_$_uid';

  @override
  void initState() {
    super.initState();

    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    _loadProfile();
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
      _displayName =
          prefs.getString(_keyName) ?? user?.displayName ?? '';
      _phone = prefs.getString(_keyPhone) ?? '';
      _bio = prefs.getString(_keyBio) ?? '';
      _localImagePath = prefs.getString(_keyImage);
      _loading = false;
    });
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

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Profile updated ✓'),
          backgroundColor: const Color(0xFF2D6A4F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => _saving = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to update your profile.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // PICK PROFILE IMAGE
  // ---------------------------------------------------------------------------

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();

      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 600,
      );

      if (picked == null) return;

      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(_keyImage, picked.path);

      if (!mounted) return;

      setState(() {
        _localImagePath = picked.path;
      });
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to select the image.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // SIGN OUT
  // ---------------------------------------------------------------------------

  void _confirmSignOut() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Sign Out?',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A2E),
          ),
        ),
        content: const Text(
          'You will be returned to the login screen.',
          style: TextStyle(
            color: Color(0xFF888888),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: Colors.grey,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () async {
              Navigator.pop(context);

              try {
                await _auth.signOut();

                if (!mounted) return;

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const LoginScreen(),
                  ),
                      (route) => false,
                );
              } catch (_) {
                if (!mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to sign out.'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text(
              'Sign Out',
              style: TextStyle(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: Colors.red,
                size: 28,
              ),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Delete Account?',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'This action is permanent. Your Firebase account and '
                'local profile data will be deleted. You will not be able '
                'to recover this account after deletion.',
            style: TextStyle(
              color: Color(0xFF666666),
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text(
                'Cancel',
                style: TextStyle(
                  color: Color(0xFF666666),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Navigator.pop(dialogContext);
                _deleteAccount();
              },
              child: const Text(
                'Delete Account',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                ),
              ),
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

    setState(() {
      _deletingAccount = true;
    });

    try {
      /*
       * Firebase can require a recent login before deleting an account.
       *
       * First attempt the deletion.
       */
      await user.delete();

      await _clearLocalUserData();

      if (!mounted) return;

      _showSuccessAndGoToLogin(
        'Your account has been permanently deleted.',
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        if (mounted) {
          setState(() {
            _deletingAccount = false;
          });
        }

        await _showReauthenticationDialog();
        return;
      }

      if (mounted) {
        setState(() {
          _deletingAccount = false;
        });
      }

      _showFirebaseDeleteError(e);
    } catch (_) {
      if (mounted) {
        setState(() {
          _deletingAccount = false;
        });
      }

      _showError(
        'Something went wrong while deleting your account.',
      );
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
      _showError(
        'Please sign in again before deleting your account.',
      );
      return;
    }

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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
              title: const Text(
                'Confirm Your Password',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'For security, Firebase requires you to sign in '
                          'again before deleting your account.',
                      style: TextStyle(
                        color: Color(0xFF777777),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      email,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2D6A4F),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: passwordController,
                      obscureText: obscurePassword,
                      enabled: !isSubmitting,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(
                          Icons.lock_outline_rounded,
                          color: Color(0xFF2D6A4F),
                        ),
                        suffixIcon: IconButton(
                          onPressed: isSubmitting
                              ? null
                              : () {
                            setDialogState(() {
                              obscurePassword =
                              !obscurePassword;
                            });
                          },
                          icon: Icon(
                            obscurePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF5F8F6),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(
                            color: Colors.grey.shade200,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: Color(0xFF2D6A4F),
                            width: 1.5,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null ||
                            value.trim().isEmpty) {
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
                  onPressed: isSubmitting
                      ? null
                      : () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.shade600,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: isSubmitting
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) {
                      return;
                    }

                    setDialogState(() {
                      isSubmitting = true;
                    });

                    try {
                      final credential =
                      EmailAuthProvider.credential(
                        email: email,
                        password: passwordController.text,
                      );

                      await user.reauthenticateWithCredential(
                        credential,
                      );

                      /*
                             * After successful re-authentication,
                             * delete the Firebase account.
                             */
                      await user.delete();

                      await _clearLocalUserData();

                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }

                      if (!mounted) return;

                      setState(() {
                        _deletingAccount = false;
                      });

                      _showSuccessAndGoToLogin(
                        'Your account has been permanently deleted.',
                      );
                    } on FirebaseAuthException catch (e) {
                      setDialogState(() {
                        isSubmitting = false;
                      });

                      String message;

                      switch (e.code) {
                        case 'wrong-password':
                        case 'invalid-credential':
                          message =
                          'The password is incorrect.';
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
                              e.message ??
                                  'Authentication failed.';
                      }

                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(message),
                          backgroundColor: Colors.red.shade600,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    } catch (_) {
                      setDialogState(() {
                        isSubmitting = false;
                      });

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Unable to verify your password.',
                          ),
                          backgroundColor: Colors.red,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  },
                  child: isSubmitting
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'Confirm & Delete',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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
  // CLEAR LOCAL DATA
  // ---------------------------------------------------------------------------

  Future<void> _clearLocalUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final keys = [
        _keyName,
        _keyPhone,
        _keyBio,
        _keyImage,
      ];

      for (final key in keys) {
        await prefs.remove(key);
      }

      final imagePath = _localImagePath;

      if (imagePath != null && imagePath.isNotEmpty) {
        try {
          final file = File(imagePath);

          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {
          // Ignore local file deletion errors.
        }
      }
    } catch (_) {
      // Firebase account deletion remains successful
      // even if local cleanup fails.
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
        message =
        'Network error. Please check your internet connection.';
        break;

      case 'requires-recent-login':
        message =
        'Please sign in again before deleting your account.';
        break;

      case 'too-many-requests':
        message =
        'Too many requests. Please try again later.';
        break;

      default:
        message =
            e.message ?? 'Unable to delete your account.';
    }

    _showError(message);
  }

  // ---------------------------------------------------------------------------
  // SUCCESS
  // ---------------------------------------------------------------------------

  void _showSuccessAndGoToLogin(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF2D6A4F),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
            (route) => false,
      );
    });
  }

  // ---------------------------------------------------------------------------
  // ERROR
  // ---------------------------------------------------------------------------

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 32,
        ),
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
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'Edit Profile',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A2E),
                ),
              ),
              const SizedBox(height: 20),
              _sheetField(
                controller: nameCtrl,
                label: 'Full Name',
                icon: Icons.person_outline_rounded,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Required';
                  }

                  return null;
                },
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
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2D6A4F),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _saving
                      ? null
                      : () async {
                    if (!formKey.currentState!.validate()) {
                      return;
                    }

                    Navigator.pop(ctx);

                    await _saveProfile(
                      name: nameCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                      bio: bioCtrl.text.trim(),
                    );
                  },
                  child: _saving
                      ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Text(
                    'Save Changes',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SHEET FIELD
  // ---------------------------------------------------------------------------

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
        color: Color(0xFF1A1A2E),
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          icon,
          color: const Color(0xFF2D6A4F),
          size: 20,
        ),
        filled: true,
        fillColor: const Color(0xFFF5F8F6),
        labelStyle: const TextStyle(
          color: Color(0xFF9DB5AF),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: Colors.grey.shade200,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Color(0xFF2D6A4F),
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: Colors.red,
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BUILD
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F6),
      body: _loading
          ? const Center(
        child: CircularProgressIndicator(
          color: Color(0xFF2D6A4F),
        ),
      )
          : CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                20,
                20,
                40,
              ),
              child: Column(
                children: [
                  _buildInfoCard(),
                  const SizedBox(height: 16),
                  _buildAccountCard(),
                  const SizedBox(height: 16),
                  _buildActionsCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER
  // ---------------------------------------------------------------------------

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 290,
      pinned: true,
      backgroundColor: const Color(0xFF2D6A4F),
      automaticallyImplyLeading: false,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF1B4332),
                Color(0xFF2D6A4F),
                Color(0xFF40916C),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 12),

                // Avatar
                Stack(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 3,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.25),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ClipOval(
                          child: _localImagePath != null
                              ? Image.file(
                            File(_localImagePath!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return _defaultAvatar();
                            },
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
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 15,
                            color: Color(0xFF2D6A4F),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                Text(
                  _displayName.isEmpty
                      ? 'Your Name'
                      : _displayName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  _email,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.75),
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 16),

                GestureDetector(
                  onTap: _showEditSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.4),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Edit Profile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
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
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DEFAULT AVATAR
  // ---------------------------------------------------------------------------

  Widget _defaultAvatar() {
    final initials = _displayName.isNotEmpty
        ? _displayName
        .trim()
        .split(' ')
        .map(
          (e) => e.isNotEmpty ? e[0] : '',
    )
        .take(2)
        .join()
        : (_email.isNotEmpty
        ? _email[0].toUpperCase()
        : '?');

    return Container(
      color: const Color(0xFF40916C),
      child: Center(
        child: Text(
          initials.toUpperCase(),
          style: const TextStyle(
            fontSize: 32,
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
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Personal Info'),
          const SizedBox(height: 12),
          _infoRow(
            Icons.person_rounded,
            'Name',
            _displayName.isEmpty ? '—' : _displayName,
          ),
          _divider(),
          _infoRow(
            Icons.email_outlined,
            'Email',
            _email.isEmpty ? '—' : _email,
          ),
          _divider(),
          _infoRow(
            Icons.phone_outlined,
            'Phone',
            _phone.isEmpty ? '—' : _phone,
          ),
          if (_bio.isNotEmpty) ...[
            _divider(),
            _infoRow(
              Icons.edit_note_rounded,
              'Bio',
              _bio,
            ),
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

    String fmt(DateTime? dt) {
      if (dt == null) return '—';

      return '${dt.day}/${dt.month}/${dt.year}';
    }

    final uid = _uid;

    final shortUid = uid.length >= 8
        ? '${uid.substring(0, 8)}...'
        : uid;

    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle('Account Details'),
          const SizedBox(height: 12),
          _infoRow(
            Icons.fingerprint_rounded,
            'User ID',
            shortUid,
            small: true,
          ),
          _divider(),
          _infoRow(
            Icons.calendar_today_outlined,
            'Member since',
            fmt(user?.metadata.creationTime),
          ),
          _divider(),
          _infoRow(
            Icons.login_rounded,
            'Last login',
            fmt(user?.metadata.lastSignInTime),
          ),
          _divider(),
          _infoRow(
            user?.emailVerified == true
                ? Icons.verified_rounded
                : Icons.cancel_outlined,
            'Email verified',
            user?.emailVerified == true
                ? 'Verified ✓'
                : 'Not verified',
            valueColor: user?.emailVerified == true
                ? const Color(0xFF2D6A4F)
                : Colors.red.shade400,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTIONS
  // ---------------------------------------------------------------------------

  Widget _buildActionsCard() {
    return _Card(
      child: Column(
        children: [
          _actionTile(
            icon: Icons.edit_rounded,
            iconBg: const Color(0xFFD4E9D7),
            iconColor: const Color(0xFF2D6A4F),
            title: 'Edit Profile',
            subtitle: 'Update name, phone & bio',
            onTap: _showEditSheet,
          ),

          _divider(),

          _actionTile(
            icon: Icons.photo_library_outlined,
            iconBg: const Color(0xFFD6E4F7),
            iconColor: const Color(0xFF1A4A7A),
            title: 'Change Photo',
            subtitle: 'Pick from your gallery',
            onTap: _pickImage,
          ),

          _divider(),

          _actionTile(
            icon: Icons.logout_rounded,
            iconBg: Colors.red.shade50,
            iconColor: Colors.red.shade500,
            title: 'Sign Out',
            subtitle: 'Log out of your account',
            onTap: _confirmSignOut,
            titleColor: Colors.red.shade500,
          ),

          _divider(),

          // DELETE ACCOUNT
          _actionTile(
            icon: Icons.delete_forever_rounded,
            iconBg: Colors.red.shade50,
            iconColor: Colors.red.shade700,
            title: 'Delete Account',
            subtitle: 'Permanently delete your account and data',
            onTap: _deletingAccount
                ? () {}
                : _confirmDeleteAccount,
            titleColor: Colors.red.shade700,
          ),

          if (_deletingAccount) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(
              color: Color(0xFF2D6A4F),
              backgroundColor: Color(0xFFE8EFEB),
              minHeight: 3,
            ),
            const SizedBox(height: 4),
            const Text(
              'Deleting your account...',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF888888),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SECTION TITLE
  // ---------------------------------------------------------------------------

  Widget _sectionTitle(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Color(0xFF888888),
        letterSpacing: 0.5,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // INFO ROW
  // ---------------------------------------------------------------------------

  Widget _infoRow(
      IconData icon,
      String label,
      String value, {
        Color? valueColor,
        bool small = false,
      }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        vertical: 10,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFF0F4F2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: const Color(0xFF2D6A4F),
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF888888),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: small ? 12 : 14,
                    fontWeight: FontWeight.w600,
                    color: valueColor ??
                        const Color(0xFF1A1A2E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // ACTION TILE
  // ---------------------------------------------------------------------------

  Widget _actionTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? titleColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: 12,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: iconColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: titleColor ??
                          const Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF888888),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.grey.shade300,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DIVIDER
  // ---------------------------------------------------------------------------

  Widget _divider() {
    return const Divider(
      height: 1,
      color: Color(0xFFF0EEEA),
    );
  }
}

// ============================================================================
// CARD
// ============================================================================

class _Card extends StatelessWidget {
  final Widget child;

  const _Card({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
      child: child,
    );
  }
}