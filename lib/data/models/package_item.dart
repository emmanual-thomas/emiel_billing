class PackageItem {
  const PackageItem({
    required this.id,
    required this.packageId,
    this.serviceId,
    required this.serviceName,
    required this.description,
    required this.unitType,
    required this.unitPrice,
    required this.quantity,
    this.isCustom = false,
    this.sortOrder = 0,
  });

  final String id;
  final String packageId;
  final String? serviceId;
  final String serviceName;
  final String description;
  final String unitType;
  final double unitPrice;
  final double quantity;
  final bool isCustom;
  final int sortOrder;

  double get totalPrice => unitPrice * quantity;

  PackageItem copyWith({
    String? id,
    String? packageId,
    String? serviceId,
    String? serviceName,
    String? description,
    String? unitType,
    double? unitPrice,
    double? quantity,
    bool? isCustom,
    int? sortOrder,
  }) {
    return PackageItem(
      id: id ?? this.id,
      packageId: packageId ?? this.packageId,
      serviceId: serviceId ?? this.serviceId,
      serviceName: serviceName ?? this.serviceName,
      description: description ?? this.description,
      unitType: unitType ?? this.unitType,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      isCustom: isCustom ?? this.isCustom,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'package_id': packageId,
      'service_id': serviceId,
      'service_name': serviceName,
      'description': description,
      'unit_type': unitType,
      'unit_price': unitPrice,
      'quantity': quantity,
      'is_custom': isCustom ? 1 : 0,
      'sort_order': sortOrder,
    };
  }

  factory PackageItem.fromMap(Map<String, dynamic> map) {
    return PackageItem(
      id: map['id'] as String,
      packageId: map['package_id'] as String,
      serviceId: map['service_id'] as String?,
      serviceName: map['service_name'] as String,
      description: map['description'] as String? ?? '',
      unitType: map['unit_type'] as String? ?? 'per event',
      unitPrice: (map['unit_price'] as num).toDouble(),
      quantity: (map['quantity'] as num).toDouble(),
      isCustom: (map['is_custom'] as int? ?? 0) == 1,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }
}
