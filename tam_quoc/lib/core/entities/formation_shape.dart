/// Sáu trận hình, mỗi trận hình cho năm ô được đứng. Ô của Ngự Thủ và Phong Thỉ
/// là phỏng đoán, chờ đối chiếu.
enum FormationShape {
  gale([2, 5, 7, 8, 9]),
  bastion([1, 2, 3, 5, 8]),
  thunder([2, 4, 5, 6, 8]),
  crane([1, 3, 5, 7, 9]),
  guard([1, 3, 4, 6, 8]),
  arrow([2, 4, 6, 7, 9]);

  const FormationShape(this.slots);

  final List<int> slots;
}
