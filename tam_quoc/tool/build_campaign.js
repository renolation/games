// Tạo assets/data/stages.json và assets/data/economy.json từ các bảng trong docs/goc/so-lieu.
// Chạy: node tool/build_campaign.js
const fs = require('fs');
const path = require('path');

const { economy, CHAPTERS, PER_CHAPTER, COUNT, chapterOf, placeOf, isBoss, isGuard, keptFrom, squad } =
  require('./campaign/curve.js');
const SCALES = require('./campaign/scales.json');

const SOURCE = path.join(__dirname, '../docs/goc/so-lieu');
// bado.js đọc he3.json theo thư mục đang đứng.
process.chdir(SOURCE);
const levels = require(path.join(SOURCE, 'bado.js'));

const slug = name => name.replace(/Đ/g, 'D').replace(/đ/g, 'd')
  .normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().split(/\s+/).join('_');
const write = (name, data) =>
  fs.writeFileSync(path.join(__dirname, '../assets/data', name), JSON.stringify(data) + '\n');

const DIFFICULTIES = ['normal', 'hard', 'nightmare'];
const RESOURCE = { vang: 'gold', kn: 'exp', dan: 'breakthroughPill', lenh: 'recruitOrder', ngoc: 'jade', hoa: 'ember' };

// Ải 1-1 đánh bằng ba tướng cấp 1, ải 1-6 đánh ngay sau khi học treo máy: theo
// đúng hướng dẫn thì phải thắng chắc.
const NEWCOMER_EASE = { 1: 0.8, 6: 0.92, 7: 0.95, 8: 0.95, 9: 0.93, 12: 0.93, 14: 0.88, 15: 0.78, 16: 0.98, 25: 0.9, 75: 0.93, 150: 0.95 };

// Phần máu của địch: ải thường xong trong nửa phút, trùm lâu hơn. Bớt máu thì
// tool/campaign/rhythm.js tăng công cho đủ khó. Chín ải dẫn tay giữ nguyên.
const vigorOf = (k, s) => (k === 0 && s <= 9 ? 1 : isBoss(s) ? 0.42 : isGuard(s) ? 0.32 : 0.27);

// Phần thưởng lần đầu qua ải: [Thường, Khó, Ác Mộng]. Chín ải đầu giữ đúng số đã
// thử với người mới. Vàng, kinh nghiệm và đan lớn theo số ải đã đi được.
const RICHER = [1, 2, 3.5];
function gift(k, s) {
  const base = economy.thuong(s);
  if (k === 0 && s <= 9) return base;
  const place = placeOf(s), isFree = Math.ceil(s / PER_CHAPTER) === 1;
  const of = (boss, guard, other) => (isBoss(s) ? boss : isGuard(s) ? guard : other)[k];
  const small = place % 2 === 1 || isFree ? 1 : 0;
  return {
    vang: Math.round(base.vang * RICHER[k] / 100) * 100,
    kn: Math.round(base.kn * RICHER[k] / 100) * 100,
    dan: Math.round((2 + Math.floor(s / 8) + (place % 5 === 0 ? 4 : 0)) * RICHER[k]),
    lenh: of([3, 3, 5], [2, 2, 3], [small, small, small]),
    ngoc: of([100, 200, 300], [50, 80, 80], place % 2 === 0 || isFree ? [10, 20, 20] : [0, 0, 0]),
    hoa: (place % 2 === 0 ? 2 : 0) * Math.max(1, k) + (k > 0 ? 1 : 0),
    manh: of([0, 5, 10], [0, 0, 0], [0, 0, 0]),
  };
}

// Quà lần đầu dồn khoảng sáu phần mười vào ải 5, 10, 14, 15; tổng cả chương giữ
// nguyên. Ải 14 nặng đồ nâng cấp để kịp mạnh lên trước trùm. Chương 1 mức Thường
// giữ số đã thử với người mới.
const SUPPLY = { 5: 0.1, 10: 0.14, 14: 0.2, 15: 0.16 }, TREASURE = { 5: 0.12, 10: 0.14, 14: 0.08, 15: 0.26 };
const WEIGHTS = { vang: SUPPLY, kn: SUPPLY, dan: SUPPLY, hoa: SUPPLY, lenh: TREASURE, ngoc: TREASURE };
const STEPS = { vang: 100, kn: 100, ngoc: 5 };
const chapterGifts = new Map();
function giftOf(k, s) {
  const chapter = Math.ceil(s / PER_CHAPTER), key = `${k}:${chapter}`;
  if (k === 0 && chapter === 1) return gift(k, s);
  if (!chapterGifts.has(key)) {
    const first = (chapter - 1) * PER_CHAPTER + 1;
    const given = Array.from({ length: PER_CHAPTER }, (_, i) => gift(k, first + i));
    for (const [item, weights] of Object.entries(WEIGHTS)) {
      const step = STEPS[item] ?? 1;
      const total = given.reduce((sum, it) => sum + (it[item] ?? 0), 0) / step;
      const rest = (1 - Object.values(weights).reduce((a, b) => a + b)) / (PER_CHAPTER - 4);
      // Cộng dồn rồi mới làm tròn để tổng cả chương không lệch.
      let share = 0, paid = 0;
      given.forEach((it, i) => {
        share += weights[i + 1] ?? rest;
        const upTo = Math.round(total * share);
        it[item] = (upTo - paid) * step;
        paid = upTo;
      });
    }
    chapterGifts.set(key, given);
  }
  return chapterGifts.get(key)[placeOf(s) - 1];
}

