import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/notice_banner.dart';
import '../../../../core/widgets/section_header.dart';
import '../../domain/entities/place_result.dart';
import '../cubit/place_search_cubit.dart';
import '../cubit/place_search_state.dart';

class PlaceSearchSection extends StatefulWidget {
  const PlaceSearchSection({required this.onSelected, super.key});

  final ValueChanged<PlaceResult> onSelected;

  @override
  State<PlaceSearchSection> createState() => _PlaceSearchSectionState();
}

class _PlaceSearchSectionState extends State<PlaceSearchSection> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _search() => context.read<PlaceSearchCubit>().search(_query.text);

  void _select(PlaceResult place) {
    widget.onSelected(place);
    context.read<PlaceSearchCubit>().clear();
    _query.clear();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'Search for a place'),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: AppTextField(
                controller: _query,
                label: 'City or place name',
                prefixIcon: Icons.search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: _search,
                child: const Text('Search'),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: AppMotion.base,
          curve: AppMotion.standard,
          alignment: Alignment.topCenter,
          child: BlocBuilder<PlaceSearchCubit, PlaceSearchState>(
            builder: (context, state) {
              switch (state.status) {
                case PlaceSearchStatus.idle:
                  return const SizedBox(width: double.infinity);
                case PlaceSearchStatus.loading:
                  return const Padding(
                    padding: EdgeInsets.all(AppSpacing.md),
                    child: Center(child: CircularProgressIndicator()),
                  );
                case PlaceSearchStatus.failed:
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: ErrorBanner(message: state.message ?? 'Search failed.'),
                  );
                case PlaceSearchStatus.loaded:
                  if (state.results.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.only(top: AppSpacing.sm),
                      child: NoticeBanner(
                        icon: Icons.search_off,
                        message:
                            'No places found. Check the spelling or enter coordinates manually.',
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final place in state.results)
                          _PlaceTile(place: place, onTap: () => _select(place)),
                        Text(
                          'Place search by Open-Meteo.com',
                          style: textTheme.bodySmall
                              ?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  );
              }
            },
          ),
        ),
      ],
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({required this.place, required this.onTap});

  final PlaceResult place;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        onTap: onTap,
        child: Row(
          children: [
            const Icon(Icons.place_outlined, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(place.label, style: textTheme.titleMedium),
                  Text(
                    '${place.latitude.toStringAsFixed(4)}, ${place.longitude.toStringAsFixed(4)}',
                    style: textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.north_west, size: 18, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
