import 'package:flutter/material.dart';
import '../../models/app_notification.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/neon_card.dart';

/// Pestaña "Inicio" del usuario: bienvenida + últimas notificaciones (Firestore).
class UserHomeScreen extends StatelessWidget {
  const UserHomeScreen({super.key});

  static String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year}  ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentAppUser;
    final username = user?.username ?? '';

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Bienvenido a',
          style: TextStyle(color: AppColors.textMuted),
        ),
        const Text(
          'TWO MARKETS',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
            color: AppColors.neon,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Sesión: $username',
          style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 26),
        const Text(
          'ÚLTIMAS NOTIFICACIONES RECIBIDAS',
          style: TextStyle(
            letterSpacing: 1.5,
            fontWeight: FontWeight.bold,
            color: AppColors.textMuted,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        StreamBuilder<List<AppNotification>>(
          stream: FirestoreService.instance
              .notificationsForStream(user?.uid ?? ''),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.neon),
                ),
              );
            }
            final latest = (snap.data ?? const []).take(3).toList();
            if (latest.isEmpty) {
              return const _EmptyNotifications();
            }
            return Column(
              children: latest
                  .map((n) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _NotificationPreview(notification: n),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _NotificationPreview extends StatelessWidget {
  final AppNotification notification;

  const _NotificationPreview({required this.notification});

  @override
  Widget build(BuildContext context) {
    return NeonCard(
      highlighted: !notification.read,
      child: Row(
        children: [
          Icon(
            notification.read
                ? Icons.drafts_outlined
                : Icons.mark_email_unread,
            color: notification.read ? AppColors.textMuted : AppColors.neon,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notification.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  notification.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  UserHomeScreen._formatDate(notification.createdAt),
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return NeonCard(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: const Column(
        children: [
          Icon(Icons.notifications_off_outlined,
              size: 48, color: AppColors.textMuted),
          SizedBox(height: 12),
          Text(
            'Sin notificaciones por ahora',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Cuando el administrador envíe una señal, aparecerá aquí.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
