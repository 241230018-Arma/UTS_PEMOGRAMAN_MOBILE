import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('recycle_clean_point.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password TEXT NOT NULL,
        total_points INTEGER DEFAULT 0,
        total_kg REAL DEFAULT 0.0
      )
    ''');

    await db.execute('''
      CREATE TABLE pickups (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT NOT NULL,
        material_type TEXT NOT NULL,
        weight_kg REAL NOT NULL,
        points_earned INTEGER NOT NULL,
        address TEXT NOT NULL,
        schedule_date TEXT NOT NULL,
        status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE redemptions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_email TEXT NOT NULL,
        product_name TEXT NOT NULL,
        points_used INTEGER NOT NULL,
        date TEXT NOT NULL,
        status TEXT NOT NULL
      )
    ''');

    await db.insert('users', {
      'name': 'Mass Prass',
      'email': 'budak.pontianak@email.com',
      'password': '123456',
      'total_points': 55250,
      'total_kg': 22.4,
    });
  }

  Future<int> registerUser(String name, String email, String password) async {
    final db = await instance.database;
    return await db.insert(
      'users',
      {
        'name': name,
        'email': email,
        'password': password,
        'total_points': 0,
        'total_kg': 0.0,
      },
      conflictAlgorithm: ConflictAlgorithm.fail,
    );
  }

  // PERBAIKAN 1: Menambahkan <Map<String, dynamic>?>
  Future<Map<String, dynamic>?> loginUser(String email, String password) async {
    final db = await instance.database;
    final res = await db.query(
      'users',
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
    );
    return res.isNotEmpty ? res.first : null;
  }

  // PERBAIKAN 2: Menambahkan <Map<String, dynamic>?>
  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await instance.database;
    final res = await db.query('users', where: 'email = ?', whereArgs: [email]);
    return res.isNotEmpty ? res.first : null;
  }

  Future<int> updateUserStats(String email, int newPoints, double newKg) async {
    final db = await instance.database;
    return await db.update(
      'users',
      {'total_points': newPoints, 'total_kg': newKg},
      where: 'email = ?',
      whereArgs: [email],
    );
  }

  Future<int> insertPickup(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('pickups', row);
  }

  // PERBAIKAN 3: Menambahkan <Map<String, dynamic>> di dalam List
  Future<List<Map<String, dynamic>>> getPickups(String email) async {
    final db = await instance.database;
    return await db.query(
      'pickups',
      where: 'user_email = ?',
      whereArgs: [email],
      orderBy: 'id DESC',
    );
  }

  Future<int> updatePickupStatus(int id, String newStatus) async {
    final db = await instance.database;
    return await db.update(
      'pickups',
      {'status': newStatus},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deletePickup(int id) async {
    final db = await instance.database;
    return await db.delete('pickups', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> insertRedemption(Map<String, dynamic> row) async {
    final db = await instance.database;
    return await db.insert('redemptions', row);
  }

  // PERBAIKAN 4: Menambahkan <Map<String, dynamic>> di dalam List
  Future<List<Map<String, dynamic>>> getRedemptions(String email) async {
    final db = await instance.database;
    return await db.query(
      'redemptions',
      where: 'user_email = ?',
      whereArgs: [email],
      orderBy: 'id DESC',
    );
  }
}