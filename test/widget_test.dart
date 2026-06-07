// Smoke test de la app TWO MARKETS.
//
// La app real arranca con AuthGate, que depende de Firebase (requiere
// inicialización nativa no disponible en un test unitario sencillo). Por eso
// aquí probamos un widget puro de la capa visual, sin tocar Firebase.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:alerta_admin/theme/app_theme.dart';
import 'package:alerta_admin/widgets/neon_button.dart';

void main() {
  testWidgets('NeonButton muestra su etiqueta en mayúsculas',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: NeonButton(label: 'Entrar', icon: Icons.login, onPressed: () {}),
        ),
      ),
    );

    expect(find.text('ENTRAR'), findsOneWidget);
  });
}
