class ServiceCategory {
  const ServiceCategory({
    required this.id,
    required this.name,
  });

  final String id;
  final String name;

  Map<String, dynamic> toMap() => {'id': id, 'name': name};

  factory ServiceCategory.fromMap(Map<String, dynamic> map) {
    return ServiceCategory(
      id: map['id'] as String,
      name: map['name'] as String,
    );
  }
}
