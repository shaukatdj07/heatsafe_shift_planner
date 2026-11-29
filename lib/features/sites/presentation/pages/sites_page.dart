import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/reveal.dart';
import '../../domain/entities/site.dart';
import '../cubit/site_cubit.dart';
import '../cubit/site_state.dart';
import '../widgets/site_tile.dart';
import '../site_navigation.dart';

class SitesPage extends StatelessWidget {
  const SitesPage({super.key});

  Future<void> _confirmDelete(BuildContext context, Site site) async {
    final cubit = context.read<SiteCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete site?',
      message: 'Delete "${site.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (confirmed) await cubit.deleteSite(site.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SiteCubit, SiteState>(
      listenWhen: (previous, current) =>
          current.notice != null && previous.notice != current.notice,
      listener: (context, state) {
        final message = state.notice;
        if (message == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        context.read<SiteCubit>().consumeNotice();
      },
      builder: (context, state) {
        switch (state.status) {
          case SiteLoadStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case SiteLoadStatus.failed:
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Sites could not be loaded',
              message: state.errorMessage ?? 'Try again.',
              action: FilledButton(
                onPressed: () => context.read<SiteCubit>().load(),
                child: const Text('Retry'),
              ),
            );
          case SiteLoadStatus.loaded:
            return _buildLoaded(context, state);
        }
      },
    );
  }

  Widget _buildLoaded(BuildContext context, SiteState state) {
    if (state.sites.isEmpty) {
      return Column(
        children: [
          if (state.errorMessage != null) _banner(context, state.errorMessage!),
          Expanded(
            child: EmptyState(
              icon: Icons.place_outlined,
              title: 'No sites yet',
              message: 'Add an outdoor work site to plan shifts around its forecast.',
              action: FilledButton(
                onPressed: () => SiteNavigation.add(context),
                child: const Text('Add site'),
              ),
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        Column(
          children: [
            if (state.errorMessage != null) _banner(context, state.errorMessage!),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  104,
                ),
                itemCount: state.sites.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm + 4),
                itemBuilder: (context, index) {
                  final site = state.sites[index];
                  return Reveal(
                    delay: Duration(milliseconds: 40 * (index > 6 ? 6 : index)),
                    offset: 10,
                    child: SiteTile(
                      site: site,
                      onTap: () => SiteNavigation.openForecast(context, site),
                      onEdit: () => SiteNavigation.edit(context, site),
                      onDelete: () => _confirmDelete(context, site),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        Positioned(
          right: AppSpacing.md,
          bottom: AppSpacing.md,
          child: FloatingActionButton.extended(
            heroTag: null,
            onPressed: () => SiteNavigation.add(context),
            icon: const Icon(Icons.add),
            label: const Text('Add site'),
          ),
        ),
      ],
    );
  }

  Widget _banner(BuildContext context, String message) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: ErrorBanner(
        message: message,
        actionLabel: 'Retry sync',
        onAction: () => context.read<SiteCubit>().sync(),
      ),
    );
  }
}
