import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/repositories/place_search_repository.dart';
import 'place_search_state.dart';

class PlaceSearchCubit extends Cubit<PlaceSearchState> {
  PlaceSearchCubit(this._repository) : super(const PlaceSearchState());

  static const int minQueryLength = 2;

  final PlaceSearchRepository _repository;

  Future<void> search(String query) async {
    final text = query.trim();
    if (state.status == PlaceSearchStatus.loading) return;
    if (text.length < minQueryLength) {
      emit(
        const PlaceSearchState(
          status: PlaceSearchStatus.failed,
          message: 'Enter at least 2 characters to search.',
        ),
      );
      return;
    }
    emit(const PlaceSearchState(status: PlaceSearchStatus.loading));
    try {
      final results = await _repository.search(text);
      if (isClosed) return;
      emit(PlaceSearchState(status: PlaceSearchStatus.loaded, results: results));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        PlaceSearchState(
          status: PlaceSearchStatus.failed,
          message: failure.message,
        ),
      );
    }
  }

  void clear() => emit(const PlaceSearchState());
}
