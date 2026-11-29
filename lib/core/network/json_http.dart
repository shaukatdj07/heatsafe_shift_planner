import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../errors/failures.dart';

Future<Map<String, dynamic>> getJson(
  http.Client client,
  Uri uri, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  try {
    final response = await client.get(uri).timeout(timeout);
    if (response.statusCode == 429) {
      throw const ServerFailure(
        'The weather service is busy. Try again in a few minutes.',
      );
    }
    if (response.statusCode != 200) {
      throw ServerFailure(
        'The weather service returned an error (${response.statusCode}).',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      throw const ServerFailure(
        'The weather service returned an unexpected response.',
      );
    }
    return decoded;
  } on TimeoutException {
    throw const NetworkFailure('The weather service took too long to respond.');
  } on SocketException {
    throw const NetworkFailure();
  } on http.ClientException {
    throw const NetworkFailure();
  } on FormatException {
    throw const ServerFailure(
      'The weather service returned an unreadable response.',
    );
  }
}
