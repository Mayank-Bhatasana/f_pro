import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;

class DBHelper {
  static Database? _db;

  // Singleton getter
  static Future<Database> get database async {
    _db ??= await _init();
    return _db!;
  }

  static Future<Database> _init() async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'matrimony.db');

    // Extracted so both onCreate and onUpgrade can use the same SQL
    const createSQL = '''
      CREATE TABLE users (
        id                 INTEGER PRIMARY KEY AUTOINCREMENT,
        name               TEXT    NOT NULL,
        email              TEXT    UNIQUE NOT NULL,
        password           TEXT    NOT NULL,
        dob                TEXT,
        gender             TEXT,
        preferred_gender   TEXT,
        city               TEXT,
        about              TEXT,
        photo_path         TEXT,
        preferred_language TEXT,
        is_favorite        INTEGER DEFAULT 0
      )
    ''';

    return openDatabase(
      path,
      version: 2, // bump this whenever schema changes to force a clean rebuild
      onCreate: (db, v) async {
        await db.execute(createSQL);
        await _seed(db);
      },
      onUpgrade: (db, oldV, newV) async {
        // For a dev/uni project just wipe + recreate on any version bump
        await db.execute('DROP TABLE IF EXISTS users');
        await db.execute(createSQL);
        await _seed(db);
      },
    );
  }
  
  static Future<void> _seed(Database db) async {
    final rows = [
      {
        'name': 'Priya Sharma', 'email': 'priya@sample.com', 'password': '__seed__',
        'dob': '1999-03-15', 'gender': 'Female', 'preferred_gender': 'Male',
        'city': 'Mumbai', 'preferred_language': 'Hindi',
        'about': 'Software engineer who loves music, travel, and cooking.',
      },
      {
        'name': 'Anjali Mehta', 'email': 'anjali@sample.com', 'password': '__seed__',
        'dob': '1997-07-22', 'gender': 'Female', 'preferred_gender': 'Male',
        'city': 'Pune', 'preferred_language': 'Marathi',
        'about': 'Teacher by profession and a complete foodie at heart!',
      },
      {
        'name': 'Sneha Patel', 'email': 'sneha@sample.com', 'password': '__seed__',
        'dob': '2000-11-08', 'gender': 'Female', 'preferred_gender': 'Male',
        'city': 'Ahmedabad', 'preferred_language': 'Gujarati',
        'about': 'Aspiring doctor. Love reading novels and doing yoga every morning.',
      },
      {
        'name': 'Rahul Verma', 'email': 'rahul@sample.com', 'password': '__seed__',
        'dob': '1996-05-30', 'gender': 'Male', 'preferred_gender': 'Female',
        'city': 'Delhi', 'preferred_language': 'Hindi',
        'about': 'MBA grad, passionate about cricket, cooking, and long road trips.',
      },
      {
        'name': 'Arjun Singh', 'email': 'arjun@sample.com', 'password': '__seed__',
        'dob': '1998-09-12', 'gender': 'Male', 'preferred_gender': 'Female',
        'city': 'Bengaluru', 'preferred_language': 'Kannada',
        'about': 'IT professional. Love hiking, photography, and good coffee.',
      },
      {
        'name': 'Karan Joshi', 'email': 'karan@sample.com', 'password': '__seed__',
        'dob': '1995-01-20', 'gender': 'Male', 'preferred_gender': 'Female',
        'city': 'Jaipur', 'preferred_language': 'Hindi',
        'about': 'Architect by day, guitarist by night. Passionate about heritage and art.',
      },
    ];
    for (final row in rows) {
      await db.insert('users', row);
    }
  }

  static Future<int> insertUser(Map<String, dynamic> data) async {
    final db = await database;
    return db.insert('users', data, conflictAlgorithm: ConflictAlgorithm.fail);
  }

  static Future<Map<String, dynamic>?> login(String email, String password) async {
    final db = await database;
    final rows = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );
    return rows.isEmpty ? null : rows.first;
  }

  static Future<void> updateUser(int id, Map<String, dynamic> data) async {
    final db = await database;
    await db.update('users', data, where: 'id = ?', whereArgs: [id]);
  }

  static Future<Map<String, dynamic>?> getUserById(int id) async {
    final db = await database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : rows.first;
  }

  static Future<List<Map<String, dynamic>>> browse({
    required int excludeId,
    required String preferredGender,
  }) async {
    final db = await database;
    if (preferredGender == 'Any') {
      return db.query('users', where: 'id != ?', whereArgs: [excludeId]);
    }
    return db.query(
      'users',
      where: 'id != ? AND gender = ?',
      whereArgs: [excludeId, preferredGender],
    );
  }

  static Future<void> toggleFavorite(int id, bool newValue) async {
    final db = await database;
    await db.update(
      'users',
      {'is_favorite': newValue ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
