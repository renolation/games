// Nhịp chơi: nhân thêm vào sức địch đã cân. Đội mẫu chỉ so tướng với tướng; người
// chơi thật còn có đồ giám, duyên, quà trùm ngày, vượt quan và phái tướng, nên từ
// chương 3 địch phải mạnh hơn đội mẫu. Số lấy từ test/pacing với 12 người chơi giả.
const { at, isBoss } = require('./curve.js');

const PACE = [
  [[30, 1], [60, 1.1], [90, 1.2], [150, 1.33], [200, 1.33], [240, 1.28], [300, 1.28]],
  [[1, 1.19]],
  [[1, 1.18]],
];

// Những ải Thường mà nhiều người chơi giả đứng lại cả tuần.
const WALLS = {
  135: 0.95, 139: 0.94, 146: 0.92, 147: 0.95, 148: 0.95, 149: 0.94, 150: 0.94, 166: 0.93, 168: 0.95, 171: 0.96,
  174: 0.95, 209: 0.96, 210: 0.92, 241: 0.92, 242: 0.93, 243: 0.9, 245: 0.94, 246: 0.88, 250: 0.92, 270: 0.9,
  271: 0.88, 272: 0.94, 274: 0.9, 275: 0.92, 280: 0.88, 281: 0.92, 282: 0.89, 283: 0.92, 285: 0.87, 286: 0.93,
  288: 0.91, 290: 0.92, 291: 0.95, 292: 0.95, 293: 0.94, 294: 0.95, 295: 0.9, 297: 0.93, 299: 0.9, 300: 0.95,
};

function ease(k, s) {
  if (k) return s >= 165 && isBoss(s) ? 0.93 : 1;
  return (s >= 165 && isBoss(s) ? 0.97 : 1) * (WALLS[s] ?? (s > 270 && s <= 285 ? 0.95 : 1));
}

// Từ chương 11 mức Thường, làm đều không được đẩy ải nào khó hơn số đo gốc.
module.exports = (k, smoothed, measured) => smoothed.map((scale, i) => {
  const s = i + 1, base = k || i < 150 ? scale : Math.min(scale, measured[i]);
  return +(base * at(PACE[k], Math.max(PACE[k][0][0], s)) * ease(k, s)).toFixed(3);
});
