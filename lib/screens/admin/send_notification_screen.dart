import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/neon_card.dart';

/// Pestaña "Enviar": envía una notificación a TODOS los usuarios activos
/// con rol 'user' (no al admin, no a inactivos) usando Firestore.
class SendNotificationScreen extends StatefulWidget {
  /// Se invoca tras un envío exitoso para refrescar métricas del shell.
  final VoidCallback? onSent;

  const SendNotificationScreen({super.key, this.onSent});

  @override
  State<SendNotificationScreen> createState() => _SendNotificationScreenState();
}

class _SendNotificationScreenState extends State<SendNotificationScreen> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _fs = FirestoreService.instance;

  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();

    if (title.isEmpty || body.isEmpty) {
      setState(() => _error = 'Complete título y contenido.');
      return;
    }

    setState(() {
      _error = null;
      _sending = true;
    });

    final sender = AuthService.instance.currentAppUser;

    try {
      final count = await _fs.sendToActiveUsers(
        title: title,
        body: body,
        senderUid: sender?.uid ?? '',
        senderUsername: sender?.username ?? 'admin',
      );

      if (!mounted) return;

      if (count == 0) {
        setState(() {
          _error = 'No hay usuarios activos para recibir la notificación.';
          _sending = false;
        });
        return;
      }

      _titleCtrl.clear();
      _bodyCtrl.clear();
      setState(() {
        _error = null;
        _sending = false;
      });
      widget.onSent?.call();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Notificación enviada a $count usuarios activos'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo enviar la notificación. Intenta de nuevo.';
        _sending = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: NeonCard(
        highlighted: true,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Icon(Icons.campaign, color: AppColors.neon),
                SizedBox(width: 10),
                Text(
                  'NUEVA NOTIFICACIÓN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.5,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _ActiveRecipientsInfo(),
            const SizedBox(height: 16),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Título',
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _bodyCtrl,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Mensaje / contenido',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.message_outlined),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.danger, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                          color: AppColors.danger, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            NeonButton(
              label: _sending ? 'Enviando...' : 'Enviar a activos',
              icon: Icons.send,
              onPressed: _sending ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}

/// Muestra en vivo la cantidad de usuarios activos (rol 'user') destinatarios.
class _ActiveRecipientsInfo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AppUser>>(
      stream: FirestoreService.instance.usersStream(),
      builder: (context, snap) {
        final count = (snap.data ?? const [])
            .where((u) => u.role == UserRole.user && u.active)
            .length;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.neonDim),
          ),
          child: Row(
            children: [
              const Icon(Icons.groups, color: AppColors.neon, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Se enviará a $count usuario(s) activo(s). '
                  'Los inactivos y el admin no la reciben.',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
