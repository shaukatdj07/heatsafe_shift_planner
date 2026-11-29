import 'package:equatable/equatable.dart';

import '../../domain/entities/manual_weather_block.dart';

class ManualWeatherState extends Equatable {
  const ManualWeatherState({
    this.blocks = const [],
    this.isSaving = false,
    this.saved = false,
    this.errorMessage,
  });

  final List<ManualWeatherBlock> blocks;
  final bool isSaving;
  final bool saved;
  final String? errorMessage;

  ManualWeatherState copyWith({
    List<ManualWeatherBlock>? blocks,
    bool? isSaving,
    bool? saved,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ManualWeatherState(
      blocks: blocks ?? this.blocks,
      isSaving: isSaving ?? this.isSaving,
      saved: saved ?? this.saved,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [blocks, isSaving, saved, errorMessage];
}
