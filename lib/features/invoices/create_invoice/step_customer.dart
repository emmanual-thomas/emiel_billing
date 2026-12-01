import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/customer.dart';
import '../../../providers/customer_provider.dart';
import '../../../providers/invoice_wizard_provider.dart';
import '../../customers/customer_form_sheet.dart';

class StepCustomer extends ConsumerStatefulWidget {
  const StepCustomer({super.key});

  @override
  ConsumerState<StepCustomer> createState() => _StepCustomerState();
}

class _StepCustomerState extends ConsumerState<StepCustomer> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final customers = ref.watch(customerListProvider).valueOrNull ?? const [];
    final wizard = ref.watch(invoiceWizardProvider);
    final notifier = ref.read(invoiceWizardProvider.notifier);
    final theme = Theme.of(context);

    final filtered = customers.where((c) {
      final q = _search.toLowerCase();
      return q.isEmpty ||
          c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q);
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Select or Create Customer',
                style: theme.textTheme.titleLarge,
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: () async {
                final created = await showModalBottomSheet<Customer>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  builder: (_) => const CustomerFormSheet(),
                );
                if (created != null) {
                  notifier.selectCustomer(created);
                }
              },
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('New Client'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (wizard.customerName.isNotEmpty) ...[
          AppCard(
            color: theme.colorScheme.primary.withValues(alpha: 0.08),
            borderColor: theme.colorScheme.primary,
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        wizard.customerName,
                        style: theme.textTheme.titleMedium,
                      ),
                      if (wizard.customerPhone.isNotEmpty)
                        Text(
                          wizard.customerPhone,
                          style: theme.textTheme.bodyMedium,
                        ),
                      if (wizard.customerEmail.isNotEmpty)
                        Text(
                          wizard.customerEmail,
                          style: theme.textTheme.labelSmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        TextField(
          decoration: const InputDecoration(
            hintText: 'Search existing customers...',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onChanged: (v) => setState(() => _search = v.trim()),
        ),
        const SizedBox(height: 12),
        if (filtered.isEmpty)
          AppCard(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  customers.isEmpty
                      ? 'No saved customers yet. Tap "New Client" above to create one.'
                      : 'No matching customers found.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
          )
        else
          ...filtered.map((c) {
            final isSelected = wizard.customerId == c.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                borderColor: isSelected ? theme.colorScheme.primary : null,
                onTap: () => notifier.selectCustomer(c),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          theme.colorScheme.primary.withValues(alpha: 0.12),
                      child: Text(
                        c.name.isNotEmpty ? c.name[0].toUpperCase() : '?',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(c.name, style: theme.textTheme.titleMedium),
                          Text(c.phone, style: theme.textTheme.bodyMedium),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Icon(
                        Icons.radio_button_checked_rounded,
                        color: theme.colorScheme.primary,
                      )
                    else
                      const Icon(Icons.radio_button_off_rounded),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
