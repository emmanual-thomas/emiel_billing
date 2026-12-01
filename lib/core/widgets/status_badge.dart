import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  factory StatusBadge.invoiceStatus(String status) {
    switch (status.toLowerCase()) {
      case 'generated':
        return const StatusBadge(
          label: 'Generated',
          color: AppTheme.statusSuccess,
        );
      case 'cancelled':
        return const StatusBadge(
          label: 'Cancelled',
          color: AppTheme.statusError,
        );
      default:
        return const StatusBadge(
          label: 'Draft',
          color: AppTheme.statusWarning,
        );
    }
  }

  factory StatusBadge.activeStatus(bool isActive) {
    return isActive
        ? const StatusBadge(label: 'Active', color: AppTheme.statusSuccess)
        : const StatusBadge(label: 'Inactive', color: AppTheme.lightTextSecondary);
  }

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
