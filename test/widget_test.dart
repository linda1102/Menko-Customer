import 'package:flutter_test/flutter_test.dart';
import 'package:fe_customer/main.dart';

void main() {
  testWidgets('Aplikasi Customer MENKO dapat dibuka',
      (WidgetTester tester) async {
    await tester.pumpWidget(const CustomerApp());

    expect(find.byType(CustomerApp), findsOneWidget);
  });
}
