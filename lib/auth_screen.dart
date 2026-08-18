import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db_helper.dart';
import 'home_screen.dart';

// Three steps in one screen: login → register → profile setup
enum _Step { login, register, profile }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  _Step _step = _Step.login;

  // Controllers used across steps
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _nameCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _aboutCtrl   = TextEditingController();

  // Profile-setup fields
  DateTime? _dob;
  String _gender          = 'Male';
  String _preferredGender = 'Female';
  String _city            = 'Mumbai';
  String _preferredLang   = 'Hindi';
  String? _photoPath;

  bool _showPass    = false;
  bool _showConfirm = false;
  bool _loading     = false;
  int? _newUserId; // set after step-1 insert, used in step-2 update

  final _key1 = GlobalKey<FormState>(); // login form
  final _key2 = GlobalKey<FormState>(); // register form
  final _key3 = GlobalKey<FormState>(); // profile form

  static const Color _pink = Color(0xFFE91E8C);

  static const _cities = [
    'Mumbai', 'Delhi', 'Bengaluru', 'Hyderabad', 'Chennai',
    'Kolkata', 'Pune', 'Ahmedabad', 'Jaipur', 'Surat',
    'Lucknow', 'Nagpur', 'Indore', 'Bhopal', 'Chandigarh',
  ];

  static const _languages = [
    'Hindi', 'English', 'Marathi', 'Tamil', 'Telugu',
    'Kannada', 'Bengali', 'Gujarati', 'Punjabi', 'Malayalam',
    'Odia', 'Urdu',
  ];

  @override
  void dispose() {
    _emailCtrl.dispose(); _passCtrl.dispose();
    _nameCtrl.dispose();  _confirmCtrl.dispose();
    _aboutCtrl.dispose();
    super.dispose();
  }

  // ── navigation helpers ─────────────────────────────────────────────────────

  Future<void> _goHome(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('user_id', userId);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => HomeScreen(userId: userId)),
    );
  }

  // ── actions ────────────────────────────────────────────────────────────────

  Future<void> _login() async {
    if (!_key1.currentState!.validate()) return;
    setState(() => _loading = true);
    final user = await DBHelper.login(_emailCtrl.text.trim(), _passCtrl.text);
    setState(() => _loading = false);
    if (user == null) {
      _snack('Invalid email or password', Colors.red);
      return;
    }
    await _goHome(user['id'] as int);
  }

  Future<void> _register() async {
    if (!_key2.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final id = await DBHelper.insertUser({
        'name':     _nameCtrl.text.trim(),
        'email':    _emailCtrl.text.trim(),
        'password': _passCtrl.text,
      });
      setState(() { _newUserId = id; _step = _Step.profile; _loading = false; });
    } catch (e) {
      print(e);
      setState(() => _loading = false);
      // Only say "already registered" if it's actually a uniqueness conflict
      final msg = e.toString().toLowerCase();
      if (msg.contains('unique') || msg.contains('constraint')) {
        _snack('Email already registered. Please sign in.', Colors.red);
      } else {
        // Show the real error so it's easier to debug
        _snack('Registration failed: $e', Colors.red);
      }
    }
  }

  Future<void> _saveProfile() async {
    if (!_key3.currentState!.validate()) return;
    if (_dob == null) { _snack('Please select your date of birth', Colors.red); return; }
    setState(() => _loading = true);
    await DBHelper.updateUser(_newUserId!, {
      'dob':                _dob!.toIso8601String().split('T').first,
      'gender':             _gender,
      'preferred_gender':   _preferredGender,
      'city':               _city,
      'about':              _aboutCtrl.text.trim(),
      'photo_path':         _photoPath,
      'preferred_language': _preferredLang,
    });
    setState(() => _loading = false);
    await _goHome(_newUserId!);
  }

  Future<void> _pickDOB() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2000),
      firstDate: DateTime(1940),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _pink),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _photoPath = picked.path);
  }

  void _snack(String msg, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: color),
    );
  }

  // ── reusable widgets ───────────────────────────────────────────────────────

  // Standard single-line input field
  Widget _field({
    required TextEditingController ctrl,
    required String hint,
    required IconData icon,
    bool obscure = false,
    bool? showText,
    VoidCallback? onToggle,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8F0F4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextFormField(
        controller: ctrl,
        obscureText: obscure && !(showText ?? false),
        keyboardType: keyboard,
        validator: validator,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFBBBBBB)),
          prefixIcon: Icon(icon, color: _pink, size: 22),
          suffixIcon: onToggle != null
              ? IconButton(
                  icon: Icon(
                    (showText ?? false)
                        ? Icons.visibility
                        : Icons.visibility_off_outlined,
                    color: Colors.grey, size: 20,
                  ),
                  onPressed: onToggle,
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        ),
      ),
    );
  }

  // About / multiline field
  Widget _aboutField() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8F0F4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16, top: 12),
            child: Row(
              children: [
                Icon(Icons.edit_note, color: _pink, size: 22),
                SizedBox(width: 8),
                Text('About You', style: TextStyle(color: Color(0xFFBBBBBB), fontSize: 15)),
              ],
            ),
          ),
          TextFormField(
            controller: _aboutCtrl,
            maxLines: 4,
            maxLength: 300,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Write something about yourself' : null,
            decoration: const InputDecoration(
              border: InputBorder.none,
              contentPadding: EdgeInsets.fromLTRB(16, 4, 16, 4),
              counterStyle: TextStyle(color: Color(0xFF999999), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // Big pink button
  Widget _pinkBtn(String label, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _loading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: _pink,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 4,
        ),
        child: _loading
            ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
            : Text(label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // Shared header (heart icon + title + subtitle)
  Widget _header(String title, String sub) {
    return Column(
      children: [
        const SizedBox(height: 48),
        Container(
          width: 80, height: 80,
          decoration: const BoxDecoration(color: Color(0xFFF8D7E8), shape: BoxShape.circle),
          child: const Icon(Icons.favorite, color: _pink, size: 38),
        ),
        const SizedBox(height: 20),
        Text(title,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF1A1A2E))),
        const SizedBox(height: 6),
        Text(sub, style: const TextStyle(fontSize: 14, color: Color(0xFF888888))),
        const SizedBox(height: 28),
      ],
    );
  }

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFDE8F0), Color(0xFFFFC2DC)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: switch (_step) {
              _Step.login   => _buildLogin(),
              _Step.register => _buildRegister(),
              _Step.profile  => _buildProfile(),
            },
          ),
        ),
      ),
    );
  }

  // ── Step 0: Login ──────────────────────────────────────────────────────────

  Widget _buildLogin() {
    return Form(
      key: _key1,
      child: Column(
        children: [
          _header('Welcome Back', 'Sign in to find your match'),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(200),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                _field(
                  ctrl: _emailCtrl, hint: 'Email', icon: Icons.mail_outline,
                  keyboard: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 12),
                _field(
                  ctrl: _passCtrl, hint: 'Password', icon: Icons.lock_outline,
                  obscure: true, showText: _showPass,
                  onToggle: () => setState(() => _showPass = !_showPass),
                  validator: (v) => (v == null || v.isEmpty) ? 'Enter password' : null,
                ),
                const SizedBox(height: 20),
                _pinkBtn('Sign In', _login),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: () => setState(() {
              _step = _Step.register;
              _emailCtrl.clear(); _passCtrl.clear();
            }),
            child: const Text("Don't have an account? Register",
                style: TextStyle(color: _pink, fontSize: 14)),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Step 1: Register ───────────────────────────────────────────────────────

  Widget _buildRegister() {
    return Form(
      key: _key2,
      child: Column(
        children: [
          _header('Find Your Match', 'Create your account to get started'),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(200),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                _field(
                  ctrl: _nameCtrl, hint: 'Full Name', icon: Icons.person_outline,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your name' : null,
                ),
                const SizedBox(height: 12),
                _field(
                  ctrl: _emailCtrl, hint: 'Email', icon: Icons.mail_outline,
                  keyboard: TextInputType.emailAddress,
                  validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
                ),
                const SizedBox(height: 12),
                _field(
                  ctrl: _passCtrl, hint: 'Password', icon: Icons.lock_outline,
                  obscure: true, showText: _showPass,
                  onToggle: () => setState(() => _showPass = !_showPass),
                  validator: (v) => (v == null || v.length < 6) ? 'Min 6 characters' : null,
                ),
                const SizedBox(height: 12),
                _field(
                  ctrl: _confirmCtrl, hint: 'Confirm Password', icon: Icons.lock_outline,
                  obscure: true, showText: _showConfirm,
                  onToggle: () => setState(() => _showConfirm = !_showConfirm),
                  validator: (v) => v != _passCtrl.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 20),
                _pinkBtn('Continue  →', _register),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Step 1 of 2 — Account Details',
              style: TextStyle(fontSize: 13, color: Color(0xFF999999))),
          const SizedBox(height: 8),
          _stepDots(active: 0),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => setState(() => _step = _Step.login),
            child: const Text('Already have an account? Sign In',
                style: TextStyle(color: _pink, fontSize: 14)),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Step 2: Profile setup ──────────────────────────────────────────────────

  Widget _buildProfile() {
    return Form(
      key: _key3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header('Complete Your Profile', 'Help others know you better!'),

          // Photo picker
          Center(
            child: GestureDetector(
              onTap: _pickPhoto,
              child: Container(
                width: 100, height: 100,
                decoration: BoxDecoration(
                  color: const Color(0xFFF8D7E8),
                  shape: BoxShape.circle,
                  border: Border.all(color: _pink.withAlpha(80), width: 2),
                ),
                child: _photoPath != null
                    ? ClipOval(
                        child: Image.file(File(_photoPath!), fit: BoxFit.cover,
                            width: 100, height: 100))
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_a_photo, color: _pink, size: 30),
                          SizedBox(height: 4),
                          Text('Add Photo',
                              style: TextStyle(color: _pink, fontSize: 12)),
                        ],
                      ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // DOB (calendar picker)
          GestureDetector(
            onTap: _pickDOB,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F0F4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.cake, color: _pink, size: 22),
                  const SizedBox(width: 12),
                  Text(
                    _dob == null
                        ? 'Date of Birth'
                        : '${_dob!.day}/${_dob!.month}/${_dob!.year}',
                    style: TextStyle(
                      color: _dob == null
                          ? const Color(0xFFBBBBBB)
                          : const Color(0xFF1A1A2E),
                      fontSize: 15,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Gender (radio)
          _radioBox(
            label: 'Your Gender',
            icon: Icons.person_outline,
            options: const ['Male', 'Female'],
            value: _gender,
            onChanged: (v) => setState(() => _gender = v),
          ),
          const SizedBox(height: 12),

          // Preferred partner gender (radio)
          _radioBox(
            label: 'Partner Gender Preference',
            icon: Icons.favorite_border,
            options: const ['Male', 'Female', 'Any'],
            value: _preferredGender,
            onChanged: (v) => setState(() => _preferredGender = v),
          ),
          const SizedBox(height: 12),

          // City (dropdown)
          _dropdown(
            label: 'City',
            icon: Icons.location_city,
            items: _cities,
            value: _city,
            onChanged: (v) => setState(() => _city = v!),
          ),
          const SizedBox(height: 12),

          // About
          _aboutField(),
          const SizedBox(height: 12),

          // Preferred partner language (dropdown)
          _dropdown(
            label: 'Preferred Partner Language',
            icon: Icons.language,
            items: _languages,
            value: _preferredLang,
            onChanged: (v) => setState(() => _preferredLang = v!),
          ),
          const SizedBox(height: 24),

          _pinkBtn('Start Exploring ✨', _saveProfile),
          const SizedBox(height: 16),
          Center(child: Column(
            children: [
              const Text('Step 2 of 2 — Your Profile',
                  style: TextStyle(fontSize: 13, color: Color(0xFF999999))),
              const SizedBox(height: 8),
              _stepDots(active: 1),
            ],
          )),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── small sub-widgets ──────────────────────────────────────────────────────

  Widget _stepDots({required int active}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(2, (i) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        width: i == active ? 28 : 10,
        height: 5,
        decoration: BoxDecoration(
          color: i == active ? _pink : const Color(0xFFDDDDDD),
          borderRadius: BorderRadius.circular(4),
        ),
      )),
    );
  }

  Widget _radioBox({
    required String label,
    required IconData icon,
    required List<String> options,
    required String value,
    required void Function(String) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F0F4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: _pink, size: 18),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Color(0xFF888888), fontSize: 13)),
          ]),
          RadioGroup<String>(
            groupValue: value,
            onChanged: (v) => onChanged(v!),
            child: Row(
              children: options.map((opt) => Expanded(
                child: InkWell(
                  onTap: () => onChanged(opt),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(children: [
                    Radio<String>(value: opt, visualDensity: VisualDensity.compact),
                    Flexible(child: Text(opt, style: const TextStyle(fontSize: 13))),
                  ]),
                ),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required IconData icon,
    required List<String> items,
    required String value,
    required void Function(String?) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F0F4),
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: _pink, size: 22),
          border: InputBorder.none,
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF888888), fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
        ),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(e)))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }
}
