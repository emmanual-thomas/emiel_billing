import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../providers/invoice_provider.dart';
import '../../providers/invoice_wizard_provider.dart';
import 'create_invoice/create_invoice_screen.dart';
import 'invoice_detail_screen.dart';

class InvoicesScreen extends ConsumerStatefulWidget {
  const InvoicesScreen({super.key});

  @override
  ConsumerState<InvoicesScreen> createState() => _InvoicesScreenState();
}

class _InvoicesScreenState extends ConsumerState<InvoicesScreen> {
  String _search = '';
  String _statusFilter = 'All';

  static const _statuses = ['All', 'generated', 'draft', 'cancelled'];

  @override
  Widget build(BuildContext context) {
    final invoicesAsync = ref.watch(invoiceListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Invoices'),
        actions: [
          IconButton(
            tooltip: 'New Invoice',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () {
              ref.read(invoiceWizardProvider.notifier).resetNew();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const CreateInvoiceScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search invoice #, customer, or event...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _search = v.trim()),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _statuses.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final st = _statuses[idx];
                final label =
                    st == 'All' ? 'All' : '${st[0].toUpperCase()}${st.substring(1)}';
                return ChoiceChip(
                  label: Text(label),
                  selected: _statusFilter == st,
                  onSelected: (_) => setState(() => _statusFilter = st),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: invoicesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (invoices) {
                final q = _search.toLowerCase();
                final filtered = invoices.where((inv) {
                  final matchesStatus =
                      _statusFilter == 'All' || inv.status == _statusFilter;
                  final matchesQuery = q.isEmpty ||
                      inv.invoiceNumber.toLowerCase().contains(q) ||
                      inv.customerName.toLowerCase().contains(q) ||
                      inv.eventName.toLowerCase().contains(q);
                  return matchesStatus && matchesQuery;
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.receipt_long_outlined,
                    title: invoices.isEmpty
                        ? 'No invoices yet'
                        : 'No matching invoices',
                    subtitle: invoices.isEmpty
                        ? 'Create your first professional quotation or invoice.'
                        : 'Try adjusting your search or status filter.',
                    actionLabel: invoices.isEmpty ? 'Create Invoice' : null,
                    onAction: invoices.isEmpty
                        ? () {
                            ref.read(invoiceWizardProvider.notifier).resetNew();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const CreateInvoiceScreen(),
                              ),
                            );
                          }
                        : null,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final inv = filtered[idx];
                    return AppCard(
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
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusBadge.invoiceStatus(inv.status),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  inv.customerName,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${inv.eventName.isNotEmpty ? inv.eventName : inv.eventType} • ${DateFormatter.formatIso(inv.invoiceDate)}',
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(inv.grandTotal),
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: theme.colorScheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${inv.items.length} items',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          ref.read(invoiceWizardProvider.notifier).resetNew();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateInvoiceScreen()),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Invoice'),
      ),
    );
  }
}
