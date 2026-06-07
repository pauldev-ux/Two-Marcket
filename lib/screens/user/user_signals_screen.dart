import 'package:flutter/material.dart';
import '../../models/trading_signal.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/neon_card.dart';
import '../../widgets/signal_card.dart';

/// Pestaña "Señales" del usuario normal: solo lectura, en tiempo real.
///
/// El usuario ve las señales activas creadas por el administrador y puede tocar
/// una para ver el detalle. No puede crear, editar ni eliminar.
class UserSignalsScreen extends StatelessWidget {
  const UserSignalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final fs = FirestoreService.instance;

    return StreamBuilder<List<TradingSignal>>(
      stream: fs.activeSignalsStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.neon),
          );
        }
        final signals = snap.data ?? const [];
        if (signals.isEmpty) {
          return const Center(
            child: Text(
              'Aún no hay señales disponibles.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          itemCount: signals.length,
          separatorBuilder: (_, _) => const SizedBox(height: 14),
          itemBuilder: (context, i) {
            final s = signals[i];
            return SignalCard(
              signal: s,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SignalDetailScreen(signalId: s.id),
                ),
              ),
              trailing:
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
            );
          },
        );
      },
    );
  }
}

/// Detalle de una señal (solo lectura). Se suscribe al documento en Firestore,
/// así refleja en tiempo real cualquier modificación del admin.
class SignalDetailScreen extends StatelessWidget {
  final String signalId;

  const SignalDetailScreen({super.key, required this.signalId});

  String _formatDate(DateTime? d) {
    if (d == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('DETALLE DE SEÑAL')),
      body: SafeArea(
        child: StreamBuilder<TradingSignal?>(
          stream: FirestoreService.instance.signalStream(signalId),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.neon),
              );
            }
            final signal = snap.data;
            if (signal == null) {
              return const Center(
                child: Text(
                  'La señal ya no está disponible.',
                  style: TextStyle(color: AppColors.textMuted),
                ),
              );
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SignalCard(signal: signal),
                  const SizedBox(height: 16),
                  NeonCard(
                    child: Row(
                      children: [
                        const Icon(Icons.update,
                            color: AppColors.neon, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'ÚLTIMA ACTUALIZACIÓN',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 10,
                                  letterSpacing: 1.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatDate(signal.updatedAt),
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
