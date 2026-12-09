import 'package:flutter_test/flutter_test.dart';

import 'package:fabricio/main.dart';

void main() {
  testWidgets('App builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('USO DA CÂMERA'), findsOneWidget);
  });
}
