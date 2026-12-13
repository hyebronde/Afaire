import assert from 'node:assert/strict';
import * as S from '../../js/sim.js';
let pass = 0; const ok = (n, f) => { f(); pass++; console.log('PASS', n); };
const T0 = 1_700_000_000_000, MIN = 60000;
ok('starts at ฿1,500 earning ฿20/min from the lawn', () => { const g = S.newGame(T0); assert.equal(g.money, 1500); assert.equal(S.totalRate(g), 20); });
ok('coins pile up above the zone, collected once', () => {
  const g = S.newGame(T0); S.accrue(g, T0 + 10 * MIN); assert.equal(Math.round(g.pending.park), 200);
  assert.equal(S.collect(g, 'park'), 200); assert.equal(g.money, 1700); assert.equal(S.collect(g, 'park'), 0); assert.equal(g.money, 1700);
});
ok('offline pile stops at 8 hours', () => { const g = S.newGame(T0); S.accrue(g, T0 + 24 * 60 * MIN); assert.equal(Math.round(g.pending.park), 20 * 480); });
ok('accruing twice at the same moment adds nothing; a clock moved back adds nothing', () => {
  const g = S.newGame(T0); S.accrue(g, T0 + 5 * MIN); const p = g.pending.park; assert.equal(S.accrue(g, T0 + 5 * MIN), 0); assert.equal(S.accrue(g, T0 + 2 * MIN), 0); assert.equal(g.pending.park, p);
});
ok('save and reload keep money and the pile, no double credit', () => {
  const g = S.newGame(T0); S.accrue(g, T0 + 3 * MIN); const r = S.deserialize(S.serialize(g)); assert.equal(r.money, g.money); assert.equal(r.pending.park, g.pending.park);
  S.accrue(r, T0 + 3 * MIN); assert.equal(r.pending.park, g.pending.park);
});
ok('build cafe: too little money changes nothing; then +฿15/min', () => {
  const g = S.newGame(T0); g.money = 600; const b = JSON.stringify(g); assert.ok(S.buildCafe(g, T0)); assert.equal(JSON.stringify(g), b);
  g.money = 1500; assert.equal(S.buildCafe(g, T0), null); assert.equal(g.money, 800); assert.equal(S.zoneRate(g, 'cafe'), 15 * (1 + S.bonusPct(g) / 100));
});
ok('upgrade costs and income per item', () => {
  const g = S.newGame(T0); assert.equal(S.itemCost(S.item('lawn'), 1), 250); assert.equal(S.itemCost(S.item('water'), 0), 150); assert.equal(S.itemCost(S.item('water'), 1), 260);
  assert.equal(S.upgrade(g, 'lawn', T0), null); assert.equal(g.lv.lawn, 2); assert.equal(g.money, 1250); assert.equal(S.zoneRate(g, 'park'), 30 * (1 + S.bonusPct(g) / 100));
});
ok('upgrade with too little money changes nothing', () => { const g = S.newGame(T0); g.money = 100; const b = JSON.stringify(g); assert.match(S.upgrade(g, 'lawn', T0), /เงินไม่พอ/); assert.equal(JSON.stringify(g), b); });
ok('upgrade settles coins at the old rate first', () => {
  const g = S.newGame(T0); S.upgrade(g, 'lawn', T0 + 10 * MIN); assert.equal(Math.round(g.pending.park), 200); S.accrue(g, T0 + 20 * MIN); assert.equal(Math.round(g.pending.park), 500);
});
ok('snack cabinet is locked until cafe Lv.4', () => { const g = S.newGame(T0); g.money = 99999; S.buildCafe(g, T0); assert.match(S.canUpgrade(g, 'snack'), /ปลดล็อก/); S.upgrade(g, 'brew', T0); S.upgrade(g, 'table', T0); S.upgrade(g, 'menu', T0); assert.equal(S.zoneLevel(g, 'cafe'), 4); assert.equal(S.canUpgrade(g, 'snack'), null); });
ok('satisfaction rises with items and gives an income bonus', () => {
  const g = S.newGame(T0); assert.equal(S.satisfaction(g), 45); assert.equal(S.bonusPct(g), 0); g.money = 99999; S.buildCafe(g, T0); for (const k of ['water', 'bench', 'shade', 'quiet']) S.upgrade(g, k, T0);
  assert.equal(S.satisfaction(g), 45 + 5 + 5 + 6 + 4 + 8 + 6); assert.equal(S.bonusPct(g), Math.floor((79 - 50) / 6));
});
ok('to-do: reward paid once, only when done', () => {
  const g = S.newGame(T0); assert.equal(S.claimTodo(g, 'collect'), 'ยังทำไม่ครบ'); S.accrue(g, T0 + MIN); S.collect(g, 'park'); const m = g.money;
  assert.equal(S.claimTodo(g, 'collect'), null); assert.equal(g.money, m + 100); assert.ok(S.claimTodo(g, 'collect')); assert.equal(g.money, m + 100);
});
ok('story: waits, choices, reward once', () => {
  const g = S.newGame(T0); assert.ok(!S.storyReady(g, T0)); assert.ok(S.storyReady(g, T0 + MIN));
  assert.equal(S.choose(g, 1, T0 + MIN), null); assert.equal(g.story.ep, 1); assert.ok(!S.storyReady(g, T0 + 3 * MIN)); assert.ok(S.storyReady(g, T0 + 6 * MIN));
  assert.equal(S.choose(g, 1, T0 + 6 * MIN), 'ต้องมีคาเฟ่ก่อน'); assert.equal(S.choose(g, 0, T0 + 6 * MIN), null);
  const m = g.money; assert.equal(S.choose(g, 0, T0 + 9 * MIN), null); assert.ok(g.story.done); assert.equal(g.money, m + 500); assert.ok(S.choose(g, 0, T0 + 20 * MIN)); assert.equal(g.money, m + 500);
});
ok('story choice that buys an item fails cleanly without money', () => { const g = S.newGame(T0); g.money = 10; const b = JSON.stringify(g); assert.ok(S.choose(g, 0, T0 + MIN)); assert.equal(JSON.stringify(g), b); });
ok('old phase-1 save is ignored', () => { assert.equal(S.deserialize(JSON.stringify({ v: 1, money: 5 })), null); });
console.log(`\n${pass} tests passed`);
