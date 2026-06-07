import 'package:cloud_firestore/cloud_firestore.dart';

/// Roles disponibles en la aplicación.
class UserRole {
  static const String admin = 'admin';
  static const String user = 'user';
}

/// Usuario de la aplicación, respaldado por el documento de Firestore
/// `users/{uid}` (el id del documento es el uid de Firebase Auth).
class AppUser {
  final String uid;
  final String username;
  final String email;
  final String role; // 'admin' | 'user'
  final bool active;
  final bool deleted;
  final DateTime? createdAt;
  final String? createdBy;
  final DateTime? deletedAt;
  final String? deletedBy;

  AppUser({
    required this.uid,
    required this.username,
    required this.email,
    required this.role,
    required this.active,
    this.deleted = false,
    this.createdAt,
    this.createdBy,
    this.deletedAt,
    this.deletedBy,
  });

  bool get isAdmin => role == UserRole.admin;

  /// El admin principal es el que tiene username == 'admin'. Nunca se inactiva
  /// ni se elimina.
  bool get isPrimaryAdmin => username.toLowerCase() == 'admin';

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return AppUser(
      uid: (d['uid'] as String?) ?? doc.id,
      username: (d['username'] as String?) ?? '',
      email: (d['email'] as String?) ?? '',
      role: (d['role'] as String?) ?? UserRole.user,
      active: (d['active'] as bool?) ?? true,
      deleted: (d['deleted'] as bool?) ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      createdBy: d['createdBy'] as String?,
      deletedAt: (d['deletedAt'] as Timestamp?)?.toDate(),
      deletedBy: d['deletedBy'] as String?,
    );
  }
}
