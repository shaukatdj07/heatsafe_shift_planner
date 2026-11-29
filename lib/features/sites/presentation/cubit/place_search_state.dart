import 'package:equatable/equatable.dart';

import '../../domain/entities/place_result.dart';

enum PlaceSearchStatus { idle, loading, loaded, failed }

class PlaceSearchState extends Equatable {
  const PlaceSearchState({
    this.status = PlaceSearchStatus.idle,
    this.results = const [],
    this.message,
  });

  final PlaceSearchStatus status;
  final List<PlaceResult> results;
  final String? message;

  @override
  List<Object?> get props => [status, results, message];
}
