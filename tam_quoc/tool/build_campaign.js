// Tạo assets/data/stages.json và assets/data/economy.json từ các bảng trong docs/goc/so-lieu.
// Chạy: node tool/build_campaign.js
const fs = require('fs');
const path = require('path');

const SOURCE = path.join(__dirname, '../docs/goc/so-lieu');
// bado.js đọc he3.json theo thư mục đang đứng.
process.chdir(SOURCE);
const economy = require(path.join(SOURCE, 'kinhte.js'));
const levels = require(path.join(SOURCE, 'bado.js'));

const slug = name => name.replace(/Đ/g, 'D').replace(/đ/g, 'd')
  .normalize('NFD').replace(/[\u0300-\u036f]/g, '').toLowerCase().split(/\s+/).join('_');
const write = (name, data) =>
  fs.writeFileSync(path.join(__dirname, '../assets/data', name), JSON.stringify(data) + '\n');

// Tên từng ải, tự đặt theo cốt truyện của chương.
const NAMES = [
  ['Cổng Làng Bỏ Hoang', 'Giếng Đầu Thôn', 'Đường Vào Vườn Đào', 'Kho Lúa Bị Chiếm', 'Cầu Gỗ Phía Tây', 'Bến Đò Cũ', 'Rừng Tre Sau Thành', 'Dốc Đá Trắng', 'Trước Cổng An Thành', 'Giữ Vườn Đào'],
  ['Trạm Gác Khăn Vàng', 'Cánh Đồng Lúa Cháy', 'Lò Nước Phép', 'Đồi Cờ Vàng', 'Kho Lương Của Giặc', 'Ngã Ba Bãi Lau', 'Trại Tiền Phong', 'Đàn Tế Gọi Mưa', 'Vòng Vây Đại Trại', 'Đại Trại Trương Giác'],
  ['Khói Ngoài Lạc Dương', 'Cửa Thành Phía Đông', 'Phố Chợ Đổ Nát', 'Đoàn Dân Dời Đô', 'Cầu Đá Sông Lạc', 'Xưởng Đúc Tiền', 'Ngự Uyển Hoang', 'Hành Lang Hoàng Cung', 'Thềm Điện Lửa', 'Điện Của Đổng Trác'],
  ['Chân Ải Hổ Lao', 'Đồn Canh Khe Núi', 'Doanh Trại Hoa Hùng', 'Bãi Đá Lăn', 'Chuồng Ngựa Chiến', 'Tường Thành Thấp', 'Lầu Tên Phía Nam', 'Cửa Ải Thứ Nhất', 'Cửa Ải Thứ Hai', 'Ngựa Đỏ Trên Ải'],
  ['Trạm Thu Thuế', 'Khúc Sông Giới Tuyến', 'Đường Buôn Bị Chặn', 'Quán Trọ Ven Rừng', 'Thành Đất Nhỏ', 'Bến Thuyền Buôn', 'Đèo Gió Ngược', 'Trại Lính Đánh Thuê', 'Hành Lang Đêm', 'Người Giữ Cửa'],
  ['Bờ Nam Sông Hoàng', 'Đồn Bạch Mã', 'Bến Diên Tân', 'Gò Cát Trống Trận', 'Tháp Bắn Tên', 'Hào Nước Quan Độ', 'Lối Tắt Trong Sương', 'Đoàn Xe Lương', 'Kho Lương Ô Sào', 'Đại Doanh Viên Thiệu'],
  ['Đường Lên Núi', 'Suối Ngập Mưa', 'Lều Cỏ Thứ Nhất', 'Rừng Thông Tuyết', 'Dấu Giày Trên Tuyết', 'Lều Cỏ Thứ Hai', 'Khe Núi Bị Chặn', 'Cửa Sinh Cửa Tử', 'Lòng Trận Bát Môn', 'Phá Trận Tào Nhân'],
  ['Bến Phàn Khẩu', 'Đoàn Thuyền Trinh Sát', 'Bãi Lau Trong Sương', 'Thuyền Cỏ Mượn Tên', 'Xích Sắt Nối Thuyền', 'Đài Cầu Gió', 'Trại Thủy Quân', 'Mũi Thuyền Lửa', 'Bờ Bắc Rực Cháy', 'Kỳ Hạm Của Tào Tháo'],
  ['Cửa Vào Đất Thục', 'Sạn Đạo Trên Vách', 'Kho Gạo Dưới Núi', 'Trại Trương Cáp', 'Sông Hán Đêm Trăng', 'Đỉnh Núi Đối Diện', 'Đường Hành Quân Gấp', 'Hàng Rào Bị Đốt', 'Sườn Núi Định Quân', 'Đỉnh Định Quân'],
  ['Cửa Khẩu Kinh Châu', 'Thuyền Khách Áo Trắng', 'Trại Ven Rừng', 'Bảy Trăm Dặm Doanh', 'Suối Cạn Mùa Khô', 'Gió Đổi Hướng', 'Rừng Bắt Lửa', 'Đường Lui Mã Yên', 'Bờ Sông Tro Tàn', 'Lửa Của Lục Tốn'],
];

