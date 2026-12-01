import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/event_package.dart';
import '../../providers/package_provider.dart';
import 'package_form_screen.dart';

class PackagesScreen extends ConsumerStatefulWidget {
  const PackagesScreen({super.key});

  @override
  ConsumerState<PackagesScreen> createState() => _PackagesScreenState();
}

class _PackagesScreenState extends ConsumerState<PackagesScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final packagesAsync = ref.watch(packageListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Event Packages'),
        actions: [
          IconButton(
            tooltip: 'Create Package',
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
                hintText: 'Search packages...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
          ),
          Expanded(
            child: packagesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (packages) {
                final q = _searchQuery.toLowerCase();
                final filtered = packages.where((p) {
                  return q.isEmpty ||
                      p.name.toLowerCase().contains(q) ||
                      p.category.toLowerCase().contains(q) ||
                      p.description.toLowerCase().contains(q);
                }).toList();

                if (filtered.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.inventory_2_outlined,
                    title: packages.isEmpty
                        ? 'No event packages yet'
                        : 'No matching packages',
                    subtitle: packages.isEmpty
                        ? 'Bundle multiple services into curated packages with custom pricing.'
                        : 'Try another search term.',
                    actionLabel: packages.isEmpty ? 'Create Package' : null,
                    onAction:
                        packages.isEmpty ? () => _openForm(context) : null,
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, idx) {
                    final pkg = filtered[idx];
                    return AppCard(
                      onTap: () => _openForm(context, existing: pkg),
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
                                      pkg.name,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${pkg.category} • ${pkg.items.length} services',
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
                                      pkg.effectivePrice,
                                    ),
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  if (pkg.savings > 0)
                                    Text(
                                      'Save ${CurrencyFormatter.format(pkg.savings)}',
                                      style: theme.textTheme.labelSmall?.copyWith(
                                        color: AppTheme.statusSuccess,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          if (pkg.description.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text(
                              pkg.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                          if (pkg.items.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: pkg.items
                                  .take(4)
                                  .map(
                                    (item) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withValues(alpha: 0.08),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        item.serviceName,
                                        style: theme.textTheme.labelSmall,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              StatusBadge.activeStatus(pkg.isActive),
                              const Spacer(),
                              IconButton(
                                tooltip: 'Duplicate',
                                icon: const Icon(Icons.copy_rounded, size: 20),
                                onPressed: () async {
                                  await ref
                                      .read(packageListProvider.notifier)
                                      .duplicatePackage(pkg);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Duplicated "${pkg.name}"',
                                        ),
                                      ),
                                    );
                                  }
                                },
                              ),
                              Switch.adaptive(
                                value: pkg.isActive,
                                onChanged: (val) => ref
                                    .read(packageListProvider.notifier)
                                    .toggleActive(pkg.id, val),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: AppTheme.statusError,
                                ),
                                onPressed: () => _confirmDelete(context, pkg),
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
        label: const Text('New Package'),
      ),
    );
  }

  Future<void> _openForm(BuildContext context, {EventPackage? existing}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PackageFormScreen(existing: existing),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, EventPackage pkg) async {
    final confirmed = await showConfirmDialog(
      context: context,
      title: 'Delete Package',
      message:
          'Delete "${pkg.name}"? Existing invoices that used this package will remain unchanged.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed) {
      await ref.read(packageListProvider.notifier).deletePackage(pkg.id);
    }
  }
}
