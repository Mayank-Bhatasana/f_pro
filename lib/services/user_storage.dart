import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class UserStorage {
  static const String _key = 'users_list';

  // Save all users as JSON string list
  static Future<void> saveUsers(List<UserModel> users) async {
    final prefs = await SharedPreferences.getInstance();
    final list = users.map((u) => jsonEncode(u.toMap())).toList();
    await prefs.setStringList(_key, list);
  }

  // Load all users
  static Future<List<UserModel>> loadUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list.map((s) {
      final map = Map<String, String>.from(jsonDecode(s) as Map);
      return UserModel.fromMap(map);
    }).toList();
  }

  // Add a single user
  static Future<void> addUser(UserModel user) async {
    final users = await loadUsers();
    users.add(user);
    await saveUsers(users);
  }

  // Delete a user by index
  static Future<void> deleteUser(int index) async {
    final users = await loadUsers();
    if (index >= 0 && index < users.length) {
      users.removeAt(index);
      await saveUsers(users);
    }
  }

  // Toggle favourite for a user by index
  static Future<void> toggleFavorite(int index) async {
    final users = await loadUsers();
    if (index >= 0 && index < users.length) {
      users[index] = users[index].copyWith(isFavorite: !users[index].isFavorite);
      await saveUsers(users);
    }
  }
}
