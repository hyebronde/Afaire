import assert from 'node:assert/strict';
import * as S from '../public/js/sim.js';
let pass = 0; const ok = (n, f) => { f(); pass++; console.log('PASS', n); };
const T0 = 1_700_000_000_000, MIN = 60000;
ok('new game: park Lv.1, ฿1,500, earning ฿20/min', () => { const g = S.newGame(T0); assert.equal(g.park, 1); assert.equal(g.money, 1500); assert.equal(S.totalRate(g), 20); assert.equal(S.capacity(g), 3); });
ok('coins pile up and are collected once; 8 hour cap', () => {
  const g = S.newGame(T0); S.accrue(g, T0 + 10 * MIN); assert.equal(S.collect(g, 'park'), 200); assert.equal(S.collect(g, 'park'), 0);
  const h = S.newGame(T0); S.accrue(h, T0 + 24 * 60 * MIN); assert.equal(Math.round(h.pending.park), 20 * 480);
});
ok('a clock moved back adds nothing', () => { const g = S.newGame(T0); S.accrue(g, T0 + 5 * MIN); const p = g.pending.park; S.accrue(g, T0 + 2 * MIN); assert.equal(g.pending.park, p); });
ok('save/reload keeps everything; old v2 save starts fresh', () => {
  const g = S.newGame(T0); S.accrue(g, T0 + 3 * MIN); const r = S.deserialize(S.serialize(g)); assert.equal(r.pending.park, g.pending.park); assert.equal(r.park, 1);
  assert.equal(S.deserialize(JSON.stringify({ v: 2, money: 5 })), null);
});
ok('expanding the park: cost, money check, +฿10/min, +1 dog, items unlock', () => {
  const g = S.newGame(T0); assert.match(S.expand(g, T0), /เงินไม่พอ/); assert.match(S.canUpgrade(g, 'seats'), /ปลดล็อก/);
  g.money = 2400; assert.equal(S.expand(g, T0), null); assert.equal(g.park, 2); assert.equal(g.money, 0); assert.equal(S.totalRate(g), 30); assert.equal(S.capacity(g), 4);
  g.money = 99999; assert.equal(S.canUpgrade(g, 'seats'), null); assert.match(S.canUpgrade(g, 'pool'), /Lv\.6/);
});
ok('park stops at Lv.12', () => { const g = S.newGame(T0); g.money = 1e9; for (let i = 0; i < 15; i++) S.expand(g, T0); assert.equal(g.park, 12); assert.match(S.canExpand(g), /ใหญ่สุด/); });
ok('new dogs visit only from their park level', () => {
  const g = S.newGame(T0); assert.equal(S.dogsAvailable(g).length, 6); g.park = 3; assert.equal(S.dogsAvailable(g).length, 17); g.park = 8; assert.equal(S.dogsAvailable(g).length, 38); g.park = 12; assert.equal(S.dogsAvailable(g).length, 42);
});
ok('mud without a bath costs 2 satisfaction', () => {
  const g = S.newGame(T0); g.park = 5; g.money = 1e7; const s0 = S.satisfaction(g); S.upgrade(g, 'mud', T0); assert.equal(S.satisfaction(g), s0 + 5 - 2); S.upgrade(g, 'bath', T0); assert.equal(S.satisfaction(g), s0 + 5 + 8);
});
ok('upgrade with too little money changes nothing', () => { const g = S.newGame(T0); g.money = 100; const b = JSON.stringify(g); assert.match(S.upgrade(g, 'shade', T0), /เงินไม่พอ/); assert.equal(JSON.stringify(g), b); });
ok('daily missions: three a day, reward once, bonus after all three', () => {
  const g = S.newGame(T0); assert.equal(g.daily.ids.length, 3); assert.equal(new Set(g.daily.ids).size, 3);
  const id = g.daily.ids[0]; assert.equal(S.claimDaily(g, id, T0), id === 'd_sat' ? 'ยังทำไม่ครบ' : 'ยังทำไม่ครบ');
  for (const k of ['d_collect', 'd_visit', 'd_upgrade', 'd_play', 'd_sit']) g.daily.prog[k] = 9; g.satBonus = 40;
  for (const i of g.daily.ids) assert.equal(S.claimDaily(g, i, T0), null);
  assert.equal(S.claimDaily(g, id, T0), 'รับไปแล้ว'); const m = g.money; assert.equal(S.claimDailyBonus(g), null); assert.ok(g.money > m); assert.ok(S.claimDailyBonus(g));
});
ok('a new day brings new missions', () => { const g = S.newGame(T0); g.daily.claimed = ['x']; S.refreshDaily(g, T0 + 26 * 60 * MIN); assert.deepEqual(g.daily.claimed, []); });
ok('stories: Ruby first, the next one waits for its park level', () => {
  const g = S.newGame(T0); assert.ok(S.storyReady(g, T0 + MIN)); S.choose(g, 1, T0 + MIN); S.choose(g, 0, T0 + 7 * MIN); const m = g.money; S.choose(g, 0, T0 + 11 * MIN);
  assert.equal(g.money, m + 500); assert.equal(S.currentStory(g).key, 'kuri'); assert.ok(!S.storyReady(g, T0 + 60 * MIN)); g.park = 2; assert.ok(S.storyReady(g, T0 + 60 * MIN));
});
ok('story choice that buys an item fails cleanly without money', () => { const g = S.newGame(T0); g.money = 10; const b = JSON.stringify(g); assert.ok(S.choose(g, 0, T0 + MIN)); assert.equal(JSON.stringify(g), b); });
ok('to-do: park levels count', () => { const g = S.newGame(T0); assert.ok(!S.todoDoneNow(g, 'park2')); g.park = 2; assert.ok(S.todoDoneNow(g, 'park2')); });
console.log(`\n${pass} tests passed`);
