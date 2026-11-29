import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_state.dart';
import '../../../../core/widgets/error_banner.dart';
import '../../../../core/widgets/reveal.dart';
import '../../../actual_conditions/presentation/cubit/actual_conditions_args.dart';
import '../../../actual_conditions/presentation/pages/actual_conditions_page.dart';
import '../../../pdf_export/presentation/cubit/daily_brief_args.dart';
import '../../../pdf_export/presentation/pages/daily_brief_page.dart';
import '../../../shift_builder/domain/entities/plan_status.dart';
import '../../../shift_builder/domain/entities/shift_plan.dart';
import '../../../shift_builder/presentation/cubit/shift_builder_args.dart';
import '../../../shift_builder/presentation/pages/shift_builder_page.dart';
import '../../../sites/domain/entities/site.dart';
import '../../../sites/presentation/cubit/site_cubit.dart';
import '../../../sites/presentation/pages/site_picker_page.dart';
import '../../domain/entities/plan_group.dart';
import '../../domain/plan_browser.dart';
import '../cubit/saved_plans_cubit.dart';
import '../cubit/saved_plans_state.dart';
import '../widgets/plan_action.dart';
import '../widgets/plan_filter_bar.dart';
import '../widgets/plan_group_header.dart';
import '../widgets/plan_tile.dart';

class SavedPlansPage extends StatelessWidget {
  const SavedPlansPage({super.key});

  void _newPlan(BuildContext context) {
    Navigator.of(context).push(SitePickerPage.route(context));
  }

