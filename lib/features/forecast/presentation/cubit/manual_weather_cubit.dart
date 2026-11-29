import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/manual_weather_block.dart';
import '../../domain/repositories/forecast_repository.dart';
import 'manual_weather_state.dart';

class ManualWeatherCubit extends Cubit<ManualWeatherState> {
  ManualWeatherCubit({
    required ForecastRepository repository,
    required Site site,
  })  : _repository = repository,
        _site = site,
        super(const ManualWeatherState());

  final ForecastRepository _repository;
  final Site _site;

  void addBlock(ManualWeatherBlock block) {
    emit(
      state.copyWith(blocks: [...state.blocks, block], clearError: true),
    );
  }

  void removeBlock(int index) {
    if (index < 0 || index >= state.blocks.length) return;
    final blocks = [...state.blocks]..removeAt(index);
    emit(state.copyWith(blocks: blocks, clearError: true));
  }

  Future<void> save() async {
    if (state.isSaving) return;
    if (state.blocks.isEmpty) {
      emit(
        state.copyWith(errorMessage: 'Add at least one block of weather values.'),
      );
      return;
    }
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      final hours = [for (final block in state.blocks) ...block.toHours()];
      await _repository.saveManualHours(site: _site, hours: hours);
      if (isClosed) return;
      emit(state.copyWith(isSaving: false, saved: true));
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(state.copyWith(isSaving: false, errorMessage: failure.message));
    }
  }
}
