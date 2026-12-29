// Tạo test/fixtures/battles.json: các trận chạy bằng luat.js gốc, để đối chiếu bản Dart.
// Chạy: node tool/build_battle_fixtures.js
const fs = require('fs');
const path = require('path');
const Module = require('module');

const SOURCE = path.join(__dirname, '../docs/goc/so-lieu');
const file = path.join(SOURCE, 'luat.js');
const code = fs.readFileSync(file, 'utf8').replace('all=[...X,...Y];', 'all=[...X,...Y];globalThis.units=all;');
const rules = new Module(file);
rules.filename = file;
rules.paths = [];
rules._compile(code, file);
const L = rules.exports;
const skills = require(path.join(SOURCE, 'kynang.json'));
const names = Object.keys(L.T);

let state = 20261229;
const next = n => {
  state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
  return Math.floor((state / 4294967296) * n);
};
const team = (level, boss) => {
  const pool = [...names];
  const slots = [1, 2, 3, 4, 5, 6, 7, 8, 9];
  return Array.from({ length: 1 + next(5) }, () => {
    const L = Math.max(1, level + next(7) - 3);
    const x = { n: pool.splice(next(pool.length), 1)[0], o: slots.splice(next(slots.length), 1)[0], L, s: 1 + next(5) };
    if (next(2)) x.do = { cong: next(400), thu: next(200), mau: next(3000), toc: next(12) };
    if (next(4) === 0) x.d = next(4);
    if (boss && next(2)) { x.k = 1.3; x.them = [{ nua: { hoi: 25, cong: 30 } }, { dau: { dgiap: 15 } }]; }
    return x;
  });
};
const rows = [];
for (let i = 0; i < 240; i++) {
  const level = 1 + next(120);
  const a = team(level, false), b = team(level, i % 3 === 0), seed = next(2 ** 31);
  L.gieo(seed);
  const r = L.tran(a, b, skills);
  rows.push({ seed, a, b, win: r.t === 1, round: r.v, hp: globalThis.units.map(u => +u.hp.toFixed(4)) });
}
const target = path.join(__dirname, '../test/fixtures/battles.json');
fs.mkdirSync(path.dirname(target), { recursive: true });
fs.writeFileSync(target, '[\n' + rows.map(r => JSON.stringify(r)).join(',\n') + '\n]\n');
console.log(rows.length, 'battles, wins', rows.filter(r => r.win).length, 'timeouts', rows.filter(r => r.round === 20).length);
