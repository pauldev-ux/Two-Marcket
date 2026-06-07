import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/app_notification.dart';
import '../models/sent_notification_batch.dart';
import '../models/trading_signal.dart';

/// Acceso a Cloud Firestore. Colecciones:
///   users · signals · notifications · notification_batches
///
/// Para evitar índices compuestos durante el desarrollo, las consultas usan
/// como mucho un `orderBy` de un solo campo (o una sola igualdad) y el resto
/// del filtrado/orden se hace en memoria (los volúmenes de este MVP son bajos).
class FirestoreService {
  FirestoreService._internal();
  static final FirestoreService instance = FirestoreService._internal();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _signals =>
      _db.collection('signals');
  CollectionReference<Map<String, dynamic>> get _notifications =>
      _db.collection('notifications');
  CollectionReference<Map<String, dynamic>> get _batches =>
      _db.collection('notification_batches');

  // ------------------------------ Usuarios ------------------------------

  /// Usuarios NO eliminados (eliminación lógica), ordenados por username.
  Stream<List<AppUser>> usersStream() {
    return _users.snapshots().map((snap) {
      final list = snap.docs
          .map(AppUser.fromDoc)
          .where((u) => !u.deleted)
          .toList();
      list.sort((a, b) =>
          a.username.toLowerCase().compareTo(b.username.toLowerCase()));
      return list;
    });
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromDoc(doc);
  }

  Future<AppUser?> findByUsername(String username) async {
    final q = await _users
        .where('username', isEqualTo: username.trim())
        .limit(1)
        .get();
    if (q.docs.isEmpty) return null;
    return AppUser.fromDoc(q.docs.first);
  }

  Future<bool> usernameExists(String username) async =>
      (await findByUsername(username)) != null;

  Future<bool> anyAdminExists() async {
    final q =
        await _users.where('role', isEqualTo: UserRole.admin).limit(1).get();
    return q.docs.isNotEmpty;
  }

  /// Crea/actualiza el documento del usuario (id del doc = uid).
  Future<void> createUserDoc({
    required String uid,
    required String username,
    required String email,
    required String role,
    required bool active,
    String? createdBy,
  }) async {
    await _users.doc(uid).set({
      'uid': uid,
      'username': username.trim(),
      'email': email.trim(),
      'role': role,
      'active': active,
      'deleted': false,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
    });
  }

  Future<void> setUserActive(String uid, bool active) async {
    await _users.doc(uid).update({'active': active});
  }

  /// Eliminación lógica: marca el usuario como eliminado e inactivo. No borra
  /// el documento ni la cuenta de Firebase Auth.
  Future<void> softDeleteUser(String uid, String deletedByUid) async {
    await _users.doc(uid).update({
      'deleted': true,
      'active': false,
      'deletedAt': FieldValue.serverTimestamp(),
      'deletedBy': deletedByUid,
    });
  }

  /// Usuarios activos con rol 'user' y NO eliminados (destinatarios de envíos).
  Future<List<AppUser>> activeRecipients() async {
    final snap = await _users.where('role', isEqualTo: UserRole.user).get();
    return snap.docs
        .map(AppUser.fromDoc)
        .where((u) => u.active && !u.deleted)
        .toList();
  }

  // ------------------------------ Señales ------------------------------

  /// Todas las señales ordenadas por última actualización (admin).
  Stream<List<TradingSignal>> signalsStream() {
    return _signals.orderBy('updatedAt', descending: true).snapshots().map(
          (snap) => snap.docs.map(TradingSignal.fromDoc).toList(),
        );
  }

  /// Solo señales activas (vista de usuario), en tiempo real.
  Stream<List<TradingSignal>> activeSignalsStream() {
    return signalsStream()
        .map((list) => list.where((s) => s.active).toList());
  }

  Stream<TradingSignal?> signalStream(String id) {
    return _signals.doc(id).snapshots().map(
          (doc) => doc.exists ? TradingSignal.fromDoc(doc) : null,
        );
  }

  Future<void> createSignal({
    required String assetName,
    required String direction,
    required String risk,
    required String updatedBy,
    bool active = true,
  }) async {
    final ref = _signals.doc();
    await ref.set({
      'id': ref.id,
      'assetName': assetName.trim(),
      'direction': direction,
      'risk': risk.trim(),
      'active': active,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
    });
  }

  Future<void> updateSignal({
    required String id,
    required String assetName,
    required String direction,
    required String risk,
    required String updatedBy,
    required bool active,
  }) async {
    await _signals.doc(id).update({
      'assetName': assetName.trim(),
      'direction': direction,
      'risk': risk.trim(),
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
    });
  }

  Future<void> setSignalActive(String id, bool active) async {
    await _signals.doc(id).update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteSignal(String id) async {
    await _signals.doc(id).delete();
  }

  // --------------------------- Notificaciones ---------------------------

  /// Crea un batch y una notificación por cada usuario activo (rol 'user').
  /// Devuelve la cantidad de destinatarios.
  Future<int> sendToActiveUsers({
    required String title,
    required String body,
    required String senderUid,
    required String senderUsername,
  }) async {
    final recipients = await activeRecipients();
    if (recipients.isEmpty) return 0;

    final batchRef = _batches.doc();
    final writer = _db.batch();

    writer.set(batchRef, {
      'id': batchRef.id,
      'title': title.trim(),
      'body': body.trim(),
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': senderUsername,
      'recipientCount': recipients.length,
      'recipientUsernames': recipients.map((u) => u.username).toList(),
    });

    for (final u in recipients) {
      final notifRef = _notifications.doc();
      writer.set(notifRef, {
        'id': notifRef.id,
        'batchId': batchRef.id,
        'title': title.trim(),
        'body': body.trim(),
        'receiverUid': u.uid,
        'receiverUsername': u.username,
        'senderUid': senderUid,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await writer.commit();
    return recipients.length;
  }

  /// Notificaciones de un usuario, ordenadas en memoria por fecha desc.
  Stream<List<AppNotification>> notificationsForStream(String uid) {
    return _notifications.where('receiverUid', isEqualTo: uid).snapshots().map(
      (snap) {
        final list = snap.docs.map(AppNotification.fromDoc).toList();
        list.sort((a, b) {
          final ad = a.createdAt;
          final bd = b.createdAt;
          if (ad == null && bd == null) return 0;
          if (ad == null) return 1;
          if (bd == null) return -1;
          return bd.compareTo(ad);
        });
        return list;
      },
    );
  }

  Future<void> markNotificationRead(String id) async {
    await _notifications.doc(id).update({'read': true});
  }

  /// Historial de envíos masivos (admin), del más reciente al más antiguo.
  Stream<List<SentNotificationBatch>> batchesStream() {
    return _batches.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs.map(SentNotificationBatch.fromDoc).toList(),
        );
  }
}
