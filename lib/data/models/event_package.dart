import 'package_item.dart';

class EventPackage {
  const EventPackage({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.customPrice,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
    this.items = const [],
  });

  final String id;
  final String name;
  final String description;
  final String category;
  final double? customPrice;
  final bool isActive;
  final String createdAt;
  final String updatedAt;
  final List<PackageItem> items;

  double get individualTotal =>
      items.fold(0.0, (sum, item) => sum + item.totalPrice);

  double get effectivePrice => customPrice ?? individualTotal;

  double get savings => (individualTotal - effectivePrice) > 0
      ? (individualTotal - effectivePrice)
      : 0.0;

  EventPackage copyWith({
    String? id,
    String? name,
    String? description,
    String? category,
    double? customPrice,
    bool clearCustomPrice = false,
    bool? isActive,
    String? createdAt,
    String? updatedAt,
    List<PackageItem>? items,
  }) {
    return EventPackage(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category ?? this.category,
      customPrice: clearCustomPrice ? null : (customPrice ?? this.customPrice),
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'custom_price': customPrice,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory EventPackage.fromMap(
    Map<String, dynamic> map, {
    List<PackageItem> items = const [],
  }) {
    return EventPackage(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? 'Wedding',
      customPrice: (map['custom_price'] as num?)?.toDouble(),
      isActive: (map['is_active'] as int? ?? 1) == 1,
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
      items: items,
    );
  }
}
