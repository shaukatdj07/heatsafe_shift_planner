import 'package:flutter/material.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/sync_label.dart';
import '../../../../domain/entities/sync_status.dart';
import '../../domain/entities/site.dart';

enum _SiteAction { edit, delete }

class SiteTile extends StatelessWidget {
  const SiteTile({
    required this.site,
    required this.onTap,
    this.onEdit,
    this.onDelete,
    super.key,
  });

  final Site site;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  String get _coordinates =>
      '${site.latitude.toStringAsFixed(4)}, ${site.longitude.toStringAsFixed(4)}';

  bool get _hasMenu => onEdit != null || onDelete != null;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.place_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  site.name,
                  style: textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  _coordinates,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                if (site.syncStatus != SyncStatus.synced) ...[
                  const SizedBox(height: AppSpacing.sm),
                  SyncLabel(status: site.syncStatus),
                ],
              ],
            ),
          ),
          if (_hasMenu)
            PopupMenuButton<_SiteAction>(
              tooltip: 'Actions for ${site.name}',
              icon: const Icon(Icons.more_vert),
              onSelected: (action) {
                switch (action) {
                  case _SiteAction.edit:
                    onEdit?.call();
                  case _SiteAction.delete:
                    onDelete?.call();
                }
              },
              itemBuilder: (context) => [
                if (onEdit != null)
                  const PopupMenuItem<_SiteAction>(
                    value: _SiteAction.edit,
                    child: Text('Edit'),
                  ),
                if (onDelete != null)
                  const PopupMenuItem<_SiteAction>(
                    value: _SiteAction.delete,
                    child: Text('Delete'),
                  ),
              ],
            )
          else
            const Padding(
              padding: EdgeInsets.only(right: AppSpacing.sm),
              child: Icon(Icons.chevron_right, color: AppColors.textTertiary),
            ),
        ],
      ),
    );
  }
}
