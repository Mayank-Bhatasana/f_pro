import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db_helper.dart';
import 'auth_screen.dart';

// ══════════════════════════════════════════════════════════════════════════════
// HomeScreen — owns the BottomNav and passes currentUser down to both tabs
// ══════════════════════════════════════════════════════════════════════════════

class HomeScreen extends StatefulWidget {
  final int userId;
  const HomeScreen({super.key, required this.userId});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  Map<String, dynamic>? _currentUser;

  @override
  void initState() {
    super.initState();
    _reloadUser();
  }

  Future<void> _reloadUser() async {
    final u = await DBHelper.getUserById(widget.userId);
    if (mounted) setState(() => _currentUser = u);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _tab == 0
          ? _BrowseTab(currentUser: _currentUser)
          : _ProfileTab(currentUser: _currentUser, onUpdated: _reloadUser),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        selectedItemColor: const Color(0xFFE91E8C),
        unselectedItemColor: const Color(0xFF888888),
        backgroundColor: const Color(0xFFFFF0F5),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Browse'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'My Profile'),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Browse Tab — shows profiles matching the logged-in user's preferred gender
// ══════════════════════════════════════════════════════════════════════════════

class _BrowseTab extends StatefulWidget {
  final Map<String, dynamic>? currentUser;
  const _BrowseTab({required this.currentUser});

  @override
  State<_BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<_BrowseTab> {
  List<Map<String, dynamic>> _users = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  @override
  void didUpdateWidget(_BrowseTab old) {
    super.didUpdateWidget(old);
    // Reload if the logged-in user's preference changed (e.g. after profile edit)
    if (widget.currentUser?['preferred_gender'] != old.currentUser?['preferred_gender']) {
      _load();
    }
  }

  Future<void> _load() async {
    if (widget.currentUser == null) return;
    final users = await DBHelper.browse(
      excludeId: widget.currentUser!['id'] as int,
      preferredGender: widget.currentUser!['preferred_gender'] as String? ?? 'Any',
    );
    if (mounted) setState(() { _users = users; _loading = false; });
  }

  Future<void> _toggleFav(Map<String, dynamic> user) async {
    final isFav = (user['is_favorite'] as int? ?? 0) == 1;
    await DBHelper.toggleFavorite(user['id'] as int, !isFav);
    _load();
  }

  static int _age(String? dob) {
    if (dob == null || dob.isEmpty) return 0;
    final b = DateTime.parse(dob);
    final n = DateTime.now();
    int age = n.year - b.year;
    if (n.month < b.month || (n.month == b.month && n.day < b.day)) age--;
    return age;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // App bar
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
              Text('💍', style: TextStyle(fontSize: 24)),
              SizedBox(width: 8),
              Text('Matrimony',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                      color: Color(0xFF1A1A2E))),
            ]),
          ),
          if (widget.currentUser != null && widget.currentUser!['preferred_gender'] != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Showing: ${widget.currentUser!['preferred_gender']} profiles',
                style: const TextStyle(fontSize: 13, color: Color(0xFF888888)),
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFFE91E8C)))
                : _users.isEmpty
                    ? const Center(child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.people_outline, size: 72, color: Color(0xFFDDAABB)),
                          SizedBox(height: 16),
                          Text('No profiles found',
                              style: TextStyle(fontSize: 16, color: Color(0xFF999999))),
                        ],
                      ))
                    : RefreshIndicator(
                        color: const Color(0xFFE91E8C),
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 16),
                          itemCount: _users.length,
                          itemBuilder: (ctx, i) {
                            final u = _users[i];
                            final age = _age(u['dob'] as String?);
                            final isFav = (u['is_favorite'] as int? ?? 0) == 1;
                            return _ProfileCard(
                              user: u,
                              age: age,
                              isFav: isFav,
                              onFavTap: () => _toggleFav(u),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

// ── Profile card used in Browse list ─────────────────────────────────────────

class _ProfileCard extends StatelessWidget {
  final Map<String, dynamic> user;
  final int age;
  final bool isFav;
  final VoidCallback onFavTap;

  const _ProfileCard({
    required this.user,
    required this.age,
    required this.isFav,
    required this.onFavTap,
  });

  static const Color _pink = Color(0xFFE91E8C);

  @override
  Widget build(BuildContext context) {
    final photo = user['photo_path'] as String?;
    final gender = user['gender'] as String?;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: photo != null && photo.isNotEmpty
                ? Image.file(File(photo), height: 240, width: double.infinity, fit: BoxFit.cover)
                : Container(
                    height: 180, width: double.infinity,
                    color: const Color(0xFFF8D7E8),
                    child: const Icon(Icons.person, size: 80, color: _pink),
                  ),
          ),
          // Info
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        age > 0 ? '${user['name']}  $age' : '${user['name']}',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold,
                            color: Color(0xFF1A1A2E)),
                      ),
                    ),
                    GestureDetector(
                      onTap: onFavTap,
                      child: Icon(isFav ? Icons.favorite : Icons.favorite_border,
                          color: _pink, size: 28),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                if (gender != null)
                  Text('${gender == 'Male' ? '👨' : '👩'}  $gender',
                      style: const TextStyle(fontSize: 14, color: Color(0xFF555555))),
                const SizedBox(height: 2),
                if (user['city'] != null)
                  Text('📍  ${user['city']}',
                      style: const TextStyle(fontSize: 14, color: Color(0xFF555555))),
                if (user['preferred_language'] != null) ...[
                  const SizedBox(height: 2),
                  Text('🗣️  Prefers ${user['preferred_language']}-speaking partner',
                      style: const TextStyle(fontSize: 13, color: Color(0xFF888888))),
                ],
                if (user['about'] != null && (user['about'] as String).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(user['about'] as String,
                      style: const TextStyle(fontSize: 15, color: Color(0xFF444444), height: 1.5)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// My Profile Tab — view + edit own profile
// ══════════════════════════════════════════════════════════════════════════════

class _ProfileTab extends StatefulWidget {
  final Map<String, dynamic>? currentUser;
  final VoidCallback onUpdated;
  const _ProfileTab({required this.currentUser, required this.onUpdated});

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab> {
  bool _editing = false;

  // Edit form state
  DateTime? _dob;
  String _gender          = 'Male';
  String _preferredGender = 'Female';
  String _city            = 'Mumbai';
  String _preferredLang   = 'Hindi';
  String? _photoPath;
  final _aboutCtrl = TextEditingController();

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
  void initState() { super.initState(); _syncFromUser(); }

  @override
  void didUpdateWidget(_ProfileTab old) {
    super.didUpdateWidget(old);
    if (!_editing) _syncFromUser();
  }

  @override
  void dispose() { _aboutCtrl.dispose(); super.dispose(); }

  void _syncFromUser() {
    final u = widget.currentUser;
    if (u == null) return;
    _aboutCtrl.text    = u['about'] ?? '';
    final d = u['dob'] as String?;
    _dob               = (d != null && d.isNotEmpty) ? DateTime.parse(d) : null;
    _gender            = u['gender']            ?? 'Male';
    _preferredGender   = u['preferred_gender']  ?? 'Female';
    _city              = _cities.contains(u['city']) ? u['city'] as String : 'Mumbai';
    _preferredLang     = _languages.contains(u['preferred_language'])
        ? u['preferred_language'] as String : 'Hindi';
    _photoPath         = u['photo_path'] as String?;
  }

  static int _age(String? dob) {
    if (dob == null || dob.isEmpty) return 0;
    final b = DateTime.parse(dob);
    final n = DateTime.now();
    int age = n.year - b.year;
    if (n.month < b.month || (n.month == b.month && n.day < b.day)) age--;
    return age;
  }

  static String _fmtDate(String dob) {
    final d = DateTime.parse(dob);
    return '${d.day}/${d.month}/${d.year}';
  }

  Future<void> _pickDOB() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(2000),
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

  Future<void> _saveEdits() async {
    final u = widget.currentUser;
    if (u == null) return;
    await DBHelper.updateUser(u['id'] as int, {
      'dob':                _dob?.toIso8601String().split('T').first ?? u['dob'],
      'gender':             _gender,
      'preferred_gender':   _preferredGender,
      'city':               _city,
      'about':              _aboutCtrl.text.trim(),
      'photo_path':         _photoPath,
      'preferred_language': _preferredLang,
    });
    setState(() => _editing = false);
    widget.onUpdated();
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen()),
    );
  }

  // ── build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (widget.currentUser == null) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFE91E8C)));
    }
    return _editing ? _buildEditView() : _buildViewMode();
  }

  // ── View mode ──────────────────────────────────────────────────────────────

  Widget _buildViewMode() {
    final u = widget.currentUser!;
    final age   = _age(u['dob'] as String?);
    final photo = u['photo_path'] as String?;

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Pink gradient header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFDE8F0), Color(0xFFFFC2DC)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 55,
                    backgroundColor: const Color(0xFFF8D7E8),
                    backgroundImage: photo != null && photo.isNotEmpty
                        ? FileImage(File(photo)) as ImageProvider
                        : null,
                    child: (photo == null || photo.isEmpty)
                        ? const Icon(Icons.person, size: 55, color: _pink)
                        : null,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    age > 0 ? '${u['name']}, $age' : '${u['name']}',
                    style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(height: 4),
                  Text(u['email'] ?? '',
                      style: const TextStyle(fontSize: 14, color: Color(0xFF666666))),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Info card 1
                  _infoCard([
                    _infoRow(Icons.cake, 'Date of Birth',
                        (u['dob'] != null && (u['dob'] as String).isNotEmpty)
                            ? _fmtDate(u['dob'] as String) : '—'),
                    _infoRow(Icons.person_outline, 'Gender', u['gender'] ?? '—'),
                    _infoRow(Icons.location_city, 'City', u['city'] ?? '—'),
                  ]),
                  const SizedBox(height: 12),
                  // Info card 2
                  _infoCard([
                    _infoRow(Icons.favorite_border, 'Looking For', u['preferred_gender'] ?? '—'),
                    _infoRow(Icons.language, 'Partner Language', u['preferred_language'] ?? '—'),
                  ]),
                  // About card
                  if (u['about'] != null && (u['about'] as String).isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8)],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(children: [
                            Icon(Icons.edit_note, color: _pink, size: 20),
                            SizedBox(width: 8),
                            Text('About', style: TextStyle(
                                fontWeight: FontWeight.bold, color: Color(0xFF888888))),
                          ]),
                          const SizedBox(height: 8),
                          Text(u['about'] as String,
                              style: const TextStyle(fontSize: 15, height: 1.5)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity, height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => setState(() => _editing = true),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit Profile', style: TextStyle(fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _pink, foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity, height: 50,
                    child: OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, color: Colors.red),
                      label: const Text('Logout',
                          style: TextStyle(color: Colors.red, fontSize: 16)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(List<Widget> rows) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 8)],
      ),
      child: Column(children: rows),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: _pink, size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF888888))),
              Text(value,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Edit mode ──────────────────────────────────────────────────────────────

  Widget _buildEditView() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar
            Row(
              children: [
                const Text('Edit Profile',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const Spacer(),
                TextButton(
                  onPressed: () {
                    setState(() { _editing = false; _syncFromUser(); });
                  },
                  child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Photo
            Center(
              child: GestureDetector(
                onTap: _pickPhoto,
                child: Container(
                  width: 90, height: 90,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8D7E8),
                    shape: BoxShape.circle,
                    border: Border.all(color: _pink.withAlpha(80), width: 2),
                  ),
                  child: (_photoPath != null && _photoPath!.isNotEmpty)
                      ? ClipOval(child: Image.file(File(_photoPath!),
                          fit: BoxFit.cover, width: 90, height: 90))
                      : const Column(mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_a_photo, color: _pink, size: 26),
                            SizedBox(height: 4),
                            Text('Change', style: TextStyle(color: _pink, fontSize: 11)),
                          ]),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // DOB
            GestureDetector(
              onTap: _pickDOB,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F0F4),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  const Icon(Icons.cake, color: _pink, size: 22),
                  const SizedBox(width: 12),
                  Text(
                    _dob == null
                        ? 'Date of Birth'
                        : '${_dob!.day}/${_dob!.month}/${_dob!.year}',
                    style: TextStyle(
                      color: _dob == null ? const Color(0xFFBBBBBB) : const Color(0xFF1A1A2E),
                      fontSize: 15,
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 12),

            // Gender radio
            _radioBox(
              label: 'Your Gender',
              icon: Icons.person_outline,
              options: const ['Male', 'Female'],
              value: _gender,
              onChanged: (v) => setState(() => _gender = v),
            ),
            const SizedBox(height: 12),

            // Preferred gender radio
            _radioBox(
              label: 'Partner Gender Preference',
              icon: Icons.favorite_border,
              options: const ['Male', 'Female', 'Any'],
              value: _preferredGender,
              onChanged: (v) => setState(() => _preferredGender = v),
            ),
            const SizedBox(height: 12),

            // City dropdown
            _dropdown(
              label: 'City',
              icon: Icons.location_city,
              items: _cities,
              value: _city,
              onChanged: (v) => setState(() => _city = v!),
            ),
            const SizedBox(height: 12),

            // About
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8F0F4),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                  padding: EdgeInsets.only(left: 16, top: 12),
                  child: Row(children: [
                    Icon(Icons.edit_note, color: _pink, size: 22),
                    SizedBox(width: 8),
                    Text('About You',
                        style: TextStyle(color: Color(0xFFBBBBBB), fontSize: 15)),
                  ]),
                ),
                TextFormField(
                  controller: _aboutCtrl,
                  maxLines: 4,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.fromLTRB(16, 4, 16, 4),
                    counterStyle: TextStyle(color: Color(0xFF999999), fontSize: 12),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),

            // Preferred language dropdown
            _dropdown(
              label: 'Preferred Partner Language',
              icon: Icons.language,
              items: _languages,
              value: _preferredLang,
              onChanged: (v) => setState(() => _preferredLang = v!),
            ),
            const SizedBox(height: 28),

            SizedBox(
              width: double.infinity, height: 54,
              child: ElevatedButton(
                onPressed: _saveEdits,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _pink, foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 4,
                ),
                child: const Text('Save Changes',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ── shared edit sub-widgets ────────────────────────────────────────────────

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
        items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: onChanged,
      ),
    );
  }
}
