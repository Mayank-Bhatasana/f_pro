import 'dart:io';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/user_storage.dart';

class FavoriteScreen extends StatefulWidget {
  const FavoriteScreen({super.key});

  @override
  State<FavoriteScreen> createState() => _FavoriteScreenState();
}

class _FavoriteScreenState extends State<FavoriteScreen> {
  List<UserModel> _favorites = [];
  bool _loading = true;
  static const Color _pink = Color(0xFFE91E8C);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await UserStorage.loadUsers();
    setState(() {
      _favorites = all.where((u) => u.isFavorite).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDE8F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Favorites',
          style: TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.bold),
        ),
        leading: BackButton(color: _pink),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE91E8C)))
          : _favorites.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.favorite_border, size: 64, color: Color(0xFFDDAABB)),
                      SizedBox(height: 12),
                      Text('No favorites yet', style: TextStyle(color: Color(0xFF999999))),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _favorites.length,
                  itemBuilder: (context, index) {
                    final user = _favorites[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: _pink.withAlpha(20),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0xFFF8D7E8),
                          backgroundImage: user.photoPath != null
                              ? FileImage(File(user.photoPath!))
                              : null,
                          child: user.photoPath == null
                              ? const Icon(Icons.person, color: _pink)
                              : null,
                        ),
                        title: Text(
                          '${user.name}, ${user.age}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        subtitle: Text(
                          '📍 ${user.city}',
                          style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
                        ),
                        trailing: const Icon(Icons.favorite, color: _pink),
                      ),
                    );
                  },
                ),
    );
  }
}
