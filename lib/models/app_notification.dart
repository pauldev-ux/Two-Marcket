import 'package:cloud_firestore/cloud_firestore.dart';

/// Notificación individual recibida por un usuario, respaldada por
/// `notifications/{id}`. Cada envío masivo del admin genera una notificación
/// por usuario activo destinatario; todas comparten el mismo [batchId].
class AppNotification {
  final String id;
  final String batchId;
  final String title;
  final String body;
  final String receiverUid;
  final String receiverUsername;
  final String senderUid;
  final bool read;
  final DateTime? createdAt;

  AppNotification({
    required this.id,
    required this.batchId,
    required this.title,
    required this.body,
    required this.receiverUid,
    required this.receiverUsername,
    required this.senderUid,
    required this.read,
    this.createdAt,
  });

  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return AppNotification(
      id: (d['id'] as String?) ?? doc.id,
      batchId: (d['batchId'] as String?) ?? '',
      title: (d['title'] as String?) ?? '',
      body: (d['body'] as String?) ?? '',
      receiverUid: (d['receiverUid'] as String?) ?? '',
      receiverUsername: (d['receiverUsername'] as String?) ?? '',
      senderUid: (d['senderUid'] as String?) ?? '',
      read: (d['read'] as bool?) ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}
