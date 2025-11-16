import 'package:cloud_firestore/cloud_firestore.dart';

class User {
  final String uid;
  final String email;
  final String? name;
  final String? lastName;
  final String? photoUrl;
  final String? country;
  final DateTime? birthDate;
  final bool consentTerms;
  final bool consentPrivacy;
  final bool consentkarbs2;
  final bool isEmailVerified;
  final String role;
  final String? gender;
  final bool? usesInsulin;
  final double insulinRatio;
  final double correctionFactor;
  final double targetGlucose;
  final double maxInsulinDose;
  final DateTime createdAt;

  User({
    required this.uid,
    required this.email,
    this.name,
    this.lastName,
    this.photoUrl,
    this.country,
    this.birthDate,
    this.consentTerms = false,
    this.consentPrivacy = false,
    this.consentkarbs2 = false,
    this.isEmailVerified = false,
    this.role = 'user',
    this.gender,
    this.usesInsulin,
    this.insulinRatio = 10.0,
    this.correctionFactor = 50.0,
    this.targetGlucose = 100.0,
    this.maxInsulinDose = 10.0,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'name': name,
      'lastName': lastName,
      'photoUrl': photoUrl,
      'country': country,
      'birthDate': birthDate != null ? Timestamp.fromDate(birthDate!) : null,
      'consentTerms': consentTerms,
      'consentPrivacy': consentPrivacy,
      'consentkarbs2': consentkarbs2,
      'isEmailVerified': isEmailVerified,
      'role': role,
      'gender': gender,
      'usesInsulin': usesInsulin,
      'insulinRatio': insulinRatio,
      'correctionFactor': correctionFactor,
      'targetGlucose': targetGlucose,
      'maxInsulinDose': maxInsulinDose,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastUpdated': FieldValue.serverTimestamp(),
    };
  }

  factory User.fromFirestore(Map<String, dynamic> data) {
    return User(
      uid: data['uid'] ?? '',
      email: data['email'] ?? '',
      name: data['name'],
      lastName: data['lastName'],
      photoUrl: data['photoUrl'],
      country: data['country'],
      birthDate: (data['birthDate'] as Timestamp?)?.toDate(),
      consentTerms: data['consentTerms'] ?? false,
      consentPrivacy: data['consentPrivacy'] ?? false,
      consentkarbs2: data['consentkarbs2'] ?? false,
      isEmailVerified: data['isEmailVerified'] as bool? ?? false,
      role: data['role'] ?? 'user',
      gender: data['gender'],
      usesInsulin: data['usesInsulin'] as bool?,
      insulinRatio: (data['insulinRatio'] as num?)?.toDouble() ?? 15.0,
      correctionFactor: (data['correctionFactor'] as num?)?.toDouble() ?? 50.0,
      targetGlucose: (data['targetGlucose'] as num?)?.toDouble() ?? 100.0,
      maxInsulinDose: (data['maxInsulinDose'] as num?)?.toDouble() ?? 10.0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  User copyWith({
    String? email,
    String? name,
    String? lastName,
    String? photoUrl,
    String? country,
    DateTime? birthDate,
    bool? consentTerms,
    bool? consentPrivacy,
    bool? isEmailVerified,
    String? role,
    String? gender,
    bool? usesInsulin,
    double? insulinRatio,
    double? correctionFactor,
    double? targetGlucose,
    double? maxInsulinDose,
  }) {
    return User(
      uid: uid,
      email: email ?? this.email,
      name: name ?? this.name,
      lastName: lastName ?? this.lastName,
      photoUrl: photoUrl ?? this.photoUrl,
      country: country ?? this.country,
      birthDate: birthDate ?? this.birthDate,
      consentTerms: consentTerms ?? this.consentTerms,
      consentPrivacy: consentPrivacy ?? this.consentPrivacy,
      consentkarbs2: consentkarbs2 ?? this.consentkarbs2,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      role: role ?? this.role,
      gender: gender ?? this.gender,
      usesInsulin: usesInsulin ?? this.usesInsulin,
      insulinRatio: insulinRatio ?? this.insulinRatio,
      correctionFactor: correctionFactor ?? this.correctionFactor,
      targetGlucose: targetGlucose ?? this.targetGlucose,
      maxInsulinDose: maxInsulinDose ?? this.maxInsulinDose,
      createdAt: createdAt,
    );
  }

  bool isAdmin() => role == 'admin';

  @override
  String toString() {
    return 'User(uid: $uid, email: $email, name: $name, role: $role)';
  }
}
