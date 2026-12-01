import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/service_item.dart';
import '../../providers/service_provider.dart';
import 'service_form_sheet.dart';

class ServicesScreen extends ConsumerStatefulWidget {
  const ServicesScreen({super.key});

  @override
  ConsumerState<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends ConsumerState<ServicesScreen> {
  String _searchQuery = '';
  String _selectedCategory = 'All';

  @override
  Widget build(BuildContext context) {
    final servicesAsync = ref.watch(serviceListProvider);
    final categoriesAsync = ref.watch(serviceCategoriesProvider);
    final theme = Theme.of(context);

    final categories = <String>[
      'All',
      ...(categoriesAsync.valueOrNull?.map((c) => c.name) ?? []),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Service Catalogue'),
        actions: [
          IconButton(
            tooltip: 'Add Service',
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search services...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final cat = categories[idx];
                final selected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: servicesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (services) {
                final filtered = services.where((s) {
                  final matchesCat = _selectedCategory == 'All' ||
                      s.category == _selectedCategory;
                  final q = _searchQuery.toLowerCase();
                  final matchesQuery = q.isEmpty ||
                      s.name.toLowerCase().contains(q) ||
                      s.description.toLowerCase().contains(q) ||
                      s.category.toLowerCase().contains(q);
                  return matchesCat && matchesQuery;
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.design_services_outlined,
                    title: services.isEmpty
                        ? 'No services added yet'
                        : 'No matching services',
                    subtitle: services.isEmpty
                        ? 'Add individual event services like photography, catering, or stage decor.'
                        : 'Try clearing your search or selecting a different category.',
                    actionLabel: services.isEmpty ? 'Add Service' : null,
                    onAction:
                        services.isEmpty ? () => _openForm(context) : null,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final service = filtered[index];
                    return AppCard(
                      onTap: () => _openForm(context, existing: service),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      service.name,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      service.category,
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    CurrencyFormatter.format(
                                      service.defaultPrice,
                                    ),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  Text(
                                    service.unitType,
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          if (service.description.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              service.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              StatusBadge.activeStatus(service.isActive),
                              const Spacer(),
                              Switch.adaptive(
                                value: service.isActive,
                                onChanged: (val) => ref
                                    .read(serviceListProvider.notifier)
                                    .toggleActive(service.id, val),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                onPressed: () =>
                                    _openForm(context, existing: service),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: AppTheme.statusError,
                                ),
                                onPressed: () =>
                                    _confirmDelete(context, service),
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
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Service'),
      ),
    );
  }

  Future<void> _openForm(BuildContext context, {ServiceItem? existing}) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => ServiceFormSheet(existing: existing),
    );
  }

  Future<void> _confirmDelete(BuildContext context, ServiceItem service) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Service',
      message:
          'Delete "${service.name}" from your catalogue? Historical invoices will retain their saved prices.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed) {
      await ref.read(serviceListProvider.notifier).deleteService(service.id);
    }
  }
}
