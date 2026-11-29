import 'package:equatable/equatable.dart';

class PlaceResult extends Equatable {
  const PlaceResult({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.region,
    this.country,
    this.timezone,
  });

  final String name;
  final String? region;
  final String? country;
  final double latitude;
  final double longitude;
  final String? timezone;

  String get label {
    final parts = [name, region, country]
        .whereType<String>()
        .where((part) => part.isNotEmpty)
        .toList();
    return parts.join(', ');
  }

  @override
  List<Object?> get props => [name, region, country, latitude, longitude, timezone];
}
