import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/brand_logo.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_badge.dart';
import '../../providers/branding_provider.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/invoice_wizard_provider.dart';
import '../customers/customers_screen.dart';
import '../invoices/create_invoice/create_invoice_screen.dart';
import '../invoices/invoice_detail_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateTab,
  });

  final void Function(int tabIndex) onNavigateTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branding =
        ref.watch(brandingProvider).valueOrNull ?? defaultBrandingFallback;
    final stats = ref.watch(dashboardStatsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            BrandLogo(
              logoPath: branding.profile.logoPath,
              size: 38,
              borderRadius: 10,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    branding.profile.businessName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  Text(
                    'Event Billing Overview',
                    style: theme.textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Customers',
            icon: const Icon(Icons.people_outline_rounded),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CustomersScreen()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          // Prominent Create New Invoice CTA
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  branding.primaryColor,
                  branding.secondaryColor,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: branding.primaryColor.withValues(alpha: 0.25),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ready for your next event?',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Create a branded quotation or invoice in seconds.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.ctaAccent,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    ref.read(invoiceWizardProvider.notifier).resetNew();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CreateInvoiceScreen(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded),
                  label: const Text('Create New Invoice'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // KPI Grid (2x2 + status pills)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.48,
            children: [
              _KpiCard(
                label: 'Total Invoiced',
                value: CurrencyFormatter.format(stats.totalInvoicedAmount),
                icon: Icons.account_balance_wallet_outlined,
                color: theme.colorScheme.primary,
              ),
              _KpiCard(
                label: 'Draft / Outstanding',
                value: CurrencyFormatter.format(stats.totalOutstandingAmount),
                icon: Icons.pending_actions_outlined,
                color: AppTheme.statusWarning,
              ),
              _KpiCard(
                label: 'Generated Invoices',
                value: '${stats.generatedCount}',
                icon: Icons.check_circle_outline_rounded,
                color: AppTheme.statusSuccess,
              ),
              _KpiCard(
                label: 'Draft Quotations',
                value: '${stats.draftCount}',
                icon: Icons.edit_document,
                color: AppTheme.statusInfo,
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Quick Access
          const SectionHeader(title: 'Quick Access'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.design_services_outlined,
                  label: 'Services',
                  onTap: () => onNavigateTab(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.inventory_2_outlined,
                  label: 'Packages',
                  onTap: () => onNavigateTab(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.people_outline_rounded,
                  label: 'Customers',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CustomersScreen()),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),

          // Recent Invoices
          SectionHeader(
            title: 'Recent Invoices',
            actionLabel: 'View All',
            onAction: () => onNavigateTab(1),
          ),
          const SizedBox(height: 8),
          if (stats.recentInvoices.isEmpty)
            const EmptyStateView(
              icon: Icons.receipt_long_outlined,
              title: 'No invoices generated yet',
              subtitle: 'Tap "Create New Invoice" above to get started.',
            )
          else
            ...stats.recentInvoices.map(
              (inv) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => InvoiceDetailScreen(invoiceId: inv.id),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  inv.invoiceNumber,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(width: 8),
                                StatusBadge.invoiceStatus(inv.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${inv.customerName} • ${DateFormatter.formatIso(inv.invoiceDate)}',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(inv.grandTotal),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, size: 22, color: color),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, size: 26, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(
            label,
            style: theme.textTheme.labelLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
