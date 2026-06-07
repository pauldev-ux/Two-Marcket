import 'package:cloud_firestore/cloud_firestore.dart';

/// Registro de un envío masivo del administrador, respaldado por
/// `notification_batches/{id}` (para el historial admin).
class SentNotificationBatch {
  final String id;
  final String title;
  final String body;
  final DateTime? createdAt;
  final String createdBy;
  final int recipientCount;
  final List<String> recipientUsernames;

  SentNotificationBatch({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.createdBy,
    required this.recipientCount,
    required this.recipientUsernames,
  });

  factory SentNotificationBatch.fromDoc(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    final names = (d['recipientUsernames'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        <String>[];
    return SentNotificationBatch(
      id: (d['id'] as String?) ?? doc.id,
      title: (d['title'] as String?) ?? '',
      body: (d['body'] as String?) ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      createdBy: (d['createdBy'] as String?) ?? '',
      recipientCount: (d['recipientCount'] as int?) ?? names.length,
      recipientUsernames: names,
    );
  }
}
