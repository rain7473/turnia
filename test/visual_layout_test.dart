import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:turnia/ui/shared.dart';

import 'visual/gallery.dart' show galleryPage;

void main() {
  setUpAll(() => initializeDateFormatting('es'));
  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(480, 960), 1.3),
  ]) {
    testWidgets('12 pantallas con áreas seguras a $size y texto $scale', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      t.view.padding = const FakeViewPadding(top: 44, bottom: 24);
      addTearDown(t.view.reset);
      for (var n = 1; n <= 12; n++) {
        await t.pumpWidget(galleryPage(n, scale: scale));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: 'Cabecera $n');
        final pos = t
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        if (n == 5 || n == 7) {
          t.view.viewInsets = const FakeViewPadding(bottom: 275);
          await t.pumpAndSettle();
        }
        while (pos.extentAfter > 0.1) {
          pos.jumpTo(
            (pos.pixels + pos.viewportDimension * .85).clamp(
              0.0,
              pos.maxScrollExtent,
            ),
          );
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: 'Desplazamiento $n');
        }
        if (n == 5 || n == 7) {
          expect(
            find.byType(PrimaryButton).hitTestable(),
            findsWidgets,
            reason: 'Teclado en $n',
          );
          t.view.resetViewInsets();
          await t.pumpAndSettle();
        }
      }
    });
  }
}
