import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import 'admin_home_screen.dart';
import 'users_screen.dart';
import 'admin_signals_screen.dart';
import 'send_notification_screen.dart';
import 'admin_history_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  static const _titles = [
    'INICIO',
    'USUARIOS',
    'SEÑALES',
    'ENVIAR',
    'HISTORIAL',
  ];

  // Se reconstruye cada vez que se cambia de pestaña, así los datos
  // (métricas, listas) siempre se leen frescos del servicio local.
  Widget _buildBody() {
    switch (_index) {
      case 0:
        return const AdminHomeScreen();
      case 1:
        return const UsersScreen();
      case 2:
        return const AdminSignalsScreen();
      case 3:
        return SendNotificationScreen(onSent: () => setState(() {}));
      case 4:
        return const AdminHistoryScreen();
      default:
        return const AdminHomeScreen();
    }
  }

  // AuthGate detecta el cierre de sesión y vuelve al login automáticamente.
  Future<void> _logout() async {
    await AuthService.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        actions: [
          TextButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: AppColors.danger, size: 18),
            label: const Text(
              'Cerrar sesión',
              style: TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(child: _buildBody()),
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.neon.withValues(alpha: 0.18),
          labelTextStyle: WidgetStateProperty.all(
            const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? AppColors.neon
                  : AppColors.textMuted,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_alt_outlined),
              selectedIcon: Icon(Icons.people_alt),
              label: 'Usuarios',
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart),
              selectedIcon: Icon(Icons.show_chart),
              label: 'Señales',
            ),
            NavigationDestination(
              icon: Icon(Icons.campaign_outlined),
              selectedIcon: Icon(Icons.campaign),
              label: 'Enviar',
            ),
            NavigationDestination(
              icon: Icon(Icons.history),
              selectedIcon: Icon(Icons.history),
              label: 'Historial',
            ),
          ],
        ),
      ),
    );
  }
}
