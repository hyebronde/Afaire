// Paw Parku — idle simulation (pure, no DOM). Time is real minutes.
import { BASE_SAT, CAFE_BUILD, DOG_ORDER, DogKey, ITEMS, ItemDef, OFFLINE_CAP_MIN, RUBY_STORY, SAVE_VERSION, START_MONEY, STORY_REWARD, STORY_SAT, TODOS, ZoneKey } from './data.js';

export interface Game {
  v: number; money: number; last: number;               // last = ms timestamp of the last accrual
  cafe: boolean; lv: Record<string, number>;            // item levels
  pending: Record<ZoneKey, number>;                     // coins waiting above each zone
  todoDone: string[]; collected: number; visits: Record<string, number>;
  story: { ep: number; readyAt: number; done: boolean };
  satBonus: number;
}

export function newGame(now: number): Game {
  const lv: Record<string, number> = {}; for (const it of ITEMS) lv[it.key] = it.startLv;
  return { v: SAVE_VERSION, money: START_MONEY, last: now, cafe: false, lv, pending: { park: 0, cafe: 0 }, todoDone: [], collected: 0, visits: {}, story: { ep: 0, readyAt: now + 60_000, done: false }, satBonus: 0 };
}

export const item = (k: string) => ITEMS.find(i => i.key === k)!;
export function itemIncome(it: ItemDef, L: number) { return L <= 0 ? 0 : it.base + it.per * (L - 1); }
export function itemCost(it: ItemDef, L: number) { return Math.round(it.cost0 * Math.pow(1.7, Math.max(0, L - (it.startLv ? 1 : 0))) / 10) * 10; } // cost to go from L to L+1
export function zoneItems(z: ZoneKey) { return ITEMS.filter(i => i.zone === z); }
export function zoneLevel(g: Game, z: ZoneKey) { if (z === 'cafe' && !g.cafe) return 0; return zoneItems(z).reduce((s, i) => s + g.lv[i.key], 0); }
export function satisfaction(g: Game) {
  let s = BASE_SAT + g.satBonus + (g.cafe ? 5 : 0);
  for (const it of ITEMS) { if (it.zone === 'cafe' && !g.cafe) continue; for (let l = 0; l < g.lv[it.key]; l++) s += it.sat[l] ?? 0; }
  return Math.max(0, Math.min(100, Math.round(s)));
}
export function bonusPct(g: Game) { return Math.max(0, Math.floor((satisfaction(g) - 50) / 6)); }
export function zoneRate(g: Game, z: ZoneKey) {
  if (z === 'cafe' && !g.cafe) return 0;
  const raw = zoneItems(z).reduce((s, i) => s + itemIncome(i, g.lv[i.key]), 0);
  return raw * (1 + bonusPct(g) / 100);
}
export function totalRate(g: Game) { return zoneRate(g, 'park') + zoneRate(g, 'cafe'); }
export function capacity(g: Game) { return Math.min(6, 2 + g.lv.lawn); }

// ---- time: coins pile up above each zone, at most 8 hours' worth
export function accrue(g: Game, now: number) {
  const mins = Math.max(0, (now - g.last) / 60000); g.last = Math.max(g.last, now); if (!mins) return 0;
  let added = 0;
  for (const z of ['park', 'cafe'] as ZoneKey[]) {
    const r = zoneRate(g, z); const cap = r * OFFLINE_CAP_MIN;
    const before = g.pending[z]; g.pending[z] = Math.max(before, Math.min(cap, before + r * mins)); added += g.pending[z] - before;
  }
  return added;
}

// ---- actions (return an error, or null when done)
export function collect(g: Game, z: ZoneKey) { const c = Math.floor(g.pending[z]); if (c < 1) return 0; g.pending[z] -= c; g.money += c; g.collected += 1; return c; }
export function buildCafe(g: Game, now: number): string | null {
  if (g.cafe) return 'มีคาเฟ่แล้ว';
  if (g.money < CAFE_BUILD) return `เงินไม่พอ ขาดอีก ฿${(CAFE_BUILD - g.money).toLocaleString()}`;
  accrue(g, now); g.money -= CAFE_BUILD; g.cafe = true; return null;
}
export function canUpgrade(g: Game, k: string): string | null {
  const it = item(k), L = g.lv[k];
  if (it.zone === 'cafe' && !g.cafe) return 'สร้างคาเฟ่ก่อน';
  if (L >= it.max) return 'เลเวลสูงสุดแล้ว';
  if (it.needZoneLv && zoneLevel(g, it.zone) < it.needZoneLv) return `ปลดล็อกเมื่อ${it.zone === 'cafe' ? 'คาเฟ่' : 'สนาม'} Lv.${it.needZoneLv}`;
  const c = itemCost(it, L); if (g.money < c) return `เงินไม่พอ ขาดอีก ฿${(c - g.money).toLocaleString()}`;
  return null;
}
export function upgrade(g: Game, k: string, now: number): string | null {
  const err = canUpgrade(g, k); if (err) return err;
  accrue(g, now); // settle coins at the old rate first
  g.money -= itemCost(item(k), g.lv[k]); g.lv[k] += 1; return null;
}

