/// Ảnh nền vẽ cho game, cắt theo canvas.
enum GameBackground {
  city,
  camp,
  mountain,
  hall,
  courtyard,
  battlefield,
  room,
  night,
  bamboo;

  String get path => 'assets/backgrounds/$name.jpg';
}
