import 'package:http/http.dart' as http;

import '../../../../core/network/json_http.dart';
import '../../domain/entities/place_result.dart';
import '../../domain/repositories/place_search_repository.dart';

class PlaceSearchRepositoryImpl implements PlaceSearchRepository {
  PlaceSearchRepositoryImpl(this._client);

  final http.Client _client;

  @override
  Future<List<PlaceResult>> search(String query) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query.trim(),
      'count': '8',
      'language': 'en',
      'format': 'json',
    });
    final json = await getJson(_client, uri);
    return parse(json);
  }

  static List<PlaceResult> parse(Map<String, dynamic> json) {
    final results = json['results'];
    if (results is! List) return const [];
    final places = <PlaceResult>[];
    for (final item in results) {
      if (item is! Map<String, dynamic>) continue;
      final name = item['name'];
      final latitude = item['latitude'];
      final longitude = item['longitude'];
      if (name is! String || latitude is! num || longitude is! num) continue;
      places.add(
        PlaceResult(
          name: name,
          region: item['admin1'] as String?,
          country: item['country'] as String?,
          latitude: latitude.toDouble(),
          longitude: longitude.toDouble(),
          timezone: item['timezone'] as String?,
        ),
      );
    }
    return places;
  }
}
