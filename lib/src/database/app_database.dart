import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  static final AppDatabase instance = AppDatabase._init();
  static Database? _database;

  AppDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('climapp.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 2,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cached_cities (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        state TEXT NOT NULL,
        temp REAL,
        description TEXT,
        condition_slug TEXT,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_cached_cities_name ON cached_cities(name)
    ''');

    await _createForecastsTable(db);
  }

  // Tabela com a previsão dos próximos dias de cada cidade (1 cidade : N dias)
  Future<void> _createForecastsTable(Database db) async {
    await db.execute('''
      CREATE TABLE cached_forecasts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        city_name TEXT NOT NULL,
        date TEXT NOT NULL,
        weekday TEXT NOT NULL,
        max INTEGER NOT NULL,
        min INTEGER NOT NULL,
        humidity INTEGER,
        cloudiness REAL,
        rain REAL,
        rain_probability INTEGER,
        wind_speedy TEXT,
        sunrise TEXT,
        sunset TEXT,
        moon_phase TEXT,
        description TEXT,
        condition TEXT,
        FOREIGN KEY (city_name) REFERENCES cached_cities(name) ON DELETE CASCADE,
        UNIQUE (city_name, date)
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_cached_forecasts_city ON cached_forecasts(city_name)
    ''');
  }

  // Migração da v1 para a v2: nova coluna na cidade e nova tabela de previsões
  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE cached_cities ADD COLUMN condition_slug TEXT',
      );
      await _createForecastsTable(db);
    }
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}
