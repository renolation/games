// Cân sức địch từng ải theo đội mẫu cùng cấp, ghi ra scales.json. Đổi cấp địch,
// đội địch hay luật trận thì chạy lại: node tool/campaign/balance.js (vài phút).
const fs = require('fs');
const path = require('path');
const { Worker, isMainThread, parentPort, workerData } = require('worker_threads');
const { rules, economy, COUNT, at, levelOf, isBoss, isGuard, squad } = require('./curve.js');
const pace = require('./pace.js');
const SKILLS = require('./../../docs/goc/so-lieu/kynang.json');

const TEAMS = 90, BATTLES = 4;

// Đội mẫu đúng nhịp: thấp hơn địch 3 cấp, sao và đồ theo cấp. Tướng quý tăng dần
// chứ không nhảy bậc, để độ khó không dựng đứng ở một ải.
let seed = 99;
const random = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const heroes = Object.entries(rules.T);
const pick = (role, ranks) => {
  const pool = heroes.filter(([, [, rank, r]]) => r === role && ranks.includes(rank));
  return pool[Math.floor(random() * pool.length)][0];
};
const team = level => {
  const ranks = random() < (level - 28) / 45 ? ['SSR', 'SR', 'SR'] : level < 20 ? ['R', 'N'] : ['SR', 'R'];
  const names = new Set(['Thủ', 'Công', 'Mưu', 'Trợ', random() < 0.5 ? 'Thủ' : 'Công'].map(role => pick(role, ranks)));
  while (names.size < 5) names.add(pick('Công', ['R', 'SR']));
  return [...names];
};
const STARS = [[20, 1], [30, 1.8], [47, 2.7], [63, 3.2], [84, 3.9], [100, 4.4], [130, 5]];
const ENHANCE = [[10, 0], [38, 5], [63, 9], [84, 14], [100, 17], [125, 20]];
const care = enemyLevel => {
  const quality = enemyLevel < 24 ? 'Lục' : enemyLevel < 56 ? 'Lam' : enemyLevel < 77 ? 'Tím' : 'Cam';
  const gear = economy.doTB(quality, Math.round(at(ENHANCE, Math.max(10, enemyLevel))));
  const stars = at(STARS, Math.max(20, enemyLevel));
  return n => ({ n, L: Math.max(1, enemyLevel - 3), s: stars, do: gear });
};

function balance(k, s) {
  rules.gieo(s * 7 + k);
  seed = 99 + s * 31 + k;
  const level = levelOf(k, s), equip = care(level);
  const teams = Array.from({ length: TEAMS }, () => rules.xep(team(level).map(equip)));
  const target = isBoss(s) ? (k ? 0.62 : 0.7) : isGuard(s) ? 0.74 : 0.8;
  let low = 0.4, high = 3.5;
  for (let i = 0; i < 9; i++) {
    const middle = (low + high) / 2, enemy = squad(k, s, middle);
    let wins = 0;
    for (const allies of teams) for (let b = 0; b < BATTLES; b++) wins += rules.tran(allies, enemy, SKILLS).t;
    if (wins / (TEAMS * BATTLES) > target) low = middle; else high = middle;
  }
  return +((low + high) / 2).toFixed(3);
}

// Đội mẫu bốc ngẫu nhiên nên đội địch có thầy thuốc hay cùng phe được hệ số rất
// khác đội bên cạnh, thành bức tường với người chơi đội mạnh. Kéo lực chiến của
// từng ải về gần mức chung của vùng quanh nó để đường khó đi lên đều.
const PULL = 0.75, REACH = 22;
function smooth(k, scales) {
  const power = scales.map((scale, i) => squad(k, i + 1, scale)
    .reduce((sum, x) => sum + rules.lucChien(rules.chiso(x.n, x.L)) * x.k, 0));
  return scales.map((scale, i) => {
    let total = 0, weight = 0;
    for (let j = Math.max(0, i - REACH); j <= Math.min(COUNT - 1, i + REACH); j++) {
      // Sức địch lớn dần theo ải, nên so với đường thẳng qua vùng đó.
      const w = 1 - Math.abs(i - j) / (REACH + 1);
      total += w * Math.log(power[j]);
      weight += w;
    }
    // Hai đầu bản đồ chỉ có láng giềng một phía, kéo vào là sai mức.
    const isEdge = i < REACH || i >= COUNT - 5;
    // Trùm 5-15 nằm đúng trần cấp 50, để nguyên thì nhiều người đứng lại cả tuần.
    const extra = !k && i === 74 ? 0.9 : isBoss(i + 1) ? 1.02 : 1;
    // Quãng 5-1 tới 6-15 là lúc đội dừng ở trần cấp 50-60, nên nới cho người mới;
    // từ 13-1 thì tướng bậc cao lên rất chậm.
    const ease = !k && i >= 60 && i < 90 ? 0.94 : !k && i >= 180 ? 0.97 : 1;
    return isEdge ? scale : +(scale * ((Math.exp(total / weight) * extra * ease) / power[i]) ** PULL).toFixed(3);
  });
}

if (isMainThread) {
  const jobs = [0, 1, 2].flatMap(k => Array.from({ length: COUNT }, (_, i) => [k, i + 1]));
  const scales = [0, 1, 2].map(() => Array(COUNT).fill(0));
  const size = 8;
  let left = size;
  for (let w = 0; w < size; w++) {
    new Worker(__filename, { workerData: jobs.filter((_, i) => i % size === w) })
      .on('message', ([k, s, scale]) => { scales[k][s - 1] = scale; })
      .on('error', error => { throw error; })
      .on('exit', () => {
        if (--left) return;
        scales.forEach((row, k) => { scales[k] = pace(k, smooth(k, row), row); });
        fs.writeFileSync(path.join(__dirname, 'scales.json'), `[${scales.map(row => JSON.stringify(row)).join(',\n')}]\n`);
        console.log(scales.map(row => row.filter((_, i) => i % 5 === 4).join(' ')).join('\n\n'));
      });
  }
} else {
  for (const [k, s] of workerData) parentPort.postMessage([k, s, balance(k, s)]);
}
