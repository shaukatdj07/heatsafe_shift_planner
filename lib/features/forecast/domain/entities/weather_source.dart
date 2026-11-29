enum WeatherSource {
  openMeteo('Open-Meteo'),
  manual('Manual');

  const WeatherSource(this.label);

  final String label;

  static WeatherSource fromName(String name) {
    return WeatherSource.values.firstWhere(
      (source) => source.name == name,
      orElse: () => WeatherSource.openMeteo,
    );
  }
}
