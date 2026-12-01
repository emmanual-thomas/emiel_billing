class InvoiceItem {
  const InvoiceItem({
    required this.id,
    required this.invoiceId,
    this.serviceId,
    this.packageId,
    this.packageGroupId,
    this.packageName,
    this.isPackageCustomised = false,
    this.isPackageDiscountLine = false,
    required this.serviceName,
    required this.description,
    required this.unitType,
    required this.unitPrice,
    required this.quantity,
    required this.totalPrice,
    this.sortOrder = 0,
  });

  final String id;
  final String invoiceId;
  final String? serviceId;
  final String? packageId;
  final String? packageGroupId;
  final String? packageName;
  final bool isPackageCustomised;
  final bool isPackageDiscountLine;

  // Independent snapshot values
  final String serviceName;
  final String description;
  final String unitType;
  final double unitPrice;
  final double quantity;
  final double totalPrice;
  final int sortOrder;

  InvoiceItem copyWith({
    String? id,
    String? invoiceId,
    String? serviceId,
    String? packageId,
    String? packageGroupId,
    String? packageName,
    bool? isPackageCustomised,
    bool? isPackageDiscountLine,
    String? serviceName,
    String? description,
    String? unitType,
    double? unitPrice,
    double? quantity,
    double? totalPrice,
    int? sortOrder,
  }) {
    return InvoiceItem(
      id: id ?? this.id,
      invoiceId: invoiceId ?? this.invoiceId,
      serviceId: serviceId ?? this.serviceId,
      packageId: packageId ?? this.packageId,
      packageGroupId: packageGroupId ?? this.packageGroupId,
      packageName: packageName ?? this.packageName,
      isPackageCustomised: isPackageCustomised ?? this.isPackageCustomised,
      isPackageDiscountLine:
          isPackageDiscountLine ?? this.isPackageDiscountLine,
      serviceName: serviceName ?? this.serviceName,
      description: description ?? this.description,
      unitType: unitType ?? this.unitType,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      totalPrice: totalPrice ?? this.totalPrice,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'invoice_id': invoiceId,
      'service_id': serviceId,
      'package_id': packageId,
      'package_group_id': packageGroupId,
      'package_name': packageName,
      'is_package_customised': isPackageCustomised ? 1 : 0,
      'is_package_discount_line': isPackageDiscountLine ? 1 : 0,
      'service_name': serviceName,
      'description': description,
      'unit_type': unitType,
      'unit_price': unitPrice,
      'quantity': quantity,
      'total_price': totalPrice,
      'sort_order': sortOrder,
    };
  }

  factory InvoiceItem.fromMap(Map<String, dynamic> map) {
    return InvoiceItem(
      id: map['id'] as String,
      invoiceId: map['invoice_id'] as String,
      serviceId: map['service_id'] as String?,
      packageId: map['package_id'] as String?,
      packageGroupId: map['package_group_id'] as String?,
      packageName: map['package_name'] as String?,
      isPackageCustomised: (map['is_package_customised'] as int? ?? 0) == 1,
      isPackageDiscountLine:
          (map['is_package_discount_line'] as int? ?? 0) == 1,
      serviceName: map['service_name'] as String,
      description: map['description'] as String? ?? '',
      unitType: map['unit_type'] as String? ?? 'per event',
      unitPrice: (map['unit_price'] as num).toDouble(),
      quantity: (map['quantity'] as num).toDouble(),
      totalPrice: (map['total_price'] as num).toDouble(),
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }
}
