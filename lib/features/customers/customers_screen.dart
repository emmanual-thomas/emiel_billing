import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../data/models/customer.dart';
import '../../providers/customer_provider.dart';
import '../../providers/invoice_provider.dart';
import 'customer_detail_screen.dart';
import 'customer_form_sheet.dart';

class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(customerListProvider);
    final invoices = ref.watch(invoiceListProvider).valueOrNull ?? const [];
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        actions: [
          IconButton(
            tooltip: 'Add Customer',
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.person_add_alt_1_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by name, phone, or email...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
          ),
          Expanded(
            child: customersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (customers) {
                final q = _searchQuery.toLowerCase();
                final filtered = customers.where((c) {
                  return q.isEmpty ||
                      c.name.toLowerCase().contains(q) ||
                      c.phone.toLowerCase().contains(q) ||
                      c.email.toLowerCase().contains(q);
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.people_outline_rounded,
                    title: customers.isEmpty
                        ? 'No customers yet'
                        : 'No matching customers',
                    subtitle: customers.isEmpty
                        ? 'Add your clients here or create them directly during invoice generation.'
                        : 'Try another name or phone number.',
                    actionLabel: customers.isEmpty ? 'Add Customer' : null,
                    onAction:
                        customers.isEmpty ? () => _openForm(context) : null,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final customer = filtered[idx];
                    final custInvoices = invoices
                        .where(
                          (i) =>
                              i.customerId == customer.id &&
                              i.status != 'cancelled',
                        )
                        .toList();
                    final totalBilled = custInvoices.fold<double>(
                      0.0,
                      (sum, i) => sum + i.grandTotal,
                    );

                    return AppCard(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              CustomerDetailScreen(customer: customer),
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: theme.colorScheme.primary
                                .withValues(alpha: 0.12),
                            child: Text(
                              customer.name.isNotEmpty
                                  ? customer.name[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 18,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  customer.name,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  customer.phone,
                                  style: theme.textTheme.bodyMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${custInvoices.length} invoices • ${CurrencyFormatter.format(totalBilled)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Edit',
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () =>
                                _openForm(context, existing: customer),
                          ),
                          IconButton(
                            tooltip: 'Delete',
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 20,
                              color: AppTheme.statusError,
                            ),
                            onPressed: () => _confirmDelete(context, customer),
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
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Customer'),
      ),
    );
  }

  Future<void> _openForm(BuildContext context, {Customer? existing}) async {
    await showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CustomerFormSheet(existing: existing),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Customer customer) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Customer',
      message:
          'Delete "${customer.name}"? Existing invoices will retain their saved customer snapshot.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed) {
      await ref.read(customerListProvider.notifier).deleteCustomer(customer.id);
    }
  }
}
