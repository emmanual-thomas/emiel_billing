import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/app_card.dart';
import '../../data/models/event_package.dart';
import '../../data/models/package_item.dart';
import '../../data/models/service_item.dart';
import '../../providers/package_provider.dart';
import '../../providers/service_provider.dart';

class PackageFormScreen extends ConsumerStatefulWidget {
  const PackageFormScreen({super.key, this.existing});

  final EventPackage? existing;

  @override
  ConsumerState<PackageFormScreen> createState() => _PackageFormScreenState();
}

class _PackageFormScreenState extends ConsumerState<PackageFormScreen> {
  static const _uuid = Uuid();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _customPriceCtrl;
  late bool _isActive;
  late List<PackageItem> _items;
  bool _isSaving = false;

  static const _categories = [
    'Wedding',
    'Corporate',
    'Birthday',
    'Engagement',
    'Reception',
    'Custom',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _descCtrl = TextEditingController(text: e?.description ?? '');
    _categoryCtrl = TextEditingController(text: e?.category ?? 'Wedding');
    _customPriceCtrl = TextEditingController(
      text: e?.customPrice != null ? e!.customPrice!.toStringAsFixed(0) : '',
    );
    _isActive = e?.isActive ?? true;
    _items = List<PackageItem>.from(e?.items ?? []);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _categoryCtrl.dispose();
    _customPriceCtrl.dispose();
    super.dispose();
  }

  double get _individualTotal =>
      _items.fold(0.0, (sum, item) => sum + item.totalPrice);

  double? get _customPrice {
    final parsed = double.tryParse(_customPriceCtrl.text.trim());
    return (parsed != null && parsed >= 0) ? parsed : null;
  }

  double get _savings {
    final cp = _customPrice;
    if (cp == null) return 0;
    return (_individualTotal - cp) > 0 ? (_individualTotal - cp) : 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Package' : 'Create Package'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: Text(_isSaving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Package Name *',
                hintText: 'e.g., Premium Wedding Package',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Package Description',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _categoryCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Category *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _categories
                  .map(
                    (c) => ActionChip(
                      label: Text(c),
                      onPressed: () => setState(() => _categoryCtrl.text = c),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  'Included Services (${_items.length})',
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: _addCustomItemDialog,
                  icon: const Icon(Icons.add_box_outlined, size: 18),
                  label: const Text('Custom Item'),
                ),
                FilledButton.tonalIcon(
                  onPressed: _pickCatalogueServices,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Catalogue'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_items.isEmpty)
              AppCard(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'No services added yet. Tap Catalogue or Custom Item above.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ),
              )
            else
              ..._items.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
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
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 20,
                              ),
                              onPressed: () => _editItemDialog(index, item),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 20,
                                color: AppTheme.statusError,
                              ),
                              onPressed: () =>
                                  setState(() => _items.removeAt(index)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
            const SizedBox(height: 16),
            AppCard(
              color: theme.colorScheme.primary.withValues(alpha: 0.05),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Individual Services Total'),
                      Text(
                        CurrencyFormatter.format(_individualTotal),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _customPriceCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Custom Package Price (Optional)',
                      prefixText: '₹ ',
                      hintText: 'Leave blank to use individual total',
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_savings > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Customer Savings',
                          style: TextStyle(
                            color: AppTheme.statusSuccess,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          CurrencyFormatter.format(_savings),
                          style: const TextStyle(
                            color: AppTheme.statusSuccess,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: const Text('Active Package'),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _isSaving ? null : _save,
            child: Text(isEdit ? 'Update Package' : 'Save Package'),
          ),
        ),
      ),
    );
  }

  Future<void> _pickCatalogueServices() async {
    final services = ref.read(serviceListProvider).valueOrNull ?? [];
    final activeServices = services.where((s) => s.isActive).toList();
    if (!mounted) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        builder: (_, scrollCtrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Services from Catalogue',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: activeServices.length,
                itemBuilder: (_, idx) {
                  final s = activeServices[idx];
                  return ListTile(
                    title: Text(s.name),
                    subtitle: Text(
                      '${s.category} • ${CurrencyFormatter.format(s.defaultPrice)} ${s.unitType}',
                    ),
                    trailing: const Icon(Icons.add_circle_outline_rounded),
                    onTap: () {
                      _addCatalogueService(s);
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

  void _addCatalogueService(ServiceItem service) {
    setState(() {
      _items.add(
        PackageItem(
          id: 'pki_${_uuid.v4()}',
          packageId: widget.existing?.id ?? '',
          serviceId: service.id,
          serviceName: service.name,
          description: service.description,
          unitType: service.unitType,
          unitPrice: service.defaultPrice,
          quantity: 1,
          isCustom: false,
          sortOrder: _items.length,
        ),
      );
    });
  }

  Future<void> _addCustomItemDialog() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');

    final added = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Custom Item'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Item Name *'),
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

    if (added == true && nameCtrl.text.trim().isNotEmpty) {
      final price = double.tryParse(priceCtrl.text) ?? 0;
      final qty = double.tryParse(qtyCtrl.text) ?? 1;
      setState(() {
        _items.add(
          PackageItem(
            id: 'pki_${_uuid.v4()}',
            packageId: widget.existing?.id ?? '',
            serviceId: null,
            serviceName: nameCtrl.text.trim(),
            description: descCtrl.text.trim(),
            unitType: 'per event',
            unitPrice: price,
            quantity: qty <= 0 ? 1 : qty,
            isCustom: true,
            sortOrder: _items.length,
          ),
        );
      });
    }
  }

  Future<void> _editItemDialog(int index, PackageItem item) async {
    final priceCtrl =
        TextEditingController(text: item.unitPrice.toStringAsFixed(0));
    final qtyCtrl = TextEditingController(
      text: item.quantity.toStringAsFixed(item.quantity % 1 == 0 ? 0 : 1),
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit ${item.serviceName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Unit Price (₹)',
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
            child: const Text('Update'),
          ),
        ],
      ),
    );

    if (saved == true) {
      final newPrice = double.tryParse(priceCtrl.text) ?? item.unitPrice;
      final newQty = double.tryParse(qtyCtrl.text) ?? item.quantity;
      setState(() {
        _items[index] = item.copyWith(
          unitPrice: newPrice < 0 ? 0 : newPrice,
          quantity: newQty <= 0 ? 1 : newQty,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ref.read(packageListProvider.notifier).savePackage(
            existingId: widget.existing?.id,
            name: _nameCtrl.text,
            description: _descCtrl.text,
            category: _categoryCtrl.text,
            customPrice: _customPrice,
            isActive: _isActive,
            items: _items,
          );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
