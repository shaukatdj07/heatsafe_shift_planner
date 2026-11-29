import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/app_date_formats.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../shift_builder/domain/entities/plan_status.dart';
import '../../../sites/domain/entities/site.dart';
import '../../domain/entities/plan_filter.dart';
import '../cubit/saved_plans_cubit.dart';

enum _StatusChoice { all, draft, finalized }

class PlanFilterBar extends StatefulWidget {
  const PlanFilterBar({required this.filter, required this.sites, super.key});

  final PlanFilter filter;
  final List<Site> sites;

  @override
  State<PlanFilterBar> createState() => _PlanFilterBarState();
}

class _PlanFilterBarState extends State<PlanFilterBar> {
  static const String _allSites = '';

  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: widget.filter.query);
  }

  @override
  void didUpdateWidget(PlanFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.filter.query != _search.text) {
      _search.text = widget.filter.query;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<T?> _choose<T>(
    String title,
    List<(T, String)> options,
    T? current,
  ) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.7,
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xs,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(title, style: Theme.of(sheetContext).textTheme.headlineMedium),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                children: [
                  for (final option in options)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                      title: Text(
                        option.$2,
                        style: Theme.of(sheetContext).textTheme.bodyLarge?.copyWith(
                              fontWeight:
                                  option.$1 == current ? FontWeight.w700 : FontWeight.w400,
                            ),
                      ),
                      trailing: option.$1 == current
                          ? const Icon(Icons.check_circle, color: AppColors.primary)
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(option.$1),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickSite() async {
    final cubit = context.read<SavedPlansCubit>();
    final picked = await _choose<String>(
      'Filter by site',
      [
        (_allSites, 'All sites'),
        for (final site in widget.sites) (site.id, site.name),
      ],
      widget.filter.siteId ?? _allSites,
    );
    if (picked == null) return;
    cubit.setSite(picked == _allSites ? null : picked);
  }

  Future<void> _pickStatus() async {
    final cubit = context.read<SavedPlansCubit>();
    final current = switch (widget.filter.status) {
      null => _StatusChoice.all,
      PlanStatus.draft => _StatusChoice.draft,
      PlanStatus.finalized => _StatusChoice.finalized,
    };
    final picked = await _choose<_StatusChoice>(
      'Filter by status',
      const [
        (_StatusChoice.all, 'All statuses'),
        (_StatusChoice.draft, 'Draft'),
        (_StatusChoice.finalized, 'Final'),
      ],
      current,
    );
    if (picked == null) return;
    cubit.setStatus(
      switch (picked) {
        _StatusChoice.all => null,
        _StatusChoice.draft => PlanStatus.draft,
        _StatusChoice.finalized => PlanStatus.finalized,
      },
    );
  }

  Future<void> _pickDates() async {
    final cubit = context.read<SavedPlansCubit>();
    final from = widget.filter.from;
    final to = widget.filter.to;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange:
          from != null && to != null ? DateTimeRange(start: from, end: to) : null,
      helpText: 'Filter by date range',
    );
    if (range == null) return;
    cubit.setDateRange(range.start, range.end);
  }

  String get _siteLabel {
    final siteId = widget.filter.siteId;
    if (siteId == null) return 'Site';
    for (final site in widget.sites) {
      if (site.id == siteId) return site.name;
    }
    return 'Unknown site';
  }

  String get _statusLabel => widget.filter.status?.label ?? 'Status';

  String get _dateLabel {
    final from = widget.filter.from;
    final to = widget.filter.to;
    if (from == null || to == null) return 'Dates';
    return '${AppDateFormats.date(from)} to ${AppDateFormats.date(to)}';
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SavedPlansCubit>();
    final filter = widget.filter;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppTextField(
            controller: _search,
            label: 'Search by plan, site or date',
            prefixIcon: Icons.search,
            textInputAction: TextInputAction.search,
            onChanged: cubit.setQuery,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _FilterButton(
                icon: Icons.place_outlined,
                label: _siteLabel,
                selected: filter.siteId != null,
                onPressed: _pickSite,
              ),
              _FilterButton(
                icon: Icons.flag_outlined,
                label: _statusLabel,
                selected: filter.status != null,
                onPressed: _pickStatus,
              ),
              _FilterButton(
                icon: Icons.date_range_outlined,
                label: _dateLabel,
                selected: filter.hasDateRange,
                onPressed: _pickDates,
              ),
              if (filter.isActive)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: cubit.clearFilters,
                  child: const Text('Clear filters'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.base,
      curve: AppMotion.standard,
      decoration: BoxDecoration(
        color: selected ? AppColors.primarySoft : Colors.transparent,
        borderRadius: AppRadius.medium,
      ),
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.borderStrong,
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