// Mỗi chương Thường có một thứ mới khi hạ trùm. Chương 1, 2, 10 mở tính năng và
// trần cấp nên không cần thêm; từ chương 11 ba chương góp đủ mảnh một tướng.
const JOINS = { 3: 'thai_van_co', 4: 'hoang_cai', 5: 'tuan_uc', 6: 'truong_cap', 7: 'tu_ma_huy', 8: 'lo_tuc', 9: 'phap_chinh' };
const PIECES = ['khuong_duy', 'manh_hoach', 'luc_ton'];
function novelty(k, s) {
  const chapter = s / PER_CHAPTER;
  if (k > 0 || !isBoss(s)) return {};
  if (JOINS[chapter]) return { heroes: [JOINS[chapter]] };
  return chapter > 10 && chapter < CHAPTERS.length ? { shards: { [PIECES[Math.floor((chapter - 11) / 3)]]: 10 } } : {};
}

// Rương rơi khi qua ải: tướng canh ải và trùm rơi rương trang bị, còn lại rương ải.
const chests = (k, s) => (isBoss(s) || isGuard(s) ? { gearChest: k + 1 } : { stageChest: k + 1 });

const stage = (k, s) => {
  const kept = keptFrom(k, s);
  const ease = k === 0 ? NEWCOMER_EASE[s] ?? 1 : 1;
  const enemies = kept ? economy.dich(kept) : squad(k, s, SCALES[k][s - 1]);
  const given = giftOf(k, s);
  const reward = {};
  for (const [from, to] of Object.entries(RESOURCE)) if (given[from]) reward[to] = given[from];
  Object.assign(reward, chests(k, s), novelty(k, s));
  // Món đầu tiên, để học cách mặc đồ.
  if (k === 0 && s === 4) reward.gear = ['weapon_1'];
  return {
    // Mỗi địch: mã tướng, ô đứng, cấp, hệ số máu và công.
    enemies: enemies.map(x => [slug(x.n), x.o, x.L, +(x.k * ease).toFixed(3)]),
    ...(vigorOf(k, s) < 1 ? { vigor: vigorOf(k, s) } : {}),
    ...(isBoss(s) ? { boss: slug(chapterOf(s).boss) } : {}),
    reward,
    // Trùm cuối mức Thường cho 10 mảnh SSR tự chọn.
    ...(given.manh || (k === 0 && s === COUNT) ? { ssrShards: given.manh || 10 } : {}),
  };
};
const numbers = Array.from({ length: COUNT }, (_, i) => i + 1);
write('stages.json', {
  chapters: CHAPTERS.map(({ name, stages }) => ({ name, stages })),
  difficulties: Object.fromEntries(DIFFICULTIES.map((name, k) => [name, numbers.map(s => stage(k, s))])),
});

// Thưởng tiến độ: chương 1 ở mỗi ải thứ năm, từ chương 2 bốn mốc mỗi chương.
const milestone = (stage, recruitOrder, breakthroughPill, jade) =>
  ({ stage, reward: { recruitOrder, breakthroughPill, jade } });
const MILESTONES = [
  milestone(5, 1, 5, 50), milestone(10, 2, 10, 50), milestone(15, 2, 10, 100),
  milestone(18, 2, 12, 100), milestone(22, 2, 15, 120), milestone(26, 3, 18, 150), milestone(30, 5, 25, 300),
];
for (let c = 3; c <= CHAPTERS.length; c++) {
  const at = (c - 1) * PER_CHAPTER, pill = 8 + 4 * c;
  MILESTONES.push(milestone(at + 3, 2, pill, 100), milestone(at + 7, 2, pill + 3, 100),
    milestone(at + 11, 3, pill + 6, 150), milestone(at + 15, 5, pill + 13, 300));
}

