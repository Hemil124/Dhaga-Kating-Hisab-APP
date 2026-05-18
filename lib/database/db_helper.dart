import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DBHelper {
  static final DBHelper instance = DBHelper._init();
  static Database? _database;

  DBHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('dhaga.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
    );
  }

  Future _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE work_table ADD COLUMN rate REAL');
      await db.execute('ALTER TABLE work_table ADD COLUMN note TEXT');
    }
  }

  Future _createDB(Database db, int version) async {
    // Workers Table
    await db.execute('''
      CREATE TABLE workers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT,
        phone TEXT,
        address TEXT
      )
    ''');

    // Entries Table
    await db.execute('''
      CREATE TABLE entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER,
        pieces INTEGER,
        rate REAL,
        amount REAL,
        date TEXT,
        note TEXT,
        FOREIGN KEY (worker_id) REFERENCES workers(id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE work_table (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        worker_id INTEGER,
        given_pieces INTEGER,
        completed_pieces INTEGER,
        given_date TEXT,
        return_date TEXT,
        estimated_date TEXT,
        status TEXT,
        rate REAL,
        note TEXT
      )
    ''');
  }

  // ================= WORKER CRUD =================

  Future<int> insertWorker(Map<String, dynamic> data) async {
    final db = await instance.database;
    return await db.insert('workers', data);
  }

  Future<List<Map<String, dynamic>>> getWorkers() async {
    final db = await instance.database;
    return await db.query('workers');
  }

  Future<int> updateWorker(int id, Map<String, dynamic> data) async {
    final db = await instance.database;
    return await db.update(
      'workers',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteWorker(int id) async {
    final db = await instance.database;
    return await db.delete(
      'workers',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ================= ENTRY CRUD =================

  Future<int> insertEntry(Map<String, dynamic> data) async {
    final db = await instance.database;
    return await db.insert('entries', data);
  }

  Future<List<Map<String, dynamic>>> getEntries(int workerId) async {
    final db = await instance.database;
    return await db.query(
      'entries',
      where: 'worker_id = ?',
      whereArgs: [workerId],
      orderBy: 'date DESC',
    );
  }

  Future<int> updateEntry(int id, Map<String, dynamic> data) async {
    final db = await instance.database;
    return await db.update(
      'entries',
      data,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteEntry(int id) async {
    final db = await instance.database;
    return await db.delete(
      'entries',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ================= WORK CRUD =================
  Future<int> insertWork(Map<String, dynamic> data) async {
    final db = await database;
    return await db.insert("work_table", data);
  }

  Future<List<Map<String, dynamic>>> getPendingWork(int workerId) async {
    final db = await database;
    return await db.query(
      "work_table",
      where: "worker_id = ? AND status = ?",
      whereArgs: [workerId, "pending"],
      orderBy: "datetime(estimated_date) ASC",
    );
  }

  Future<List<Map<String, dynamic>>> getCompletedWork(int workerId) async {
    final db = await database;
    return await db.query(
      "work_table",
      where: "worker_id = ? AND status = ?",
      whereArgs: [workerId, "completed"],
    );
  }

  Future<int> updateWork(int id, Map<String, dynamic> data) async {
    final db = await database;
    return await db.update(
      "work_table",
      data,
      where: "id = ?",
      whereArgs: [id],
    );
  }

  // ================= REPORT =================

  Future<Map<String, dynamic>> getMonthlyReport(String month) async {
    final db = await instance.database;

    final result = await db.rawQuery('''
    SELECT 
      SUM(pieces) as totalPieces, 
      SUM(amount) as totalAmount
    FROM entries
    WHERE strftime('%m', date) = ?
  ''', [month]);

    return result.first;
  }

  Future<List<Map<String, dynamic>>> getFilteredEntries(
      int workerId, String month, String year) async {
    final db = await instance.database;

    return await db.rawQuery('''
    SELECT * FROM entries
    WHERE worker_id = ?
    AND strftime('%m', date) = ?
    AND strftime('%Y', date) = ?
    ORDER BY date DESC
  ''', [workerId, month, year]);
  }

  // ================= TOTAL AMOUNT =================

  Future<double> getCurrentMonthTotal() async {
    final db = await instance.database;

    String currentMonth =
    DateTime.now().month.toString().padLeft(2, '0');

    final result = await db.rawQuery('''
    SELECT SUM(amount) as total 
    FROM entries 
    WHERE strftime('%m', date) = ?
  ''', [currentMonth]);

    double total = result.first['total'] == null
        ? 0
        : result.first['total'] as double;

    return total;
  }
}