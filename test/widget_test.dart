import 'package:campusfree/presentation/campusfree_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('muestra la aplicación inicial sin errores', (tester) async {
    await tester.pumpWidget(const CampusFreeApp());

    expect(find.text('CampusFree'), findsOneWidget);
    expect(
      find.textContaining('La creación de grupos y la carga de horarios'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
