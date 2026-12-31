import 'package:flutter_test/flutter_test.dart';
import 'package:turnia/design_preview.dart';
import 'package:turnia/ui/material.dart';
import 'package:turnia/ui/design/tokens.dart';

void main() {
  for (final (size, scale) in [
    (const Size(320, 640), 2.0),
    (AppSpacing.reference, 1.0),
    (const Size(480, 900), 1.3),
  ]) {
    testWidgets('Preview $size con escala $scale y áreas seguras', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: const EdgeInsets.only(top: 32, bottom: 24),
              textScaler: TextScaler.linear(scale),
            ),
            child: const DesignPreview(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        t.getTopLeft(find.text('Sistema visual')).dy,
        greaterThanOrEqualTo(32),
      );
      expect(find.byType(NavigationBar), findsNothing);
      await t.scrollUntilVisible(
        find.text('Navegación · 79 %'),
        300,
        maxScrolls: 50,
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
