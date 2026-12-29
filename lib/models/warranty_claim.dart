/// A generated warranty claim request saved for the user's records.
class WarrantyClaim {
  const WarrantyClaim({
    this.id,
    required this.userId,
    required this.warrantyId,
    required this.claimNumber,
    required this.issueDescription,
    required this.generatedText,
    this.status = statusGenerated,
    required this.createdAt,
    required this.updatedAt,
  });

  static const String statusGenerated = 'Generated';
  static const String statusShared = 'Shared';

  final int? id;
  final int userId;
  final int warrantyId;
  final String claimNumber;
  final String issueDescription;
  final String generatedText;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isShared => status == statusShared;

  Map<String, Object?> toMap() {
    return <String, Object?>{
      if (id != null) 'id': id,
      'user_id': userId,
      'warranty_id': warrantyId,
      'claim_number': claimNumber,
      'issue_description': issueDescription,
      'generated_text': generatedText,
      'status': status,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory WarrantyClaim.fromMap(Map<String, Object?> map) {
    return WarrantyClaim(
      id: map['id'] as int?,
      userId: (map['user_id'] as num?)?.toInt() ?? 0,
      warrantyId: (map['warranty_id'] as num?)?.toInt() ?? 0,
      claimNumber: (map['claim_number'] as String?) ?? '',
      issueDescription: (map['issue_description'] as String?) ?? '',
      generatedText: (map['generated_text'] as String?) ?? '',
      status: (map['status'] as String?) ?? statusGenerated,
      createdAt:
          DateTime.tryParse((map['created_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
      updatedAt:
          DateTime.tryParse((map['updated_at'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  WarrantyClaim copyWith({
    int? id,
    int? userId,
    int? warrantyId,
    String? claimNumber,
    String? issueDescription,
    String? generatedText,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WarrantyClaim(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      warrantyId: warrantyId ?? this.warrantyId,
      claimNumber: claimNumber ?? this.claimNumber,
      issueDescription: issueDescription ?? this.issueDescription,
      generatedText: generatedText ?? this.generatedText,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
