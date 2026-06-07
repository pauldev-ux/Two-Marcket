import 'package:flutter/material.dart';
import '../../models/trading_signal.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/neon_button.dart';
import '../../widgets/signal_card.dart';

/// Pestaña "Señales" del administrador: lista, crea, edita y elimina señales
/// en Firestore (colección `signals`).
class AdminSignalsScreen extends StatefulWidget {
  const AdminSignalsScreen({super.key});

  @override
  State<AdminSignalsScreen> createState() => _AdminSignalsScreenState();
}

class _AdminSignalsScreenState extends State<AdminSignalsScreen> {
  final _fs = FirestoreService.instance;

  Future<void> _openEditor({TradingSignal? signal}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SignalEditorScreen(signal: signal)),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            signal == null ? 'Señal creada.' : 'Señal actualizada.',
          ),
        ),
      );
    }
  }

  Future<void> _delete(TradingSignal signal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.card,
        title: const Text('Eliminar señal'),
        content: Text('¿Eliminar la señal "${signal.assetName}"?'),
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
    if (confirm == true) {
      await _fs.deleteSignal(signal.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Señal eliminada.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: NeonButton(
            label: 'Crear nueva señal',
            icon: Icons.add_chart,
            onPressed: () => _openEditor(),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<TradingSignal>>(
            stream: _fs.signalsStream(),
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
                    'No hay señales. Crea la primera.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                itemCount: signals.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, i) {
                  final s = signals[i];
                  // Las señales inactivas se atenúan para distinguirlas (no son
                  // visibles para los usuarios).
                  return Opacity(
                    opacity: s.active ? 1 : 0.5,
                    child: SignalCard(
                      signal: s,
                      onTap: () => _openEditor(signal: s),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit,
                                color: AppColors.neon, size: 20),
                            tooltip: 'Editar',
                            onPressed: () => _openEditor(signal: s),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.danger, size: 20),
                            tooltip: 'Eliminar',
                            onPressed: () => _delete(s),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Formulario para crear (si [signal] es null) o editar una señal en Firestore.
class SignalEditorScreen extends StatefulWidget {
  final TradingSignal? signal;

  const SignalEditorScreen({super.key, this.signal});

  @override
  State<SignalEditorScreen> createState() => _SignalEditorScreenState();
}

class _SignalEditorScreenState extends State<SignalEditorScreen> {
  final _fs = FirestoreService.instance;
  late final TextEditingController _assetCtrl;
  late final TextEditingController _riskCtrl;
  late String _direction;
  late bool _active;
  String? _error;
  bool _saving = false;

  static const _riskSuggestions = [
    'X300',
    'X500',
    'X750',
    'BAJO',
    'MEDIO',
    'ALTO'
  ];

  bool get _isEdit => widget.signal != null;

  @override
  void initState() {
    super.initState();
    final s = widget.signal;
    _assetCtrl = TextEditingController(text: s?.assetName ?? '');
    _riskCtrl = TextEditingController(text: s?.risk ?? '');
    _direction = s?.direction ?? SignalDirection.compra;
    _active = s?.active ?? true;
  }

  @override
  void dispose() {
    _assetCtrl.dispose();
    _riskCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final asset = _assetCtrl.text.trim();
    final risk = _riskCtrl.text.trim();

    if (asset.isEmpty || risk.isEmpty) {
      setState(() => _error = 'Complete activo y riesgo.');
      return;
    }

    setState(() {
      _error = null;
      _saving = true;
    });

    final updatedBy = AuthService.instance.currentAppUser?.username ?? 'admin';

    try {
      if (_isEdit) {
        await _fs.updateSignal(
          id: widget.signal!.id,
          assetName: asset,
          direction: _direction,
          risk: risk,
          updatedBy: updatedBy,
          active: _active,
        );
      } else {
        await _fs.createSignal(
          assetName: asset,
          direction: _direction,
          risk: risk,
          updatedBy: updatedBy,
          active: _active,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'No se pudo guardar la señal. Intenta de nuevo.';
        _saving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'EDITAR SEÑAL' : 'NUEVA SEÑAL')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Label('ACTIVO'),
              const SizedBox(height: 8),
              TextField(
                controller: _assetCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Ej: STEP 100, BTCUSD, XAUUSD',
                  prefixIcon: Icon(Icons.candlestick_chart),
                ),
              ),
              const SizedBox(height: 22),
              const _Label('DIRECCIÓN'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _DirectionOption(
                      label: SignalDirection.compra,
                      color: AppColors.neon,
                      icon: Icons.trending_up,
                      selected: _direction == SignalDirection.compra,
                      onTap: () => setState(
                          () => _direction = SignalDirection.compra),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DirectionOption(
                      label: SignalDirection.venta,
                      color: AppColors.danger,
                      icon: Icons.trending_down,
                      selected: _direction == SignalDirection.venta,
                      onTap: () => setState(
                          () => _direction = SignalDirection.venta),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const _Label('RIESGO'),
              const SizedBox(height: 8),
              TextField(
                controller: _riskCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  hintText: 'Ej: X750, BAJO, MEDIO, ALTO',
                  prefixIcon: Icon(Icons.speed),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in _riskSuggestions)
                    ActionChip(
                      label: Text(r),
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: Color(0xFF26323C)),
                      labelStyle: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 12),
                      onPressed: () => setState(() => _riskCtrl.text = r),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              const _Label('ESTADO'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _active ? AppColors.neon : const Color(0xFF26323C),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _active ? Icons.visibility : Icons.visibility_off,
                      color: _active ? AppColors.neon : AppColors.textMuted,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _active
                            ? 'Activa (visible para los usuarios)'
                            : 'Inactiva (oculta para los usuarios)',
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 13),
                      ),
                    ),
                    Switch(
                      value: _active,
                      activeThumbColor: AppColors.neon,
                      inactiveThumbColor: AppColors.danger,
                      onChanged: (v) => setState(() => _active = v),
                    ),
                  ],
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
                      child: Text(_error!,
                          style: const TextStyle(
                              color: AppColors.danger, fontSize: 13)),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 28),
              NeonButton(
                label: _saving
                    ? 'Guardando...'
                    : (_isEdit ? 'Guardar cambios' : 'Crear señal'),
                icon: Icons.save,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textMuted,
        fontSize: 11,
        letterSpacing: 1.5,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _DirectionOption extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DirectionOption({
    required this.label,
    required this.color,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.12) : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? color : const Color(0xFF26323C),
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? color : AppColors.textMuted),
              const SizedBox(height: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? color : AppColors.textMuted,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