// ---- to-do
export function todoDoneNow(g: Game, id: string): boolean {
  switch (id) {
    case 'collect': return g.collected > 0;
    case 'cafe': return g.cafe;
    case 'brew2': return g.cafe && g.lv.brew >= 2;
    case 'water': return g.lv.water >= 1;
    case 'sat70': return satisfaction(g) >= 70;
    case 'shade': return g.lv.shade >= 1;
    case 'ruby3': return (g.visits.ruby ?? 0) >= 3;
    case 'cafe4': return zoneLevel(g, 'cafe') >= 4;
    case 'story': return g.story.done;
    case 'rate60': return totalRate(g) >= 60;
  }
  return false;
}
export function todoProgress(g: Game, id: string) { if (id === 'ruby3') return `${Math.min(3, g.visits.ruby ?? 0)}/3`; if (id === 'sat70') return `${satisfaction(g)}/70`; if (id === 'rate60') return `฿${Math.floor(totalRate(g))}/60`; if (id === 'cafe4') return `Lv.${zoneLevel(g, 'cafe')}/4`; return ''; }
export function openTodos(g: Game) { return TODOS.filter(t => !g.todoDone.includes(t.id)).slice(0, 3); }
export function claimTodo(g: Game, id: string): string | null {
  const t = TODOS.find(t => t.id === id); if (!t) return 'ไม่พบงานนี้';
  if (g.todoDone.includes(id)) return 'รับรางวัลไปแล้ว';
  if (!todoDoneNow(g, id)) return 'ยังทำไม่ครบ';
  g.todoDone.push(id); g.money += t.reward; return null;
}

// ---- story
export function storyReady(g: Game, now: number) { return !g.story.done && now >= g.story.readyAt; }
export function choose(g: Game, idx: number, now: number): string | null {
  if (!storyReady(g, now)) return 'ตอนต่อไปยังไม่มา';
  const ep = RUBY_STORY[g.story.ep]; const c = ep.choices[idx]; if (!c) return 'ไม่มีตัวเลือกนี้';
  if (c.needItem && !(g.cafe && g.lv[c.needItem] > 0)) return 'ต้องมีคาเฟ่ก่อน';
  if (c.cost && g.money < c.cost) return `เงินไม่พอ ขาดอีก ฿${c.cost - g.money}`;
  if (c.buy && g.lv[c.buy] < 1) { const err = upgrade(g, c.buy, now); if (err) return err; }
  if (c.cost) g.money -= c.cost;
  if (g.story.ep === RUBY_STORY.length - 1) { g.story.done = true; g.money += STORY_REWARD; g.satBonus += STORY_SAT; return null; }
  g.story.ep += 1; g.story.readyAt = now + c.waitMin * 60000; return null;
}

// ---- visits (the visual layer reports arrivals)
export function visit(g: Game, dog: DogKey) { g.visits[dog] = (g.visits[dog] ?? 0) + 1; }
export function nextVisitor(g: Game, present: DogKey[]): DogKey | null {
  const free = DOG_ORDER.filter(d => !present.includes(d)); if (!free.length) return null;
  free.sort((a, b) => (g.visits[a] ?? 0) - (g.visits[b] ?? 0)); return free[0];
}

// ---- reviews: what owners say, each tied to a fix
export interface Review { who: DogKey; good: boolean; text: string; fix?: string }
export function reviews(g: Game): Review[] {
  const r: Review[] = [];
  r.push(g.lv.shade ? { who: 'rocky', good: true, text: 'มีร่มให้หลบแดดหลังวิ่งแล้ว' } : { who: 'rocky', good: false, text: 'แดดแรง ร่มไม่พอ', fix: 'shade' });
  r.push(g.lv.water ? { who: 'latte', good: true, text: 'มีน้ำให้กินตลอด ไม่ต้องพกมาเอง' } : { who: 'latte', good: false, text: 'อยากให้มีน้ำดื่มให้หมา', fix: 'water' });
  r.push(g.lv.quiet ? { who: 'ruby', good: true, text: 'ชอบมุมสงบหลังพุ่มไม้ Ruby หลับสบาย' } : { who: 'ruby', good: false, text: 'Ruby ขี้ตกใจ อยากได้มุมเงียบๆ', fix: 'quiet' });
  r.push(g.lv.bench ? { who: 'nam', good: true, text: 'มีที่นั่งรอ ไม่ต้องยืนทั้งวัน' } : { who: 'nam', good: false, text: 'ไม่มีที่นั่งรอ เมื่อยขา', fix: 'bench' });
  r.push(g.cafe ? { who: 'bento', good: true, text: 'กาแฟอร่อย นั่งดูหมาเล่นเพลินเลย' } : { who: 'bento', good: false, text: 'อยากได้กาแฟระหว่างรอ', fix: 'cafe' });
  return r;
}

// ---- save / load (versioned; an older save starts a fresh game)
export function serialize(g: Game) { return JSON.stringify(g); }
export function deserialize(s: string | null): Game | null {
  if (!s) return null; try { const o = JSON.parse(s); if (o.v !== SAVE_VERSION) return null; return o as Game; } catch { return null; }
}
