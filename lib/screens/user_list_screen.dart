import 'dart:io';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/user_storage.dart';

class UserListScreen extends StatefulWidget {
  const UserListScreen({super.key});

  @override
  State<UserListScreen> createState() => _UserListScreenState();
}

class _UserListScreenState extends State<UserListScreen> {
  List<UserModel> _users = [];
  bool _loading = true;
  static const Color _pink = Color(0xFFE91E8C);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final users = await UserStorage.loadUsers();
    setState(() {
      _users = users;
      _loading = false;
    });
  }

  Future<void> _delete(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete User'),
        content: Text('Remove ${_users[index].name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await UserStorage.deleteUser(index);
      _load();
    }
  }

  Future<void> _toggleFav(int index) async {
    await UserStorage.toggleFavorite(index);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDE8F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'User List',
          style: TextStyle(color: Color(0xFF1A1A2E), fontWeight: FontWeight.bold),
        ),
        leading: BackButton(color: _pink),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE91E8C)))
          : _users.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 64, color: Color(0xFFDDAABB)),
                      SizedBox(height: 12),
                      Text('No users added yet', style: TextStyle(color: Color(0xFF999999))),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _users.length,
                  itemBuilder: (context, index) {
                    final user = _users[index];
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
                              ? const Icon(Icons.person, color: Color(0xFFE91E8C))
                              : null,
                        ),
                        title: Text(
                          '${user.name}, ${user.age}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        subtitle: Text(
                          '📍 ${user.city}\n${user.email}',
                          style: const TextStyle(fontSize: 13, color: Color(0xFF666666)),
                        ),
                        isThreeLine: true,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                user.isFavorite ? Icons.favorite : Icons.favorite_border,
                                color: user.isFavorite ? _pink : Colors.grey,
                              ),
                              onPressed: () => _toggleFav(index),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                              onPressed: () => _delete(index),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
