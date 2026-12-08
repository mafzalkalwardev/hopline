import 'package:flutter_test/flutter_test.dart';
import 'package:hopline/main.dart';

void main() {
  testWidgets('placeholder shell builds', (tester) async {
    await tester.pumpWidget(const HoplinePlaceholder());
    expect(find.text('Hopline'), findsOneWidget);
  });
}
