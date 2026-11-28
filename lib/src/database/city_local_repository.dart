import 'package:climapp_cc20262/src/models/city_local_entity.dart';
import 'package:climapp_cc20262/src/models/forecast_local_entity.dart';
import 'package:sqflite/sqflite.dart';

import 'app_database.dart';

class CityLocalRepository {
  final AppDatabase _dbProvider;

  CityLocalRepository({AppDatabase? dbProvider})
    : _dbProvider = dbProvider ?? AppDatabase.instance;

  // Inserção ou atualização em caso de conflito (Upsert)
  Future<void> saveCity(CityLocalEntity city) async {
    final db = await _dbProvider.database;
    await db.insert(
      'cached_cities',
      city.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // Batch insert para persistir listas com alto desempenho
  Future<void> saveAllCities(List<CityLocalEntity> cities) async {
    final db = await _dbProvider.database;
    final batch = db.batch();
    for (final city in cities) {
      batch.insert(
        'cached_cities',
        city.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // Busca todas as cidades salvas para renderização offline
  Future<List<CityLocalEntity>> getAllCities() async {
    final db = await _dbProvider.database;
    final result = await db.query('cached_cities', orderBy: 'name ASC');
    return result.map((map) => CityLocalEntity.fromMap(map)).toList();
  }

  // Substitui as previsões dos próximos dias de uma cidade
  Future<void> saveForecasts(
    String cityName,
    List<ForecastLocalEntity> forecasts,
  ) async {
    final db = await _dbProvider.database;
    final batch = db.batch();
    batch.delete(
      'cached_forecasts',
      where: 'city_name = ?',
      whereArgs: [cityName],
    );
    for (final forecast in forecasts) {
      batch.insert(
        'cached_forecasts',
        forecast.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // Busca as previsões dos próximos dias de uma cidade para uso offline
  Future<List<ForecastLocalEntity>> getForecastsByCity(String cityName) async {
    final db = await _dbProvider.database;
    final result = await db.query(
      'cached_forecasts',
      where: 'city_name = ?',
      whereArgs: [cityName],
      orderBy: 'id ASC',
    );
    return result.map((map) => ForecastLocalEntity.fromMap(map)).toList();
  }

  // Limpeza de cache antigo se necessário
  Future<int> clearCache() async {
    final db = await _dbProvider.database;
    await db.delete('cached_forecasts');
    return await db.delete('cached_cities');
  }
}
