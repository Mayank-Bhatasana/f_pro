import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'auth_screen.dart';
import 'home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getInt('user_id');
  runApp(MatrimonyApp(loggedInUserId: userId));
}

class MatrimonyApp extends StatelessWidget {
  final int? loggedInUserId;
  const MatrimonyApp({super.key, this.loggedInUserId});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Matrimony',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFE91E8C)),
        useMaterial3: true,
      ),
      home: loggedInUserId != null
          ? HomeScreen(userId: loggedInUserId!)
          : const AuthScreen(),
    );
  }
}
