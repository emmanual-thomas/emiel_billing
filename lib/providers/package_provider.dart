import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/event_package.dart';
import '../data/models/package_item.dart';
import 'database_provider.dart';

class PackageNotifier extends AsyncNotifier<List<EventPackage>> {
  static const _uuid = Uuid();

  @override
  Future<List<EventPackage>> build() async {
    return ref.watch(packageRepositoryProvider).getPackages();
  }

  Future<EventPackage> savePackage({
    String? existingId,
    required String name,
    required String description,
    required String category,
    double? customPrice,
    bool isActive = true,
    required List<PackageItem> items,
  }) async {
    final now = DateTime.now().toIso8601String();
    final pkgId = existingId ?? 'pkg_${_uuid.v4()}';
    final existing = existingId == null
        ? null
        : state.valueOrNull?.where((p) => p.id == existingId).firstOrNull;

    final normalizedItems = <PackageItem>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      normalizedItems.add(
        item.copyWith(
          id: item.id.isEmpty ? 'pki_${_uuid.v4()}' : item.id,
          packageId: pkgId,
          sortOrder: i,
        ),
      );
    }

    final pkg = EventPackage(
      id: pkgId,
      name: name.trim(),
      description: description.trim(),
      category: category.trim(),
      customPrice: customPrice,
      isActive: isActive,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
      items: normalizedItems,
    );

    await ref.read(packageRepositoryProvider).savePackage(pkg);
    ref.invalidateSelf();
    return pkg;
  }

  Future<void> duplicatePackage(EventPackage source) async {
    final now = DateTime.now().toIso8601String();
    final newId = 'pkg_${_uuid.v4()}';
    final copiedItems = source.items
        .asMap()
        .entries
        .map(
          (entry) => entry.value.copyWith(
            id: 'pki_${_uuid.v4()}',
            packageId: newId,
            sortOrder: entry.key,
          ),
        )
        .toList();

    final copy = EventPackage(
      id: newId,
      name: '${source.name} (Copy)',
      description: source.description,
      category: source.category,
      customPrice: source.customPrice,
      isActive: source.isActive,
      createdAt: now,
      updatedAt: now,
      items: copiedItems,
    );

    await ref.read(packageRepositoryProvider).savePackage(copy);
    ref.invalidateSelf();
  }

  Future<void> toggleActive(String id, bool isActive) async {
    await ref.read(packageRepositoryProvider).toggleActive(id, isActive);
    ref.invalidateSelf();
  }

  Future<void> deletePackage(String id) async {
    await ref.read(packageRepositoryProvider).deletePackage(id);
    ref.invalidateSelf();
  }
}

final packageListProvider =
    AsyncNotifierProvider<PackageNotifier, List<EventPackage>>(
  PackageNotifier.new,
);
