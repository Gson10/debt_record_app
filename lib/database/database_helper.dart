import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await initDatabase();
    return _database!;
  }

  static Future<Database> initDatabase() async {
    String databasePath = await getDatabasesPath();
    String path = join(databasePath, 'debt_record.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE debtors(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            amount REAL NOT NULL
          )
        ''');
      },
    );
  }

  static Future<int> insertDebtor(String name, double amount) async {
    final db = await database;

    return await db.insert('debtors', {'name': name, 'amount': amount});
  }

  static Future<List<Map<String, dynamic>>> getDebtors() async {
    final db = await database;

    return await db.query('debtors');
  }
}
