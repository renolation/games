/// Bậc I đến IV của nâng cấp, vũ khí và đồ.
enum Tier {
  one,
  two,
  three,
  four;

  Tier? get next => this == four ? null : values[index + 1];
}
