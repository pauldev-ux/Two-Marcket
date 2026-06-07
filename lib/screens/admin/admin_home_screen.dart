import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import '../../models/sent_notification_batch.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/neon_card.dart';

class AdminHomeScreen extends StatelessWidget {
  const AdminHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService.instance;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Panel administrador',
          style: TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 2),
        const Text(
          'TWO MARKETS',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: 2,
            color: AppColors.neon,
          ),
        ),
        const SizedBox(height: 24),
        StreamBuilder<List<AppUser>>(
          stream: fs.usersStream(),
          builder: (context, usersSnap) {
            final users = usersSnap.data ?? const [];
            final total = users.length;
            final active = users.where((u) => u.active).length;
            final inactive = total - active;

            return StreamBuilder<List<SentNotificationBatch>>(
              stream: fs.batchesStream(),
              builder: (context, batchSnap) {
                final sent = (batchSnap.data ?? const []).length;
                final cards = [
                  _MetricCard(
                    label: 'USUARIOS TOTALES',
                    value: '$total',
                    icon: Icons.groups,
                    color: AppColors.neon,
                  ),
                  _MetricCard(
                    label: 'ACTIVOS',
                    value: '$active',
                    icon: Icons.check_circle,
                    color: AppColors.neon,
                  ),
                  _MetricCard(
                    label: 'INACTIVOS',
                    value: '$inactive',
                    icon: Icons.block,
                    color: AppColors.danger,
                  ),
                  _MetricCard(
                    label: 'NOTIF. ENVIADAS',
                    value: '$sent',
                    icon: Icons.campaign,
                    color: AppColors.neon,
                  ),
                ];
                // Altura fija por tarjeta (mainAxisExtent) para que el contenido
                // nunca desborde, sin importar el ancho de la pantalla.
                return GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    mainAxisExtent: 132,
                  ),
                  children: cards,
                );
              },
            );
          },
        ),
        const SizedBox(height: 24),
        NeonCard(
          child: Row(
            children: const [
              Icon(Icons.tips_and_updates, color: AppColors.neon),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Usa la pestaña "Enviar" para notificar a todos los usuarios '
                  'activos a la vez.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return NeonCard(
      borderColor: color,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          // FittedBox: el número grande se ajusta y nunca desborda.
          Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 1,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
