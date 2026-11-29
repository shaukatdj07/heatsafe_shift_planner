import 'package:flutter/material.dart';

import '../../../../core/widgets/status_pill.dart';
import '../../domain/entities/risk_level.dart';

class RiskBadge extends StatelessWidget {
  const RiskBadge({required this.level, super.key});

  final RiskLevel level;

  @override
  Widget build(BuildContext context) {
    switch (level) {
      case RiskLevel.normal:
        return StatusPill(
          label: level.label,
          tone: PillTone.normal,
          icon: Icons.check_circle_outline,
        );
      case RiskLevel.caution:
        return StatusPill(
          label: level.label,
          tone: PillTone.caution,
          icon: Icons.warning_amber_outlined,
        );
      case RiskLevel.highCaution:
        return StatusPill(
          label: level.label,
          tone: PillTone.high,
          icon: Icons.error_outline,
        );
    }
  }
}
