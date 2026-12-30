// Sinh assets/data/store.json: gói nạp, thẻ, quỹ, Chiến Lệnh, VIP. Giá là đề
// xuất, tính bằng đồng. Chạy: node tool/build_store.js
const fs = require('fs');
const path = require('path');

const give = ({ vang, lenh, ngoc, dan, hoa, heroes, gear, ruong }) => ({
  ...(vang ? { gold: vang } : {}),
  ...(ngoc ? { jade: ngoc } : {}),
  ...(dan ? { breakthroughPill: dan } : {}),
  ...(lenh ? { recruitOrder: lenh } : {}),
  ...(hoa ? { ember: hoa } : {}),
  ...(ruong ? { gearChest: ruong } : {}),
  ...(heroes ? { heroes } : {}),
  ...(gear ? { gear } : {}),
});

// Thứ chặn người chơi là vàng và kinh nghiệm chứ không phải lượt rút, nên hai gói
// này tặng thêm mỗi ngày phần thu nhập bằng chừng này giờ treo máy.
const INCOME_HOURS = 3;

const products = [];
const sell = (id, kind, price, reward, more = {}) => products.push({ id, kind, price: price * 1000, reward: give(reward), ...more });

for (const [price, ngoc] of [[25, 300], [49, 620], [99, 1300], [249, 3400], [499, 7000], [999, 14500]]) {
  sell(`jade_${price}`, 'jade', price, { ngoc }, price === 249 ? { incomeHours: INCOME_HOURS } : {});
}
sell('card_month', 'monthCard', 49, { ngoc: 500 }, { incomeHours: INCOME_HOURS });
sell('card_life', 'lifeCard', 249, {});
sell('daily_small', 'daily', 12, { lenh: 1, dan: 10, vang: 10000 }, { name: 'Gói Ngày Nhỏ', limit: 1 });
sell('daily_big', 'daily', 25, { lenh: 3, dan: 20, vang: 30000 }, { name: 'Gói Ngày Lớn', limit: 1 });
sell('weekly_breakthrough', 'weekly', 49, { dan: 120, hoa: 60, vang: 60000 }, { name: 'Gói Tuần Đột Phá', limit: 2 });
sell('weekly_recruit', 'weekly', 99, { lenh: 18, ngoc: 600 }, { name: 'Gói Tuần Chiêu Mộ', limit: 2 });
// Gói phá ải: hạ trùm chương nào thì mở gói chương đó. Chương 1 còn đang được
// dẫn tay nên không mời mua. Đồ bên trong lớn dần theo giá nâng cấp.
for (let chapter = 2; chapter <= 20; chapter++) {
  sell(`stage_${chapter}`, 'stage', 49, {
    lenh: 6, dan: 60 + 12 * (chapter - 2), hoa: 20 + 4 * (chapter - 2), vang: 80000 + 20000 * (chapter - 2),
  }, { name: `Gói Phá Ải ${chapter}-15`, limit: 1, chapter });
}
sell('fund', 'fund', 129, {});
sell('pass', 'pass', 99, {});

// Quỹ: tổng 10.000 ngọc như bản 10 chương, chia lại cho 20 chương.
const fund = [300, 500, 700, 800, 1000, 1100, 1200, 1300, 1400, 1700]
  .map((ngoc, i) => ({ stage: (i + 1) * 2 * 15, reward: give({ ngoc }) }));

// Chiến Lệnh 30 cấp. Bảy cấp mốc theo bản vẽ, các cấp giữa chia phần còn lại để
// cả mùa miễn phí được 10 lệnh, 60 đan, 300 ngọc, 10 vạn vàng.
const FREE = { 1: { vang: 10000 }, 5: { dan: 10 }, 10: { lenh: 2 }, 15: { ngoc: 100 }, 20: { dan: 20 }, 25: { lenh: 3 }, 30: { ngoc: 200 } };
const PAID = { 1: { lenh: 2 }, 5: { dan: 30 }, 10: { ngoc: 300 }, 15: { lenh: 6 }, 20: { hoa: 30 }, 25: { ngoc: 400 }, 30: { heroes: ['ton_sach'] } };
const fill = (track, levels, reward) => levels.forEach(level => { track[level] = reward; });
fill(FREE, [3, 8, 13, 18, 23], { lenh: 1 });
fill(FREE, [6, 12, 17, 22, 27, 29], { dan: 5 });
fill(PAID, [3, 8, 13, 18, 23, 28], { lenh: 2 });
fill(PAID, [6, 12, 17, 22, 27, 29], { dan: 15 });
fill(PAID, [4, 9, 14, 19, 24], { ngoc: 60 });
fill(PAID, [7, 16, 26], { hoa: 10 });
Object.assign(PAID, { 2: { vang: 50000 }, 11: { vang: 70000 }, 21: { vang: 80000 } });
const track = (rows, rest) => Array.from({ length: 30 }, (_, i) => give(rows[i + 1] ?? rest));

