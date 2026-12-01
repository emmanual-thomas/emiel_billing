import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/service_category.dart';
import '../data/models/service_item.dart';
import 'database_provider.dart';

class ServiceNotifier extends AsyncNotifier<List<ServiceItem>> {
  static const _uuid = Uuid();

  @override
  Future<List<ServiceItem>> build() async {
    return ref.watch(serviceRepositoryProvider).getServices();
  }

  Future<void> saveService({
    String? existingId,
    required String name,
    required String description,
    required String category,
    required double defaultPrice,
    required String unitType,
    bool isActive = true,
  }) async {
    final now = DateTime.now().toIso8601String();
    final existing = existingId == null
        ? null
        : state.valueOrNull?.where((s) => s.id == existingId).firstOrNull;

    final service = ServiceItem(
      id: existingId ?? 'srv_${_uuid.v4()}',
      name: name.trim(),
      description: description.trim(),
      category: category.trim(),
      defaultPrice: defaultPrice,
      unitType: unitType.trim(),
      isActive: isActive,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(serviceRepositoryProvider).upsertService(service);
    ref.invalidate(serviceCategoriesProvider);
    ref.invalidateSelf();
  }

  Future<void> toggleActive(String id, bool isActive) async {
    await ref.read(serviceRepositoryProvider).toggleActive(id, isActive);
    ref.invalidateSelf();
  }

  Future<void> deleteService(String id) async {
    await ref.read(serviceRepositoryProvider).deleteService(id);
    ref.invalidateSelf();
  }
}

final serviceListProvider =
    AsyncNotifierProvider<ServiceNotifier, List<ServiceItem>>(
  ServiceNotifier.new,
);

final serviceCategoriesProvider =
    FutureProvider<List<ServiceCategory>>((ref) async {
  return ref.watch(serviceRepositoryProvider).getCategories();
});
