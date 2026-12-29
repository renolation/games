// Cấp địch và chỗ khó dễ của từng ải. Dùng chung cho bộ cân số và bộ sinh dữ liệu.
const path = require('path');

const SOURCE = path.join(__dirname, '../../docs/goc/so-lieu');
const rules = require(path.join(SOURCE, 'luat.js'));
const economy = require(path.join(SOURCE, 'kinhte.js'));
const CHAPTERS = require('./chapters.js');

const PER_CHAPTER = 15;
const COUNT = CHAPTERS.length * PER_CHAPTER;

const at = (points, x) => {
  for (let i = 1; i < points.length; i++) {
    const [[a, b], [c, d]] = [points[i - 1], points[i]];
    if (x <= c) return b + ((d - b) * (x - a)) / (c - a);
  }
  return points.at(-1)[1];
};

// Thường dừng dưới cấp 100 tới hết chương 12, là lúc mở trần 180.
const LEVELS = [
  [[1, 1], [9, 18], [15, 20], [16, 22], [30, 37], [45, 47], [60, 55], [75, 62], [90, 68], [105, 74],
    [120, 79], [135, 84], [150, 88], [165, 92], [180, 96], [240, 115], [300, 134]],
  [[1, 57], [90, 86], [150, 106], [300, 156]],
  [[1, 108], [300, 178]],
];
const levelOf = (k, s) => Math.round(at(LEVELS[k], s));

const chapterOf = s => CHAPTERS[Math.ceil(s / PER_CHAPTER) - 1];
const placeOf = s => ((s - 1) % PER_CHAPTER) + 1;
const isBoss = s => placeOf(s) === 15;
const isGuard = s => placeOf(s) === 5 || placeOf(s) === 10;

// 1-1 tới 1-9 giữ đúng địch đã thử với người mới; trùm chương 1 là trùm 1-10 cũ
// và 2-1 là 2-1 cũ, vì hướng dẫn dẫn thẳng tới đó.
const KEPT = { 15: 10, 16: 11 };
const keptFrom = (k, s) => (k > 0 ? null : s <= 9 ? s : KEPT[s] ?? null);

const BOSS_SCALE = 1.2, LAST_BOSS_SCALE = 1.35, GUARD_SCALE = 1.15;
// Trùm Khó có Nổi Giận, trùm Ác Mộng thêm Hộ Trận, như trong bado.js.
const RAGE = { nua: { cong: 30, hoi: 25 } }, GUARD = { dau: { dgiap: 15 } };

function squad(k, s, scale) {
  const { boss, troops } = chapterOf(s);
  const size = isBoss(s) ? 4 : 5, picked = [];
  for (let i = s * 3; picked.length < size; i++) {
    const name = troops[i % troops.length];
    if (!picked.includes(name) || i > s * 3 + troops.length) picked.push(name);
  }
  if (isBoss(s)) picked.unshift(boss);
  const strong = isBoss(s) ? (s === COUNT ? LAST_BOSS_SCALE : BOSS_SCALE) : isGuard(s) ? GUARD_SCALE : 1;
  return rules.xep(picked.map((n, i) => ({
    n, L: levelOf(k, s), k: scale * (i === 0 ? strong : 1),
    ...(isBoss(s) && i === 0 && k > 0 ? { them: k === 1 ? [RAGE] : [RAGE, GUARD] } : {}),
  })));
}

module.exports = {
  rules, economy, CHAPTERS, PER_CHAPTER, COUNT, at, levelOf, chapterOf, placeOf, isBoss, isGuard, keptFrom, squad,
};
