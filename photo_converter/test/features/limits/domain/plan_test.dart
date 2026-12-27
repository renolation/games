import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/limits/domain/entities/plan.dart';

void main() {
  test('writes the monthly price the way the store writes prices', () {
    for (final (price, raw, expected) in [
      (r'$5.99', 5.99, r'$0.50'),
      ('5,99 €', 5.99, '0,50 €'),
      ('₫99,000', 99000.0, '₫8,250'),
      ('99.000 ₫', 99000.0, '8.250 ₫'),
      ('¥900', 900.0, '¥75'),
      (r'US$1,299.00', 1299.0, r'US$108.25'),
      ('free', 0.0, null),
    ]) {
      final plan = Plan(kind: PlanKind.yearly, price: price, rawPrice: raw);
      expect(plan.pricePerMonth, expected, reason: price);
    }
  });
}
