/// Một cách xếp: ai đứng ô nào và ai mở màn.
class PuzzlePlan {
  const PuzzlePlan(this.slots, this.openerId);

  final Map<int, String> slots;
  final String? openerId;

  int? slotOf(String heroId) =>
      slots.entries.where((entry) => entry.value == heroId).firstOrNull?.key;
}
