// Nhịp khó răng cưa: mấy ải đầu chương để xả, căng dần, trùm sát nút. Đọc số đo
// của test/pacing/stage_rhythm_test.dart (mỗi người chơi giả một tệp, chạy với
// SOLVE=true) rồi chỉnh scales.json cho tỉ lệ thắng lần đầu đúng mục tiêu.
//   node tool/campaign/rhythm.js đo-1.json đo-2.json ... && node tool/build_campaign.js
const fs = require('fs');
const path = require('path');
const { PER_CHAPTER, placeOf } = require('./curve.js');

// Với --first-try, số đo là của test/pacing/first_try_test.dart: người chơi biết
// tính đi liền tới khi kẹt nên tới ải 10 và trùm khi đội còn non. Chỉ nới hai ải
// đó, không siết ải nào.
//   node tool/campaign/rhythm.js --first-try đo-1.json ... && node tool/build_campaign.js
const isFirstTry = process.argv.includes('--first-try');
const FIRST_TRY = { 10: 0.6, 15: 0.43 };

const FILE = path.join(__dirname, 'scales.json');

// Tỉ lệ thắng lần đầu của người chơi miễn phí đúng tiến độ.
function targetOf(k, s) {
  const place = placeOf(s), chapter = Math.ceil(s / PER_CHAPTER);
  if (k === 0 && chapter === 1) return place === 15 ? 0.8 : 0.95;
  if (k === 0 && chapter === 2) return place === 15 ? 0.65 : place % 5 ? 0.95 : 0.91;
  if (place === 15) return 0.53;
  if (place === 14) return 0.93;
  if (place === 10) return 0.7;
  if (place === 5 || place > 10) return 0.8;
  return place < 5 ? 0.97 : 0.9;
}

// Tỉ lệ thắng giảm dần theo sức địch: tìm chỗ cắt mục tiêu.
function solve(points, target) {
  for (let i = 1; i < points.length; i++) {
    const [[a, high], [b, low]] = [points[i - 1], points[i]];
    if (high >= target && low < target) return a + ((b - a) * (high - target)) / (high - low);
  }
  return points[0][1] < target ? points[0][0] : points.at(-1)[0];
}

const scales = JSON.parse(fs.readFileSync(FILE));
const stages = new Map();
for (const file of process.argv.slice(2).filter(it => it !== '--first-try')) {
  for (const row of JSON.parse(fs.readFileSync(file))) {
    const key = `${row.k}:${row.s}`;
    stages.set(key, [...(stages.get(key) ?? []), row]);
  }
}
// Chương 1 và ải 2-1 cân theo người mới làm đúng ngón tay, xem NEWCOMER_EASE.
const LED = PER_CHAPTER + 1;
for (const rows of stages.values()) {
  const { k, s, grid } = rows[0];
  if (k === 0 && s <= LED) continue;
  const points = grid.map(({ x }, i) => [x, rows.reduce((sum, row) => sum + row.grid[i].win, 0) / rows.length]);
  const factor = isFirstTry
    ? Math.min(1, solve(points, FIRST_TRY[placeOf(s)]))
    : solve(points, targetOf(k, s));
  scales[k][s - 1] = +(scales[k][s - 1] * factor).toFixed(3);
}
fs.writeFileSync(FILE, `[${scales.map(row => JSON.stringify(row)).join(',\n')}]\n`);
