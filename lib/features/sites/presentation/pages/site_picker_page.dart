import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/reveal.dart';
import '../../../../core/widgets/section_header.dart';
import '../cubit/site_cubit.dart';
import '../cubit/site_state.dart';
import '../site_navigation.dart';
import '../widgets/site_tile.dart';

class SitePickerPage extends StatelessWidget {
  const SitePickerPage({super.key});

  static Route<void> route(BuildContext context) {
    final cubit = context.read<SiteCubit>();
    return MaterialPageRoute<void>(
      builder: (_) => BlocProvider<SiteCubit>.value(
        value: cubit,
        child: const SitePickerPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose a site')),
      body: SafeArea(
        child: BlocBuilder<SiteCubit, SiteState>(
          builder: (context, state) {
            if (state.status == SiteLoadStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == SiteLoadStatus.failed) {
              return EmptyState(
                icon: Icons.error_outline,
                title: 'Sites could not be loaded',
                message: state.errorMessage ?? 'Try again.',
                action: FilledButton(
                  onPressed: () => context.read<SiteCubit>().load(),
                  child: const Text('Retry'),
                ),
              );
            }
            if (state.sites.isEmpty) {
              return EmptyState(
                icon: Icons.place_outlined,
                title: 'No sites yet',
                message: 'Add the outdoor site this plan is for.',
                action: FilledButton(
                  onPressed: () => SiteNavigation.add(context),
                  child: const Text('Add new site'),
                ),
              );
            }
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                const SectionHeader(title: 'Where is this shift?'),
                for (var i = 0; i < state.sites.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
                    child: Reveal(
                      delay: Duration(milliseconds: 40 * (i > 6 ? 6 : i)),
                      offset: 10,
                      child: SiteTile(
                        site: state.sites[i],
                        onTap: () => SiteNavigation.openForecast(context, state.sites[i]),
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton.icon(
                  onPressed: () => SiteNavigation.add(context),
                  icon: const Icon(Icons.add),
                  label: const Text('Add new site'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
