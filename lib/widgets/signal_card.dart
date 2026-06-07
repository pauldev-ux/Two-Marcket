import 'package:flutter/material.dart';
import '../models/trading_signal.dart';
import '../theme/app_theme.dart';

/// Tarjeta de señal estilo trading (modo oscuro / neón).
///
/// Estructura visual:
///   ◯  ACTIVO        STEP 100
///      DIRECCIÓN     VENTA   (rojo venta / turquesa compra)
///      RIESGO        X750
///
/// Reutilizable en la lista del admin y del usuario. [trailing] permite
/// añadir acciones (editar/eliminar) y [onTap] abre el detalle.
class SignalCard extends StatelessWidget {
  final TradingSignal signal;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SignalCard({
    super.key,
    required this.signal,
    this.onTap,
    this.trailing,
  });

  Color get _directionColor =>
      signal.isSell ? AppColors.danger : AppColors.neon;

  @override
  Widget build(BuildContext context) {
    final dirColor = _directionColor;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.neon.withValues(alpha: 0.45)),
            boxShadow: [
              BoxShadow(
                color: AppColors.neon.withValues(alpha: 0.12),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Ícono circular a la izquierda.
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: dirColor.withValues(alpha: 0.12),
                  border: Border.all(color: dirColor.withValues(alpha: 0.6)),
                ),
                child: Icon(
                  signal.isSell ? Icons.trending_down : Icons.trending_up,
                  color: dirColor,
                  size: 26,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Field(
                      label: 'ACTIVO',
                      value: signal.assetName,
                      valueColor: AppColors.textPrimary,
                    ),
                    const _Divider(),
                    _Field(
                      label: 'DIRECCIÓN',
                      value: signal.direction,
                      valueColor: dirColor,
                    ),
                    const _Divider(),
                    _Field(
                      label: 'RIESGO',
                      value: signal.risk,
                      valueColor: AppColors.neon,
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _Field({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 10,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 8),
      color: const Color(0xFF26323C),
    );
  }
}