const firstPay = [
  { price: 25, hero: 'quan_vu', days: [{ heroes: ['quan_vu'], vang: 50000 }, { lenh: 10, dan: 30 }, { gear: ['weapon_5'], hoa: 20 }] },
  { price: 99, hero: 'quan_vu', days: [{ heroes: ['quan_vu', 'quan_vu'], vang: 100000 }, { lenh: 15, dan: 60 }, { gear: ['armor_5', 'headgear_5'], hoa: 40 }] },
  { price: 249, hero: 'gia_cat_luong', days: [{ heroes: ['gia_cat_luong'], vang: 200000 }, { lenh: 30, dan: 120 }, { gear: ['weapon_7'], hoa: 80 }] },
];
const monthTotals = [
  [50, { lenh: 5 }], [150, { ruong: 5 }], [300, { heroes: ['ton_sach'] }], [700, { lenh: 20 }],
  [1500, { gear: ['weapon_7', 'headgear_7', 'armor_7', 'boots_7'] }], [3000, { heroes: ['chu_du', 'chu_du'] }],
];
// Quyền VIP chỉ cộng thêm. Bản vẽ có "quét lại tháp" và "trận x2" nhưng hai thứ
// đó đang miễn phí nên không khóa lại, thay bằng quyền khác.
const vip = [
  [50, { lenh: 2, ngoc: 50 }, { freeGift: 2 }],
  [150, { lenh: 3, ngoc: 150 }, { idleHours: 1 }],
  [300, { lenh: 5, dan: 20, ngoc: 300, vang: 50000 }, { idleHours: 2, towerTurns: 1 }],
  [500, { lenh: 8, dan: 30, ngoc: 400, vang: 80000 }, { arenaTurns: 1 }],
  [1000, { lenh: 12, dan: 50, ngoc: 600, vang: 120000 }, { goldPercent: 10 }],
  [2000, { lenh: 16, dan: 80, ngoc: 900, vang: 200000 }, { expPercent: 10 }],
  [4000, { lenh: 20, dan: 120, ngoc: 1200, vang: 300000 }, { idleHours: 4 }],
  [7000, { lenh: 25, dan: 160, ngoc: 1600, vang: 400000 }, { goldPercent: 20, towerTurns: 2 }],
  [12000, { lenh: 30, dan: 200, ngoc: 2000, vang: 500000 }, { weeklySr: 1 }],
  [20000, { lenh: 40, dan: 300, ngoc: 3000, vang: 800000 }, { chooseSsr: 1 }],
];

const store = {
  products,
  monthCard: { days: 30, jade: 80, idleHours: 2 },
  lifeCard: { jade: 40, towerTurns: 1 },
  incomeDays: 30,
  freeGift: give({ ngoc: 20, vang: 5000 }),
  stageOfferHours: 48,
  fund,
  pass: { days: 30, pointsPerLevel: 100, free: track(FREE, { vang: 7500 }), paid: track(PAID, {}) },
  firstPay: firstPay.map(({ price, hero, days }) => ({ price: price * 1000, hero, days: days.map(give) })),
  monthTotals: monthTotals.map(([price, reward]) => ({ price: price * 1000, reward: give(reward) })),
  vip: vip.map(([points, reward, perks]) => ({ points, reward: give(reward), perks })),
  freeVip: { quests: 20, perVideo: 10, videos: 3 },
  weeklySr: ['ma_sieu', 'hoang_trung', 'luc_ton', 'chu_thai', 'hoa_da'],
  limits: [200000, 500000, 1000000],
  adultAge: 18,
};
fs.writeFileSync(path.join(__dirname, '../assets/data/store.json'), JSON.stringify(store));

const sum = rows => rows.reduce((total, row) => {
  for (const [key, value] of Object.entries(row)) if (typeof value === 'number') total[key] = (total[key] ?? 0) + value;
  return total;
}, {});
console.log('quỹ', sum(fund.map(it => it.reward)), 'lệnh miễn phí', sum(store.pass.free), 'lệnh vàng', sum(store.pass.paid));
