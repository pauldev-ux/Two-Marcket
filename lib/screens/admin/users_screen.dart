import 'package:flutter/material.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/neon_card.dart';
import 'create_user_screen.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final _fs = FirestoreService.instance;

  Future<void> _toggle(AppUser user) async {
    if (user.isPrimaryAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se puede inactivar al administrador principal.'),
        ),
      );
      return;
    }
    final newActive = !user.active;
    await _fs.setUserActive(user.uid, newActive);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${user.username} ahora está ${newActive ? 'ACTIVO' : 'INACTIVO'}',
        ),
      ),
    );
  }

  Future<void> _delete(AppUser user) async {
    if (user.isPrimaryAdmin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se puede eliminar al administrador principal.'),
        ),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Eliminar usuario'),
        content: Text(
          '¿Eliminar a "${user.username}"? Quedará inactivo y dejará de '
          'aparecer en la lista. No podrá iniciar sesión.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final adminUid = AuthService.instance.currentAppUser?.uid ?? '';
    await _fs.softDeleteUser(user.uid, adminUid);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Usuario "${user.username}" eliminado.')),
    );
  }

  Future<void> _createUser() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CreateUserScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: NeonButton(
            label: 'Crear nuevo usuario',
            icon: Icons.person_add_alt_1,
            onPressed: _createUser,
          ),
        ),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: _fs.usersStream(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: AppColors.neon),
                );
              }
              final users = snap.data ?? const [];
              if (users.isEmpty) {
                return const Center(
                  child: Text(
                    'No hay usuarios.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                itemCount: users.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) => _UserTile(
                  user: users[i],
                  onToggle: () => _toggle(users[i]),
                  onDelete: () => _delete(users[i]),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _UserTile extends StatelessWidget {
  final AppUser user;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _UserTile({
    required this.user,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = user.active ? AppColors.neon : AppColors.danger;
    return NeonCard(
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.surface,
            child: Icon(
              user.isAdmin ? Icons.shield : Icons.person,
              color: user.isAdmin ? AppColors.neon : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.username,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _Tag(
                      text: user.role.toUpperCase(),
                      color: user.isAdmin ? AppColors.neon : AppColors.textMuted,
                    ),
                    _Tag(
                      text: user.active ? 'ACTIVO' : 'INACTIVO',
                      color: statusColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (user.isPrimaryAdmin)
            const Tooltip(
              message: 'El admin principal no se puede inactivar ni eliminar',
              child: Icon(Icons.lock, color: AppColors.textMuted),
            )
          else
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Switch(
                  value: user.active,
                  activeThumbColor: AppColors.neon,
                  inactiveThumbColor: AppColors.danger,
                  onChanged: (_) => onToggle(),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      color: AppColors.danger),
                  tooltip: 'Eliminar usuario',
                  onPressed: onDelete,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color color;

  const _Tag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
