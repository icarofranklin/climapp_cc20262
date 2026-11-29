import 'dart:async';
import 'dart:io';

import 'package:climapp_cc20262/src/models/city_local_entity.dart';
import 'package:climapp_cc20262/src/models/forecast_local_entity.dart';
import 'package:climapp_cc20262/src/models/forecast_model.dart';
import 'package:climapp_cc20262/src/models/weather_forecast_model.dart';
import 'package:climapp_cc20262/src/services/device_info_service.dart';
import 'package:climapp_cc20262/src/services/weather_service.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:climapp_cc20262/src/database/city_local_repository.dart';

class ListCityController extends ChangeNotifier {
  ListCityController({
    required this.deviceInfoService,
    required this.weatherService,
    required this.localRepository,
  });

  final WeatherService weatherService;
  final DeviceInfoService deviceInfoService;

  final CityLocalRepository localRepository;
  // Flag opcional para a UI saber se está exibindo dados em cache/offline
  bool isOfflineMode = false;
  String _deviceCountry = '';
  String get deviceCountry => _deviceCountry;
  List<WeatherForecastModel> allCities = [];
  List<WeatherForecastModel> filteredCities = [];
  bool isLoading = true;
  String errorMessage = '';
  bool hasConnectionError = false;

  final listCitySearch = [
    'Aracaju,SE',
    'Itabaiana,SE',
    'Salvador,BA',
    'Curitiba,PR',
  ];

  Future<void> loadCities() async {
    isLoading = true;
    errorMessage = '';
    hasConnectionError = false;
    isOfflineMode = false;
    notifyListeners();

    _deviceCountry = await deviceInfoService.getDeviceCountry();

    try {
      // 1. Fluxo Online: Requisição à API remota
      allCities = await weatherService.getWeatherForecast(listCitySearch);
      filteredCities = List.from(allCities);
      // Após o sucesso do download, salvamos os dados localmente no SQLite
      final entities = allCities
          .map(
            (item) => CityLocalEntity(
              name: item.cityName,
              state: item.city.contains(',')
                  ? item.city.split(',').last.trim()
                  : '',
              temp: item.temp.toDouble(),
              description: item.description,
              conditionSlug: item.conditionSlug,
              updatedAt: DateTime.now().toIso8601String(),
            ),
          )
          .toList();

      await localRepository.saveAllCities(entities);

      // Salva também a previsão dos próximos dias de cada cidade
      for (final item in allCities) {
        await localRepository.saveForecasts(
          item.cityName,
          item.forecast
              .map(
                (day) => ForecastLocalEntity(
                  cityName: item.cityName,
                  date: day.date,
                  weekday: day.weekday,
                  max: day.max,
                  min: day.min,
                  humidity: day.humidity,
                  cloudiness: day.cloudiness,
                  rain: day.rain,
                  rainProbability: day.rainProbability,
                  windSpeedy: day.windSpeedy,
                  sunrise: day.sunrise,
                  sunset: day.sunset,
                  moonPhase: day.moonPhase,
                  description: day.description,
                  condition: day.condition,
                ),
              )
              .toList(),
        );
      }
    } on SocketException catch (_) {
      await _fallbackToCache();
    } on http.ClientException catch (_) {
      await _fallbackToCache();
    } on TimeoutException catch (e) {
      errorMessage = e.message ?? 'Tempo de resposta esgotado';
      await _fallbackToCache();
    } on HttpException catch (e) {
      errorMessage = e.message;
      await _fallbackToCache();
    } catch (e) {
      // Resposta inválida: usa cache ou mostra a tela de tentar novamente.
      debugPrint(e.toString());
      await _fallbackToCache();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// Sem cache: mostra a tela de nova tentativa. Com cache: exibe offline.
  Future<void> _fallbackToCache() async {
    await _tryLoadFromCache();
    if (!isOfflineMode) hasConnectionError = true;
  }

  /// Tenta resgatar as previsões persistidas localmente caso a conexão falhe
  Future<void> _tryLoadFromCache() async {
    final cachedData = await localRepository.getAllCities();

    if (cachedData.isNotEmpty) {
      // Converte as entidades persistidas do banco para a lista consumida pela UI
      final cities = <WeatherForecastModel>[];
      for (final cached in cachedData) {
        final forecasts = await localRepository.getForecastsByCity(cached.name);
        cities.add(
          WeatherForecastModel(
            cityName: cached.name,
            city: '${cached.name}, ${cached.state}',
            temp: cached.temp?.toInt() ?? 0,
            description: cached.description ?? 'Sem dados',
            // A data de hoje vem do primeiro dia da previsão salva
            date: forecasts.isNotEmpty ? forecasts.first.date : '',
            time: '',
            conditionCode: '',
            currently: '',
            imgId: '',
            humidity: 0,
            cloudiness: 0.0,
            rain: 0.0,
            windSpeedy: '',
            windDirection: 0,
            windCardinal: '',
            sunrise: '',
            sunset: '',
            moonPhase: '',
            conditionSlug: cached.conditionSlug ?? '',
            timezone: '',
            forecast: forecasts
                .map(
                  (day) => ForecastModel(
                    date: day.date,
                    weekday: day.weekday,
                    max: day.max,
                    min: day.min,
                    humidity: day.humidity,
                    cloudiness: day.cloudiness,
                    rain: day.rain,
                    rainProbability: day.rainProbability,
                    windSpeedy: day.windSpeedy,
                    sunrise: day.sunrise,
                    sunset: day.sunset,
                    moonPhase: day.moonPhase,
                    description: day.description,
                    condition: day.condition,
                  ),
                )
                .toList(),
          ),
        );
      }
      allCities = cities;

      filteredCities = List.from(allCities);
      isOfflineMode = true;
    }
  }

  void filterCities(String query) {
    if (query.isEmpty) {
      filteredCities = List.from(allCities);
    } else {
      filteredCities = allCities
          .where(
            (city) => city.cityName.toLowerCase().contains(query.toLowerCase()),
          )
          .toList();
    }
    notifyListeners();
  }
}