  Future<void> _openPlan(
    BuildContext context,
    ShiftPlan plan,
    Site? site,
  ) async {
    if (site == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('The site for this plan was deleted.')),
      );
      return;
    }
    final cubit = context.read<SavedPlansCubit>();
    var target = plan;
    if (plan.status == PlanStatus.finalized) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Reopen this plan?',
        message: 'This plan is final. Reopen it as a draft to edit it.',
        confirmLabel: 'Reopen',
        destructive: false,
      );
      if (!confirmed || !context.mounted) return;
      final reopened = await cubit.reopen(plan);
      if (reopened == null || !context.mounted) return;
      target = reopened;
    }
    await Navigator.of(context).push(
      ShiftBuilderPage.route(context, ShiftBuilderArgs(site: site, plan: target)),
    );
  }

  Future<void> _duplicate(BuildContext context, ShiftPlan plan) async {
    final cubit = context.read<SavedPlansCubit>();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(plan.date.year, plan.date.month, plan.date.day + 1),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: 'Duplicate to date',
    );
    if (picked == null || !context.mounted) return;
    final conflict = await cubit.hasConflict(plan, picked);
    if (conflict == null || !context.mounted) return;
    if (conflict) {
      final confirmed = await showConfirmDialog(
        context,
        title: 'Create another plan?',
        message:
            'A plan already exists for this site, date and shift time. Create the copy anyway?',
        confirmLabel: 'Duplicate',
        destructive: false,
      );
      if (!confirmed) return;
    }
    await cubit.duplicate(plan, picked);
  }

  Future<void> _delete(BuildContext context, ShiftPlan plan) async {
    final cubit = context.read<SavedPlansCubit>();
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete plan?',
      message:
          'Plan "${plan.name}" with its tasks and break plan will be removed from this device and your account.',
      confirmLabel: 'Delete',
    );
    if (!confirmed) return;
    await cubit.delete(plan);
  }

  Future<void> _handleAction(
    BuildContext context,
    PlanAction action,
    ShiftPlan plan,
    Site? site,
  ) {
    final cubit = context.read<SavedPlansCubit>();
    switch (action) {
      case PlanAction.open:
        return _openPlan(context, plan, site);
      case PlanAction.duplicate:
        return _duplicate(context, plan);
      case PlanAction.actuals:
        return Navigator.of(context).push(
          ActualConditionsPage.route(
            context,
            ActualConditionsArgs(plan: plan, siteName: site?.name),
          ),
        );
      case PlanAction.export:
        return Navigator.of(context).push(
          DailyBriefPage.route(
            context,
            DailyBriefArgs(plan: plan, siteName: site?.name),
          ),
        );
      case PlanAction.finalize:
        return cubit.finalize(plan);
      case PlanAction.reopen:
        return cubit.reopen(plan);
      case PlanAction.delete:
        return _delete(context, plan);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SavedPlansCubit, SavedPlansState>(
      listenWhen: (previous, current) =>
          (current.notice != null && previous.notice != current.notice) ||
          (current.actionError != null &&
              previous.actionError != current.actionError),
      listener: (context, state) {
        final message = state.actionError ?? state.notice;
        if (message == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
        context.read<SavedPlansCubit>().consumeMessages();
      },
      builder: (context, state) {
        switch (state.status) {
          case SavedPlansStatus.loading:
            return const Center(child: CircularProgressIndicator());
          case SavedPlansStatus.failed:
            return EmptyState(
              icon: Icons.error_outline,
              title: 'Plans could not be loaded',
              message: state.errorMessage ?? 'Try again.',
              action: FilledButton(
                onPressed: () => context.read<SavedPlansCubit>().load(),
                child: const Text('Retry'),
              ),
            );
          case SavedPlansStatus.loaded:
            return _buildLoaded(context, state);
        }
      },
    );
  }

  Widget _buildLoaded(BuildContext context, SavedPlansState state) {
    if (state.plans.isEmpty) {
      return EmptyState(
        icon: Icons.event_note_outlined,
        title: 'No plans yet',
        message: 'Create your first plan to turn a forecast into a shift schedule.',
        action: FilledButton(
          onPressed: () => _newPlan(context),
          child: const Text('New plan'),
        ),
      );
    }

    final sites = context.watch<SiteCubit>().state.sites;
    final sitesById = {for (final site in sites) site.id: site};
    final groups = PlanBrowser.group(
      plans: state.plans,
      filter: state.filter,
      siteNames: {for (final site in sites) site.id: site.name},
      dateLabel: AppDateFormats.date,
    );

    return Stack(
      children: [
        Column(
          children: [
            if (state.isSyncing) const LinearProgressIndicator(),
            PlanFilterBar(filter: state.filter, sites: sites),
            if (state.syncError != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                child: ErrorBanner(
                  message: state.syncError!,
                  actionLabel: 'Retry sync',
                  onAction: () => context.read<SavedPlansCubit>().sync(),
                ),
              ),
            Expanded(
              child: groups.isEmpty
                  ? EmptyState(
                      icon: Icons.search_off,
                      title: 'No matching plans',
                      message: 'Try a different search or clear the filters.',
                      action: OutlinedButton(
                        onPressed: () =>
                            context.read<SavedPlansCubit>().clearFilters(),
                        child: const Text('Clear filters'),
                      ),
                    )
                  : _PlanList(
                      groups: groups,
                      sitesById: sitesById,
                      onAction: (action, plan, site) =>
                          _handleAction(context, action, plan, site),
                    ),
            ),
          ],
        ),
        Positioned(
          right: AppSpacing.md,
          bottom: AppSpacing.md,
          child: FloatingActionButton.extended(
            heroTag: null,
            onPressed: () => _newPlan(context),
            icon: const Icon(Icons.add),
            label: const Text('New plan'),
          ),
        ),
      ],
    );
  }
}

class _Row {
  const _Row.header(this.group) : plan = null;

  const _Row.plan(this.group, ShiftPlan this.plan);

  final PlanGroup group;
  final ShiftPlan? plan;
}

class _PlanList extends StatelessWidget {
  const _PlanList({
    required this.groups,
    required this.sitesById,
    required this.onAction,
  });

  final List<PlanGroup> groups;
  final Map<String, Site> sitesById;
  final void Function(PlanAction action, ShiftPlan plan, Site? site) onAction;

  @override
  Widget build(BuildContext context) {
    final rows = [
      for (final group in groups) ...[
        _Row.header(group),
        for (final plan in group.plans) _Row.plan(group, plan),
      ],
    ];
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        96,
      ),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        final plan = row.plan;
        if (plan == null) return PlanGroupHeader(group: row.group);
        return Reveal(
          delay: Duration(milliseconds: 35 * (index > 6 ? 6 : index)),
          offset: 10,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm + 4),
            child: PlanTile(
              plan: plan,
              onAction: (action) => onAction(action, plan, sitesById[plan.siteId]),
            ),
          ),
        );
      },
    );
  }
}
