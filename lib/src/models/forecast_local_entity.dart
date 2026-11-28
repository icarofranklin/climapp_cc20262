class ForecastLocalEntity {
  final int? id;
  final String cityName;
  final String date;
  final String weekday;
  final int max;
  final int min;
  final int humidity;
  final double cloudiness;
  final double rain;
  final int rainProbability;
  final String windSpeedy;
  final String sunrise;
  final String sunset;
  final String moonPhase;
  final String description;
  final String condition;

  ForecastLocalEntity({
    this.id,
    required this.cityName,
    required this.date,
    required this.weekday,
    required this.max,
    required this.min,
    required this.humidity,
    required this.cloudiness,
    required this.rain,
    required this.rainProbability,
    required this.windSpeedy,
    required this.sunrise,
    required this.sunset,
    required this.moonPhase,
    required this.description,
    required this.condition,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'city_name': cityName,
      'date': date,
      'weekday': weekday,
      'max': max,
      'min': min,
      'humidity': humidity,
      'cloudiness': cloudiness,
      'rain': rain,
      'rain_probability': rainProbability,
      'wind_speedy': windSpeedy,
      'sunrise': sunrise,
      'sunset': sunset,
      'moon_phase': moonPhase,
      'description': description,
      'condition': condition,
    };
  }

  factory ForecastLocalEntity.fromMap(Map<String, dynamic> map) {
    return ForecastLocalEntity(
      id: map['id'] as int?,
      cityName: map['city_name'] as String,
      date: map['date'] as String,
      weekday: map['weekday'] as String,
      max: map['max'] as int,
      min: map['min'] as int,
      humidity: (map['humidity'] as num?)?.toInt() ?? 0,
      cloudiness: (map['cloudiness'] as num?)?.toDouble() ?? 0.0,
      rain: (map['rain'] as num?)?.toDouble() ?? 0.0,
      rainProbability: (map['rain_probability'] as num?)?.toInt() ?? 0,
      windSpeedy: map['wind_speedy'] as String? ?? '',
      sunrise: map['sunrise'] as String? ?? '',
      sunset: map['sunset'] as String? ?? '',
      moonPhase: map['moon_phase'] as String? ?? '',
      description: map['description'] as String? ?? '',
      condition: map['condition'] as String? ?? '',
    );
  }
}
