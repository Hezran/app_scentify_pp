// import 'package:sqflite/sqflite.dart';
// import 'package:path/path.dart';

// class DatabaseHelper {
//   static final DatabaseHelper instance = DatabaseHelper._init();
//   static Database? _database;

//   DatabaseHelper._init();

//   Future<Database> get database async {
//     if (_database != null) return _database!;
//     _database = await _initDB('perfumes.db');
//     return _database!;
//   }

//   Future<Database> _initDB(String fileName) async {
//     final dbPath = await getDatabasesPath();
//     final path = join(dbPath, fileName);

//     return await openDatabase(
//       path,
//       version: 1,
//       onCreate: _createDB,
//     );
//   }

//   Future _createDB(Database db, int version) async {
//     await db.execute('''
//       CREATE TABLE perfumes (
//         id INTEGER PRIMARY KEY AUTOINCREMENT,
//         imgPath TEXT,
//         brand TEXT,
//         name TEXT
//       )
//     ''');
//   }

//   Future<List<Map<String, dynamic>>> getPerfumes() async {
//     final db = await instance.database;
//     return await db.query('perfumes');
//   }

//   Future<void> insertPerfume(Map<String, dynamic> perfume) async {
//     final db = await instance.database;
//     await db.insert('perfumes', perfume);
//   }
// }