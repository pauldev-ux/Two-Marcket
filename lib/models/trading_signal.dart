import 'package:cloud_firestore/cloud_firestore.dart';

/// Direcciones permitidas para una señal de trading.
class SignalDirection {
  static const String compra = 'COMPRA';
  static const String venta = 'VENTA';

  static const List<String> all = [compra, venta];
}

/// Modelo de señal de trading, respaldado por el documento Firestore
/// `signals/{id}`.
class TradingSignal {
  final String id;
  final String assetName; // Ej: STEP 100, BTCUSD, XAUUSD
  final String direction; // 'COMPRA' | 'VENTA'
  final String risk; // Ej: X300, X750, BAJO, MEDIO, ALTO (texto libre)
  final bool active;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String updatedBy;

  TradingSignal({
    required this.id,
    required this.assetName,
    required this.direction,
    required this.risk,
    this.active = true,
    this.createdAt,
    this.updatedAt,
    this.updatedBy = '',
  });

  bool get isBuy => direction == SignalDirection.compra;
  bool get isSell => direction == SignalDirection.venta;

  factory TradingSignal.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return TradingSignal(
      id: (d['id'] as String?) ?? doc.id,
      assetName: (d['assetName'] as String?) ?? '',
      direction: (d['direction'] as String?) ?? SignalDirection.compra,
      risk: (d['risk'] as String?) ?? '',
      active: (d['active'] as bool?) ?? true,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
      updatedBy: (d['updatedBy'] as String?) ?? '',
    );
  }
}
