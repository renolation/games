enum PlanKind { lifetime, yearly, monthly }

/// A plan as the store describes it. Prices are never written in the app.
class Plan {
  const Plan({required this.kind, required this.price, required this.rawPrice});

  final PlanKind kind;

  /// Price with currency, formatted by the store.
  final String price;
  final double rawPrice;

  /// What a year costs per month, written the way the store writes [price].
  /// Null when that way is not understood.
  String? get pricePerMonth {
    final digits = RegExp(r'\d(?:[\d.,\s]*\d)?').firstMatch(price);
    if (digits == null) return null;
    final amount = digits[0]!;
    final cents = RegExp(r'([.,])\d{2}$').firstMatch(amount);
    final perMonth = rawPrice / 12;
    final String text;
    if (cents != null) {
      text = perMonth.toStringAsFixed(2).replaceFirst('.', cents[1]!);
    } else {
      final grouping = RegExp(r'[.,\s]').firstMatch(amount)?[0] ?? '';
      text = '${perMonth.round()}'.replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+$)'),
        (_) => grouping,
      );
    }
    return price.replaceRange(digits.start, digits.end, text);
  }
}
