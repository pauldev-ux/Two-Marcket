import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'admin/admin_shell.dart';
import 'user/user_shell.dart';

/// Punto de entrada de navegación. Escucha el estado de sesión de Firebase
/// Auth y enruta según el rol y el estado activo del usuario.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  static const _loading = Scaffold(
    body: Center(child: CircularProgressIndicator(color: AppColors.neon)),
  );

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: AuthService.instance.authStateChanges,
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return _loading;
        }

        final firebaseUser = authSnap.data;
        if (firebaseUser == null) {
          AuthService.instance.currentAppUser = null;
          return const LoginScreen();
        }

        // Hay sesión: resolvemos el perfil de Firestore para decidir destino.
        return FutureBuilder<AppUser?>(
          future: AuthService.instance.resolveProfile(firebaseUser),
          builder: (context, profileSnap) {
            if (profileSnap.connectionState == ConnectionState.waiting) {
              return _loading;
            }

            final profile = profileSnap.data;

            // Sin perfil, inactivo o eliminado -> cerrar sesión y al login.
            if (profile == null || !profile.active || profile.deleted) {
              AuthService.instance.signOut();
              return _loading;
            }

            return profile.isAdmin ? const AdminShell() : const UserShell();
          },
        );
      },
    );
  }
}
