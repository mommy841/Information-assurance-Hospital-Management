import 'package:flutter_test/flutter_test.dart';

import 'package:my_first_app/main.dart';
import 'package:my_first_app/utils/formatters.dart';

void main() {
  testWidgets('Careline Hospital opens first-time Admin setup', (tester) async {
    await tester.pumpWidget(const HospitalApp());

    await tester.pumpAndSettle();
    expect(find.text('Set up Careline Admin'), findsOneWidget);
    expect(find.text('Create Admin account'), findsOneWidget);
  });

  test('peso() formats amounts with thousands separators', () {
    expect(peso(500), '₱500');
    expect(peso(3500), '₱3,500');
    expect(peso(-200), '₱-200');
  });
}
