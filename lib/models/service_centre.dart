/// A brand-authorised service centre or customer-support contact.
class ServiceCentre {
  const ServiceCentre({
    this.id,
    required this.userId,
    required this.name,
    this.brand = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.city = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final int? id;
  final int userId;
  final String name;
  final String brand;
  final String phone;
  final String email;
  final String address;
  final String city;
  final String notes;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get location {
    final parts = <String>[
      if (city.trim().isNotEmpty) city.trim(),
      if (address.trim().isNotEmpty) address.trim(),
    ];
    return parts.join(', ');
  }

  bool get hasPhone => phone.trim().isNotEmpty;
  bool get hasEmail => email.trim().isNotEmpty;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'user_id': userId,
      'name': name,
      'brand': brand,
      'phone': phone,
      'email': email,
      'address': address,
      'city': city,
      'notes': notes,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory ServiceCentre.fromMap(Map<String, Object?> map) {
    return ServiceCentre(
      id: map['id'] as int?,
      userId: (map['user_id'] as num?)?.toInt() ?? 0,
      name: (map['name'] as String?) ?? '',
      brand: (map['brand'] as String?) ?? '',
      phone: (map['phone'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      address: (map['address'] as String?) ?? '',
      city: (map['city'] as String?) ?? '',
      notes: (map['notes'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  ServiceCentre copyWith({
    int? id,
    int? userId,
    String? name,
    String? brand,
    String? phone,
    String? email,
    String? address,
    String? city,
    String? notes,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ServiceCentre(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      brand: brand ?? this.brand,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      city: city ?? this.city,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
