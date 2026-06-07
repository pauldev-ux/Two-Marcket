import 'package:flutter/material.dart';
import '../../models/sent_notification_batch.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/neon_card.dart';

/// Pestaña "Historial" del admin: envíos masivos realizados (Firestore).
class AdminHistoryScreen extends StatelessWidget {
  const AdminHistoryScreen({super.key});

  static String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}  ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SentNotificationBatch>>(
      stream: FirestoreService.instance.batchesStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.neon),
          );
        }
        final batches = snap.data ?? const [];
        if (batches.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.history, size: 64, color: AppColors.textMuted),
                SizedBox(height: 16),
                Text(
                  'Aún no has enviado notificaciones',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              ],
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(20),
          itemCount: batches.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _BatchCard(batch: batches[i]),
        );
      },
    );
  }
}

class _BatchCard extends StatelessWidget {
  final SentNotificationBatch batch;

  const _BatchCard({required this.batch});

  @override
  Widget build(BuildContext context) {
    final recipients = batch.recipientUsernames.join(', ');
    return NeonCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.campaign, color: AppColors.neon, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  batch.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.neon.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border:
                      Border.all(color: AppColors.neon.withValues(alpha: 0.5)),
                ),
                child: Text(
                  '${batch.recipientCount} dest.',
                  style: const TextStyle(
                    color: AppColors.neon,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            batch.body,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.schedule, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                AdminHistoryScreen._formatDate(batch.createdAt),
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.people, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Para: ${recipients.isEmpty ? '—' : recipients}',
                  style:
                      const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
