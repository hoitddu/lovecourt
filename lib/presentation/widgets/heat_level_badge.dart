import 'package:flutter/material.dart';
import 'package:love_court/core/constants/app_strings_ko.dart';
import 'package:love_court/core/enums/heat_level.dart';
import 'package:love_court/core/theme/app_theme.dart';

/// Displays the heat level as a colored badge with label.
class HeatLevelBadge extends StatelessWidget {
  const HeatLevelBadge({super.key, required this.heatLevel});

  final HeatLevel heatLevel;

  String _getLocalizedLabel(HeatLevel level) {
    switch (level) {
      case HeatLevel.green:
        return AppStringsKo.verdictHeatLabelGreen;
      case HeatLevel.yellow:
        return AppStringsKo.verdictHeatLabelYellow;
      case HeatLevel.orange:
        return AppStringsKo.verdictHeatLabelOrange;
      case HeatLevel.red:
        return AppStringsKo.verdictHeatLabelRed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.heatLevelColor(heatLevel);
    final theme = Theme.of(context);
    final label = _getLocalizedLabel(heatLevel);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            heatLevel.isRedMode ? Icons.warning_rounded : Icons.thermostat,
            color: color,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
