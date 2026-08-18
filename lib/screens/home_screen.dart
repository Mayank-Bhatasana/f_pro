import 'dart:io';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/user_storage.dart';
import 'add_user_screen.dart';
import 'user_list_screen.dart';
import 'favorite_screen.dart';
import 'about_us_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _selectedTab == 0 ? const _HomeTab() : const _BrowseTab(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        onTap: (i) => setState(() => _selectedTab = i),
        selectedItemColor: const Color(0xFFE91E8C),
        unselectedItemColor: const Color(0xFF888888),
        backgroundColor: const Color(0xFFFFF0F5),
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Browse'),
        ],
      ),
    );
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab();

  @override
  Widget build(BuildContext context) {
    final items = [
      _GridItem(label: 'Add User', icon: Icons.add, onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddUserScreen()),
        );
        // result == true means a user was added; BrowseTab will reload on next tab switch
        if (result == true && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User added!'), backgroundColor: Color(0xFFE91E8C)),
          );
        }
      }),
      _GridItem(label: 'User List', icon: Icons.format_list_bulleted, onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const UserListScreen()));
      }),
      _GridItem(label: 'Favorite', icon: Icons.favorite, onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoriteScreen()));
      }),
      _GridItem(label: 'About Us', icon: Icons.group, onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutUsScreen()));
      }),
    ];

    return SafeArea(
      child: Column(
        children: [
          // App bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text('💍', style: TextStyle(fontSize: 24)),
                SizedBox(width: 8),
                Text(
                  'Matrimony',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: GridView.count(
                  shrinkWrap: true,
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  children: items.map((item) => _GridCard(item: item)).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GridItem {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _GridItem({required this.label, required this.icon, required this.onTap});
}

class _GridCard extends StatelessWidget {
  final _GridItem item;
  const _GridCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: item.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2196F3),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2196F3).withAlpha(60),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              item.label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Icon(item.icon, color: Colors.white, size: 32),
          ],
        ),
      ),
    );
  }
}

// ── Browse Tab ────────────────────────────────────────────────────────────────

class _BrowseTab extends StatefulWidget {
  const _BrowseTab();

  @override
  State<_BrowseTab> createState() => _BrowseTabState();
}

class _BrowseTabState extends State<_BrowseTab> {
  List<UserModel> _users = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  Future<void> _load() async {
    final users = await UserStorage.loadUsers();
    if (mounted) {
      setState(() {
        _users = users;
        _loading = false;
      });
    }
  }

  Future<void> _toggleFav(int index) async {
    await UserStorage.toggleFavorite(index);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // App bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Text('💍', style: TextStyle(fontSize: 24)),
                SizedBox(width: 8),
                Text(
                  'Matrimony',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFFE91E8C)),
                  )
                : _users.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.people_outline, size: 72, color: Color(0xFFDDAABB)),
                            SizedBox(height: 16),
                            Text(
                              'No profiles yet',
                              style: TextStyle(fontSize: 16, color: Color(0xFF999999)),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Go to Home → Add User to get started',
                              style: TextStyle(fontSize: 13, color: Color(0xFFBBBBBB)),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: _users.length,
                        itemBuilder: (context, index) {
                          final user = _users[index];
                          return _UserCard(
                            user: user,
                            onFavTap: () => _toggleFav(index),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final UserModel user;
  final VoidCallback onFavTap;

  const _UserCard({required this.user, required this.onFavTap});

  static const Color _pink = Color(0xFFE91E8C);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Photo
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: user.photoPath != null
                ? Image.file(
                    File(user.photoPath!),
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  )
                : Container(
                    height: 200,
                    width: double.infinity,
                    color: const Color(0xFFF8D7E8),
                    child: const Icon(Icons.person, size: 80, color: Color(0xFFE91E8C)),
                  ),
          ),
          // Info
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${user.name} ${user.age}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: onFavTap,
                      child: Icon(
                        user.isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: _pink,
                        size: 28,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Text('📍', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(
                      user.city,
                      style: const TextStyle(fontSize: 14, color: Color(0xFF555555)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  user.about,
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF444444),
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
