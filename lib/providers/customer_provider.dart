import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../data/models/customer.dart';
import 'database_provider.dart';

class CustomerNotifier extends AsyncNotifier<List<Customer>> {
  static const _uuid = Uuid();

  @override
  Future<List<Customer>> build() async {
    return ref.watch(customerRepositoryProvider).getCustomers();
  }

  Future<Customer> saveCustomer({
    String? existingId,
    required String name,
    required String phone,
    String email = '',
    String address = '',
    String notes = '',
  }) async {
    final now = DateTime.now().toIso8601String();
    final existing = existingId == null
        ? null
        : state.valueOrNull?.where((c) => c.id == existingId).firstOrNull;

    final customer = Customer(
      id: existingId ?? 'cust_${_uuid.v4()}',
      name: name.trim(),
      phone: phone.trim(),
      email: email.trim(),
      address: address.trim(),
      notes: notes.trim(),
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );

    await ref.read(customerRepositoryProvider).upsertCustomer(customer);
    ref.invalidateSelf();
    return customer;
  }

  Future<void> deleteCustomer(String id) async {
    await ref.read(customerRepositoryProvider).deleteCustomer(id);
    ref.invalidateSelf();
  }
}

final customerListProvider =
    AsyncNotifierProvider<CustomerNotifier, List<Customer>>(
  CustomerNotifier.new,
);
