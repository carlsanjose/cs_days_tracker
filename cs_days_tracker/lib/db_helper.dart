import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

// --- DATA MODEL ---
class Team {
  int? id;
  String name;
  int traditionalPoints;
  int boardPoints;
  int tcgPoints;

  Team({
    this.id, 
    required this.name, 
    this.traditionalPoints = 0, 
    this.boardPoints = 0, 
    this.tcgPoints = 0
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'traditionalPoints': traditionalPoints,
      'boardPoints': boardPoints,
      'tcgPoints': tcgPoints,
    };
  }

  factory Team.fromMap(Map<String, dynamic> map) {
    return Team(
      id: map['id'],
      name: map['name'],
      traditionalPoints: map['traditionalPoints'],
      boardPoints: map['boardPoints'],
      tcgPoints: map['tcgPoints'],
    );
  }
}

// --- DATABASE HELPER ---
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('cs_days.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE teams (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        traditionalPoints INTEGER NOT NULL,
        boardPoints INTEGER NOT NULL,
        tcgPoints INTEGER NOT NULL
      )
    ''');
  }

  // CREATE
  Future<int> createTeam(Team team) async {
    final db = await instance.database;
    return await db.insert('teams', team.toMap());
  }

  // READ
  Future<List<Team>> readAllTeams() async {
    final db = await instance.database;
    final result = await db.query('teams', orderBy: 'name ASC');
    return result.map((map) => Team.fromMap(map)).toList();
  }

  // UPDATE
  Future<int> updateTeam(Team team) async {
    final db = await instance.database;
    return db.update(
      'teams',
      team.toMap(),
      where: 'id = ?',
      whereArgs: [team.id],
    );
  }

  // DELETE
  Future<int> deleteTeam(int id) async {
    final db = await instance.database;
    return await db.delete(
      'teams',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}