const GEAR = {
  weapon: ['Kiếm Sắt', 'Đao Thép', 'Thương Bạc', 'Đao Ròng', 'Song Kích', 'Trường Mâu', 'Kiếm Báu', 'Đao Rồng'],
  headgear: ['Mũ Vải', 'Mũ Đồng', 'Mũ Sắt', 'Mũ Ngù', 'Mũ Hổ', 'Mũ Vân', 'Mũ Vàng', 'Mũ Rồng'],
  armor: ['Giáp Da', 'Giáp Đồng', 'Giáp Vảy', 'Giáp Lưới', 'Giáp Hổ', 'Giáp Vân', 'Giáp Vàng', 'Giáp Rồng'],
  boots: ['Giày Vải', 'Giày Da', 'Hài Sắt', 'Hài Lưới', 'Hài Hổ', 'Hài Vân', 'Hài Vàng', 'Hài Rồng'],
};
const POWER = [120, 134, 228, 255, 312, 349, 408, 457];
const PER_SLOT = { weapon: 1, headgear: 3.58, armor: 0.4, boots: 0.025 };
const QUALITY = ['green', 'green', 'blue', 'blue', 'purple', 'purple', 'orange', 'orange'];
const FORGE_EMBER = [4, 8, 12, 16, 24, 28, 36, 44];
const FORGE_GOLD = [2000, 3000, 8000, 10000, 24000, 30000, 60000, 80000];
const SELL_GOLD = [500, 800, 1600, 2000, 6000, 8000, 20000, 25000];

const all = Array.from({ length: 179 }, (_, i) => i + 1);
write('economy.json', {
  start: {
    gold: 3000, jade: 100, exp: 3000,
    heroes: ['hoang_trung', 'tieu_kieu'],
  },
  // Giá để từ cấp i+1 lên cấp kế.
  levelGold: all.map(levels.giaV).map(Math.round),
  levelExp: all.map(levels.giaK).map(Math.round),
  breakthroughs: [...economy.DOTPHA, ...levels.DP2].map(([from, to, pills, ember, gold]) => ({ from, to, pills, ember, gold })),
  starCopies: economy.TANGSAO.slice(0, 4).map(row => row[2]),
  // Mức đầu và phần thêm cho mỗi ải đã qua. Ải mỗi độ khó tính một hệ số như trong bado.js.
  idle: {
    goldPerMinute: [34, 0.36], expPerMinute: [31, 0.33], pillPerHour: [1.2, 0.02],
    stageWeight: { normal: 1, hard: 1, nightmare: 1.2 }, chestPerHour: 1, hours: 8,
    // Mở treo máy thì kho có sẵn 2 giờ.
    startHours: 2,
  },
  // Rương: vàng và kinh nghiệm bằng chừng này phút treo máy, rồi thử từng dòng
  // riêng theo phần trăm. Số tự đặt để đội 5 người đủ đồ sau khoảng một tuần.
  chests: {
    stageChest: {
      minutes: 10,
      rolls: [
        { chance: 60, reward: { breakthroughPill: 1 } }, { chance: 40, reward: { ember: 1 } },
        { chance: 15, reward: { blueprint: 1 } }, { chance: 12, shards: 2 }, { chance: 20, gear: true },
      ],
    },
    gearChest: { minutes: 0, rolls: [{ chance: 100, gear: true }, { chance: 50, reward: { blueprint: 1 } }] },
  },
  // Bậc trang bị rơi ra theo chương Thường đang đánh; từ chương 10 là bậc cao nhất.
  gearTiers: [[1, 2], [2, 3], [3, 4], [3, 4], [4, 5], [5, 6], [5, 6], [6, 7], [6, 7],
    ...Array(CHAPTERS.length - 9).fill([7, 8])],
  // Mảnh rơi từ rương: phần trăm theo bậc tướng. Ghép đủ số mảnh thì được tướng.
  shardOdds: { ssr: 10, sr: 30, r: 60 },
  shardsPerHero: { ssr: 40, sr: 30, r: 20, n: 10 },
  // Bán đồ đã cường hóa thì trả lại một nửa vàng cường hóa.
  enhanceRefund: 50,
  // Tỉ lệ theo phần trăm. Mốc 100 lượt và thời hạn tâm điểm là số tự đặt.
  recruit: {
    rates: { ssr: 2, sr: 10, r: 33, n: 55 }, pity: 50, orderJade: 150, focusShare: 50, focusDays: 10,
    firstSingle: ['truong_phi'], firstTen: ['trieu_van', 'quach_gia'],
    focus: ['chu_du', 'trieu_van', 'tao_thao', 'gia_cat_luong', 'dieu_thuyen', 'quan_vu'],
    milestone: { draws: 100, reward: { ssrShard: 20, recruitOrder: 5 } },
  },
  milestones: MILESTONES,
  gear: Object.entries(GEAR).flatMap(([slot, names]) => names.map((name, i) => ({
    id: `${slot}_${i + 1}`, slot, name, quality: QUALITY[i], power: Math.round(POWER[i] * PER_SLOT[slot]),
    ember: FORGE_EMBER[i], blueprints: Math.ceil((i + 1) / 2), gold: FORGE_GOLD[i], sell: SELL_GOLD[i],
  }))),
  enhanceGold: Array.from({ length: 20 }, (_, i) => economy.giaCH(i)),
});
