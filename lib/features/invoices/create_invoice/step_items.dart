import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/widgets/app_card.dart';
import '../../../data/models/event_package.dart';
import '../../../data/models/service_item.dart';
import '../../../providers/invoice_wizard_provider.dart';
import '../../../providers/package_provider.dart';
import '../../../providers/service_provider.dart';

class StepItems extends ConsumerWidget {
  const StepItems({super.key});

  static const _uuid = Uuid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wizard = ref.watch(invoiceWizardProvider);
    final notifier = ref.read(invoiceWizardProvider.notifier);
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        // Action buttons row
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => _pickPackage(context, ref),
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('Add Package'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed: () => _pickServices(context, ref),
                icon: const Icon(Icons.design_services_outlined, size: 18),
                label: const Text('Add Service'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _addCustomItemDialog(
            context,
            onAdd: (item) => notifier.addCustomLineItem(
              name: item.serviceName,
              description: item.description,
              unitType: item.unitType,
              unitPrice: item.unitPrice,
              quantity: item.quantity,
            ),
          ),
          icon: const Icon(Icons.add_box_outlined, size: 18),
          label: const Text('Add Custom One-Off Item'),
        ),
        const SizedBox(height: 16),

        if (!wizard.hasItems)
          AppCard(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Column(
                children: [
                  Icon(
                    Icons.playlist_add_rounded,
                    size: 40,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No services or packages added',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Combine event packages and individual services freely.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),

        // Selected Packages (each is an independent invoice-specific copy)
        if (wizard.packageGroups.isNotEmpty) ...[
          Text('Packages', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ...wizard.packageGroups.map((group) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                borderColor: group.isCustomised
                    ? AppTheme.ctaAccent
                    : theme.colorScheme.primary.withValues(alpha: 0.4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      group.packageName,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  if (group.isCustomised) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.ctaAccent
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'Customised',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.ctaAccent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Invoice-only copy • Original package unchanged',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove Package',
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppTheme.statusError,
                          ),
                          onPressed: () =>
                              notifier.removePackageGroup(group.groupId),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    ...group.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.serviceName,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${CurrencyFormatter.format(item.unitPrice)} × ${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unitType}',
                                    style: theme.textTheme.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              CurrencyFormatter.format(item.totalPrice),
                              style: theme.textTheme.labelLarge,
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              onPressed: () => _editLineItemDialog(
                                context,
                                item,
                                onSave: (p, q) => notifier.updatePackageItem(
                                  group.groupId,
                                  item.id,
                                  unitPrice: p,
                                  quantity: q,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 18,
                                color: AppTheme.statusError,
                              ),
                              onPressed: () => notifier.removePackageItem(
                                group.groupId,
                                item.id,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('Add Service to Package'),
                          onPressed: () => _pickServiceForPackage(
                            context,
                            ref,
                            group.groupId,
                          ),
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.tune_rounded, size: 16),
                          label: const Text('Set Package Total'),
                          onPressed: () => _setPackageTotalDialog(
                            context,
                            notifier,
                            group,
                          ),
                        ),
                        if (group.isCustomised)
                          ActionChip(
                            avatar: const Icon(Icons.save_alt_rounded, size: 16),
                            label: const Text('Save as New Package'),
                            onPressed: () => _saveAsNewPackageDialog(
                              context,
                              notifier,
                              group,
                            ),
                          ),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          group.bundleAdjustment < 0
                              ? 'Package Total (Includes ${CurrencyFormatter.format(-group.bundleAdjustment)} savings)'
                              : 'Package Total',
                          style: theme.textTheme.labelSmall,
                        ),
                        Text(
                          CurrencyFormatter.format(group.effectiveTotal),
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],

        // Individual Services
        if (wizard.individualItems.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Individual Services', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          ...wizard.individualItems.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.serviceName,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            '${CurrencyFormatter.format(item.unitPrice)} × ${item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1)} ${item.unitType}',
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(item.totalPrice),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _editLineItemDialog(
                        context,
                        item,
                        onSave: (p, q) => notifier.updateIndividualItem(
                          item.id,
                          unitPrice: p,
                          quantity: q,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 20,
                        color: AppTheme.statusError,
                      ),
                      onPressed: () => notifier.removeIndividualItem(item.id),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],

        if (wizard.hasItems) ...[
          const SizedBox(height: 12),
          AppCard(
            color: theme.colorScheme.primary.withValues(alpha: 0.06),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Running Subtotal', style: theme.textTheme.titleMedium),
                Text(
                  CurrencyFormatter.format(wizard.subtotal),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _pickPackage(BuildContext context, WidgetRef ref) async {
    final packages = (ref.read(packageListProvider).valueOrNull ?? [])
        .where((p) => p.isActive)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Event Package',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: packages.isEmpty
                  ? const Center(child: Text('No active packages available.'))
                  : ListView.builder(
                      controller: ctrl,
                      itemCount: packages.length,
                      itemBuilder: (_, idx) {
                        final pkg = packages[idx];
                        return ListTile(
                          title: Text(pkg.name),
                          subtitle: Text(
                            '${pkg.items.length} services • ${CurrencyFormatter.format(pkg.effectivePrice)}',
                          ),
                          trailing:
                              const Icon(Icons.add_circle_outline_rounded),
                          onTap: () {
                            ref
                                .read(invoiceWizardProvider.notifier)
                                .addPackage(pkg);
                            Navigator.of(ctx).pop();
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickServices(BuildContext context, WidgetRef ref) async {
    final services = (ref.read(serviceListProvider).valueOrNull ?? [])
        .where((s) => s.isActive)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _ServicePickerSheet(
        services: services,
        onSelect: (s) =>
            ref.read(invoiceWizardProvider.notifier).addServiceItem(s),
      ),
    );
  }

  Future<void> _pickServiceForPackage(
    BuildContext context,
    WidgetRef ref,
    String groupId,
  ) async {
    final services = (ref.read(serviceListProvider).valueOrNull ?? [])
        .where((s) => s.isActive)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => _ServicePickerSheet(
        services: services,
        onSelect: (s) {
          ref.read(invoiceWizardProvider.notifier).addItemToPackageGroup(
                groupId,
                DraftLineItem(
                  id: 'dli_${_uuid.v4()}',
                  serviceId: s.id,
                  serviceName: s.name,
                  description: s.description,
                  unitType: s.unitType,
                  unitPrice: s.defaultPrice,
                  quantity: 1,
                ),
              );
        },
      ),
    );
  }

  Future<void> _editLineItemDialog(
    BuildContext context,
    DraftLineItem item, {
    required void Function(double price, double qty) onSave,
  }) async {
    final priceCtrl =
        TextEditingController(text: item.unitPrice.toStringAsFixed(0));
    final qtyCtrl = TextEditingController(
      text: item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Override ${item.serviceName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Invoice Unit Price (₹)',
                prefixText: '₹ ',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: qtyCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final p = double.tryParse(priceCtrl.text) ?? item.unitPrice;
      final q = double.tryParse(qtyCtrl.text) ?? item.quantity;
      onSave(p < 0 ? 0 : p, q <= 0 ? 1 : q);
    }
  }

  Future<void> _addCustomItemDialog(
    BuildContext context, {
    required void Function(DraftLineItem item) onAdd,
  }) async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Custom Service'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Service Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Unit Price (₹) *',
                  prefixText: '₹ ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantity'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      final p = double.tryParse(priceCtrl.text) ?? 0;
      final q = double.tryParse(qtyCtrl.text) ?? 1;
      onAdd(
        DraftLineItem(
          id: 'dli_${_uuid.v4()}',
          serviceName: nameCtrl.text.trim(),
          description: descCtrl.text.trim(),
          unitType: 'per event',
          unitPrice: p < 0 ? 0 : p,
          quantity: q <= 0 ? 1 : q,
        ),
      );
    }
  }

  Future<void> _setPackageTotalDialog(
    BuildContext context,
    InvoiceWizardNotifier notifier,
    DraftPackageGroup group,
  ) async {
    final ctrl = TextEditingController(
      text: group.effectiveTotal.toStringAsFixed(0),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Package Price'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Package Total (₹)',
            prefixText: '₹ ',
            helperText: 'Leave empty to use sum of items',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final val = double.tryParse(ctrl.text.trim());
      notifier.setPackageCustomTotal(group.groupId, val);
    }
  }

  Future<void> _saveAsNewPackageDialog(
    BuildContext context,
    InvoiceWizardNotifier notifier,
    DraftPackageGroup group,
  ) async {
    final ctrl =
        TextEditingController(text: '${group.packageName} (Custom)');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save as New Package'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(labelText: 'New Package Name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save Package'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await notifier.saveCustomisedPackageAsNew(group, ctrl.text.trim());
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved "${ctrl.text.trim()}" to Packages')),
        );
      }
    }
  }
}

class _ServicePickerSheet extends StatefulWidget {
  const _ServicePickerSheet({
    required this.services,
    required this.onSelect,
  });

  final List<ServiceItem> services;
  final void Function(ServiceItem service) onSelect;

  @override
  State<_ServicePickerSheet> createState() => _ServicePickerSheetState();
}

class _ServicePickerSheetState extends State<_ServicePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final q = _query.toLowerCase();
    final filtered = widget.services
        .where(
          (s) =>
              q.isEmpty ||
              s.name.toLowerCase().contains(q) ||
              s.category.toLowerCase().contains(q),
        )
        .toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      builder: (_, ctrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search services...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: ctrl,
              itemCount: filtered.length,
              itemBuilder: (_, idx) {
                final s = filtered[idx];
                return ListTile(
                  title: Text(s.name),
                  subtitle: Text(
                    '${s.category} • ${CurrencyFormatter.format(s.defaultPrice)} ${s.unitType}',
                  ),
                  trailing: const Icon(Icons.add_circle_outline_rounded),
                  onTap: () {
                    widget.onSelect(s);
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