const DIFFICULTIES = ['normal', 'hard', 'nightmare'];
const RESOURCE = { vang: 'gold', kn: 'exp', dan: 'breakthroughPill', lenh: 'recruitOrder', ngoc: 'jade', hoa: 'ember' };

// Ải 1-1 đánh bằng ba tướng cấp 1, ải 1-6 đánh ngay sau khi học treo máy: theo
// đúng hướng dẫn thì phải thắng chắc.
const NEWCOMER_EASE = { 1: 0.8, 6: 0.92 };

// Rương rơi khi qua ải: ải thứ 5 và ải trùm rơi rương trang bị, còn lại rương ải.
const chests = (k, s) => s % 5 === 0 ? { gearChest: k + 1 } : { stageChest: k + 1 };

const stage = (k, s) => {
  const ease = k === 0 ? NEWCOMER_EASE[s] ?? 1 : 1;
  const boss = economy.CHUONG[Math.ceil(s / 10) - 1][1];
  const gift = levels.thuong(k, s);
  const reward = {};
  for (const [from, to] of Object.entries(RESOURCE)) if (gift[from]) reward[to] = gift[from];
  Object.assign(reward, chests(k, s));
  // Món đầu tiên, để học cách mặc đồ.
  if (k === 0 && s === 4) reward.gear = ['weapon_1'];
  return {
    // Mỗi địch: mã tướng, ô đứng, cấp, hệ số máu và công.
    enemies: levels.dich(k, s).map(x => [slug(x.n), x.o, x.L, +(x.k * ease).toFixed(3)]),
    ...(s % 10 === 0 ? { boss: slug(boss) } : {}),
    reward,
    ...(gift.manh ? { ssrShards: gift.manh } : {}),
  };
};
const hundred = Array.from({ length: 100 }, (_, i) => i + 1);
write('stages.json', {
  chapters: economy.CHUONG.map(([name], i) => ({ name, stages: NAMES[i] })),
  difficulties: Object.fromEntries(DIFFICULTIES.map((name, k) => [name, hundred.map(s => stage(k, s))])),
});

// Thưởng tiến độ: chương 1-2 theo canvas, từ chương 3 thưởng ở ải 3, 5, 8 và 10.
const milestone = (stage, recruitOrder, breakthroughPill, jade) =>
  ({ stage, reward: { recruitOrder, breakthroughPill, jade } });
const MILESTONES = [
  milestone(5, 1, 5, 50), milestone(10, 2, 10, 100),
  milestone(13, 2, 12, 100), milestone(15, 2, 15, 120), milestone(18, 3, 18, 150), milestone(20, 5, 25, 300),
];
for (let c = 3; c <= 10; c++) {
  const at = (c - 1) * 10, pill = 8 + 4 * c;
  MILESTONES.push(milestone(at + 3, 3, pill, 150), milestone(at + 5, 3, pill + 3, 150),
    milestone(at + 8, 3, pill + 6, 150), milestone(at + 10, 5, pill + 13, 300));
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
    goldPerMinute: [30, 1], expPerMinute: [28, 0.93], pillPerHour: [1.2, 0.045],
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
  // Bậc trang bị rơi ra theo chương Thường đang đánh, theo mốc phẩm trong kinhte.js.
  gearTiers: [[1, 2], [2, 3], [3, 4], [3, 4], [4, 5], [5, 6], [5, 6], [6, 7], [7, 8], [7, 8]],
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
