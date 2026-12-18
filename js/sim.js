// Paw Parku — idle simulation (pure, no DOM). Time is real minutes.
import { NEWBIE, NEWBIE_BONUS, BASE_SAT, CAFE_BUILD, PRICE, DAILY, DAILY_BONUS_MIN, DOGS, DOG_ORDER, ITEMS, OFFLINE_CAP_MIN, PARK_COST, PARK_MAX, SAVE_VERSION, START_MONEY, STORIES, STORY_SAT, TODOS } from './data.js';
const dayKey = (now) => { const d = new Date(now); return `${d.getFullYear()}-${d.getMonth() + 1}-${d.getDate()}`; };
function pickDaily(now) {
    const day = dayKey(now);
    let s = 0;
    for (const c of day)
        s = (s * 31 + c.charCodeAt(0)) % 100003;
    const pool = DAILY.map(d => d.id);
    const ids = [];
    while (ids.length < 3) {
        s = (s * 16807 + 7) % 2147483647;
        const id = pool[s % pool.length];
        if (!ids.includes(id))
            ids.push(id);
    }
    return { day, ids, prog: {}, claimed: [], bonus: false };
}
export function newGame(now) {
    const lv = {};
    for (const it of ITEMS)
        lv[it.key] = it.startLv;
    return { v: SAVE_VERSION, money: START_MONEY, last: now, park: 1, cafe: false, lv, pending: { park: 0, cafe: 0 }, todoDone: [], collected: 0, visits: {},
        story: { idx: 0, ep: 0, readyAt: now + 60000 }, satBonus: 0, daily: pickDaily(now), nb: { done: [], helps: 0, lost: 0, bonus: false }, apMig: true };
}
export const item = (k) => ITEMS.find(i => i.key === k);
export function itemIncome(it, L) { return L <= 0 ? 0 : it.base + it.per * (L - 1); }
export function itemCost(it, L) { return Math.round(it.cost0 * PRICE * Math.pow(1.7, Math.max(0, L - (it.startLv ? 1 : 0))) / 10) * 10; }
export function zoneItems(z) { return ITEMS.filter(i => i.zone === z); }
export function zoneLevel(g, z) { if (z === 'cafe' && !g.cafe)
    return 0; return zoneItems(z).reduce((s, i) => s + g.lv[i.key], 0); }
export function satisfaction(g) {
    let s = BASE_SAT + g.satBonus + (g.cafe ? 5 : 0) + (g.park - 1) * 2;
    for (const it of ITEMS) {
        if (it.zone === 'cafe' && !g.cafe)
            continue;
        for (let l = 0; l < g.lv[it.key]; l++)
            s += it.sat[l] ?? 0;
    }
    if (g.lv.mud > 0 && g.lv.bath < 1)
        s -= 2;
    return Math.max(0, Math.min(100, Math.round(s)));
}
export function bonusPct(g) { return Math.max(0, Math.floor((satisfaction(g) - 50) / 6)); }
export function zoneRate(g, z) {
    if (z === 'cafe' && !g.cafe)
        return 0;
    const raw = zoneItems(z).reduce((s, i) => s + itemIncome(i, g.lv[i.key]), 0) + (z === 'park' ? 20 + 10 * (g.park - 1) : 0);
    return raw * (1 + (bonusPct(g) + helperPct(g)) / 100);
}
export function helperPct(g) { return g.my ? Math.min(30, 3 * (g.my.lv - 1)) : 0; } // own dog's level raises park income
export function totalRate(g) { return zoneRate(g, 'park') + zoneRate(g, 'cafe'); }
export function capacity(g) { return Math.min(10, 2 + g.park); }
// ---- time: coins pile up above each zone, at most 8 hours' worth
export function accrue(g, now) {
    const mins = Math.max(0, (now - g.last) / 60000);
    g.last = Math.max(g.last, now);
    if (!mins)
        return 0;
    let added = 0;
    for (const z of ['park', 'cafe']) {
        const r = zoneRate(g, z);
        const cap = r * OFFLINE_CAP_MIN;
        const before = g.pending[z];
        g.pending[z] = Math.max(before, Math.min(cap, before + r * mins));
        added += g.pending[z] - before;
    }
    return added;
}
// ---- daily missions
export function refreshDaily(g, now) { if (g.daily.day !== dayKey(now))
    g.daily = pickDaily(now); }
export function track(g, kind, n = 1) { g.daily.prog[kind] = (g.daily.prog[kind] ?? 0) + n; }
export function dailyProgress(g, id) { return id === 'd_sat' ? satisfaction(g) : g.daily.prog[id] ?? 0; }
export function dailyDone(g, id) { const d = DAILY.find(x => x.id === id); return dailyProgress(g, id) >= d.goal; }
export function dailyReward(g, mins) { return Math.max(100, Math.round(totalRate(g) * mins / 10) * 10); }
export function claimDaily(g, id, now) {
    refreshDaily(g, now);
    const d = DAILY.find(x => x.id === id);
    if (!d || !g.daily.ids.includes(id))
        return 'ไม่มีภารกิจนี้วันนี้';
    if (g.daily.claimed.includes(id))
        return 'รับไปแล้ว';
    if (!dailyDone(g, id))
        return 'ยังทำไม่ครบ';
    g.daily.claimed.push(id);
    g.money += dailyReward(g, d.mins);
    return null;
}
export function claimDailyBonus(g) {
    if (g.daily.bonus)
        return 'รับไปแล้ว';
    if (g.daily.ids.some(id => !g.daily.claimed.includes(id)))
        return 'ทำภารกิจให้ครบ 3 ข้อก่อน';
    g.daily.bonus = true;
    g.money += dailyReward(g, DAILY_BONUS_MIN);
    g.satBonus += 2;
    return null;
}
// ---- actions (return an error, or null when done)
export function collect(g, z) { const c = Math.floor(g.pending[z]); if (c < 1)
    return 0; g.pending[z] -= c; g.money += c; g.collected += 1; track(g, 'd_collect'); return c; }
export function buildCafe(g, now) {
    if (g.cafe)
        return 'มีคาเฟ่แล้ว';
    if (g.money < CAFE_BUILD)
        return `เงินไม่พอ ขาดอีก ฿${(CAFE_BUILD - g.money).toLocaleString()}`;
    accrue(g, now);
    g.money -= CAFE_BUILD;
    g.cafe = true;
    return null;
}
export function parkCost(g) { return g.park >= PARK_MAX ? 0 : PARK_COST[g.park + 1]; }
export function canExpand(g) {
    if (g.park >= PARK_MAX)
        return 'สนามใหญ่สุดแล้ว';
    const c = parkCost(g);
    if (g.money < c)
        return `เงินไม่พอ ขาดอีก ฿${(c - g.money).toLocaleString()}`;
    return null;
}
export function expand(g, now) {
    const err = canExpand(g);
    if (err)
        return err;
    accrue(g, now);
    g.money -= parkCost(g);
    g.park += 1;
    return null;
}
export function canUpgrade(g, k) {
    const it = item(k), L = g.lv[k];
    if (it.zone === 'cafe' && !g.cafe)
        return 'สร้างคาเฟ่ก่อน';
    if (it.needPark && g.park < it.needPark)
        return `ปลดล็อกเมื่อสนาม Lv.${it.needPark}`;
    if (L >= it.max)
        return 'เลเวลสูงสุดแล้ว';
    if (it.needZoneLv && zoneLevel(g, it.zone) < it.needZoneLv)
        return `ปลดล็อกเมื่อ${it.zone === 'cafe' ? 'คาเฟ่' : 'สนาม'} Lv.${it.needZoneLv}`;
    const c = itemCost(it, L);
    if (g.money < c)
        return `เงินไม่พอ ขาดอีก ฿${(c - g.money).toLocaleString()}`;
    return null;
}
export function upgrade(g, k, now) {
    const err = canUpgrade(g, k);
    if (err)
        return err;
    accrue(g, now);
    g.money -= itemCost(item(k), g.lv[k]);
    g.lv[k] += 1;
    track(g, 'd_upgrade');
    return null;
}
// ---- to-do
export function todoDoneNow(g, id) {
    switch (id) {
        case 'collect': return g.collected > 0;
        case 'cafe': return g.cafe;
        case 'brew2': return g.cafe && g.lv.brew >= 2;
        case 'water': return g.lv.water >= 1;
        case 'shade': return g.lv.shade >= 1;
        case 'sat70': return satisfaction(g) >= 70;
        case 'cafe4': return zoneLevel(g, 'cafe') >= 4;
        case 'rate300': return totalRate(g) >= 300;
    }
    if (id.startsWith('park'))
        return g.park >= +id.slice(4);
    return false;
}
export function todoProgress(g, id) {
    if (id === 'sat70')
        return `${satisfaction(g)}/70`;
    if (id === 'rate300')
        return `฿${Math.floor(totalRate(g))}/300`;
    if (id === 'cafe4')
        return `Lv.${zoneLevel(g, 'cafe')}/4`;
    if (id.startsWith('park'))
        return `Lv.${g.park}/${id.slice(4)}`;
    return '';
}
export function openTodos(g) { return TODOS.filter(t => !g.todoDone.includes(t.id)).slice(0, 3); }
export function claimTodo(g, id) {
    const t = TODOS.find(t => t.id === id);
    if (!t)
        return 'ไม่พบงานนี้';
    if (g.todoDone.includes(id))
        return 'รับรางวัลไปแล้ว';
    if (!todoDoneNow(g, id))
        return 'ยังทำไม่ครบ';
    g.todoDone.push(id);
    g.money += t.reward;
    return null;
}
// ---- stories: one chain, each story waits for its park level
export function currentStory(g) { return STORIES[g.story.idx] ?? null; }
export function storyReady(g, now) { const s = currentStory(g); return !!s && g.park >= s.minPark && now >= g.story.readyAt; }
export function choose(g, idx, now) {
    if (!storyReady(g, now))
        return 'ตอนต่อไปยังไม่มา';
    const s = currentStory(g);
    const ep = s.eps[g.story.ep];
    const c = ep.choices[idx];
    if (!c)
        return 'ไม่มีตัวเลือกนี้';
    if (c.needItem && !(g.cafe && g.lv[c.needItem] > 0))
        return 'ต้องมีคาเฟ่ก่อน';
    if (c.cost && g.money < c.cost)
        return `เงินไม่พอ ขาดอีก ฿${c.cost - g.money}`;
    if (c.buy && g.lv[c.buy] < 1) {
        const err = upgrade(g, c.buy, now);
        if (err)
            return err;
    }
    if (c.cost)
        g.money -= c.cost;
    if (g.story.ep === s.eps.length - 1) {
        g.money += s.reward;
        g.satBonus += STORY_SAT;
        g.story = { idx: g.story.idx + 1, ep: 0, readyAt: now + 2 * 60000 };
        return null;
    }
    g.story.ep += 1;
    g.story.readyAt = now + c.waitMin * 60000;
    return null;
}
// ---- visits
export function dogsAvailable(g) { return DOG_ORDER.filter(d => DOGS[d].minPark <= g.park); }
export function visit(g, dog) { g.visits[dog] = (g.visits[dog] ?? 0) + 1; track(g, 'd_visit'); }
export function nextVisitor(g, present) {
    const free = dogsAvailable(g).filter(d => !present.includes(d));
    if (!free.length)
        return null;
    // dogs whose favourite thing is in the park come more often; new dogs first
    const score = (d) => (g.visits[d] ?? 0) - (DOGS[d].likeItem && g.lv[DOGS[d].likeItem] > 0 ? 2 : 0);
    free.sort((a, b) => score(a) - score(b));
    return free[0];
}
export function reviews(g) {
    const r = [];
    r.push(g.lv.shade ? { who: 'rocky', good: true, text: 'มีร่มให้หลบแดดหลังวิ่งแล้ว' } : { who: 'rocky', good: false, text: 'แดดแรง ร่มไม่พอ', fix: 'shade' });
    r.push(g.lv.water ? { who: 'latte', good: true, text: 'มีน้ำให้กินตลอด ไม่ต้องพกมาเอง' } : { who: 'latte', good: false, text: 'อยากให้มีน้ำดื่มให้หมา', fix: 'water' });
    r.push(g.lv.quiet ? { who: 'ruby', good: true, text: 'ชอบมุมสงบหลังพุ่มไม้ Ruby หลับสบาย' } : { who: 'ruby', good: false, text: 'Ruby ขี้ตกใจ อยากได้มุมเงียบๆ', fix: 'quiet' });
    r.push(g.lv.bench ? { who: 'nam', good: true, text: 'มีที่นั่งรอ ไม่ต้องยืนทั้งวัน' } : { who: 'nam', good: false, text: 'ไม่มีที่นั่งรอ เมื่อยขา', fix: 'bench' });
    r.push(g.cafe ? { who: 'bento', good: true, text: 'กาแฟอร่อย นั่งดูหมาเล่นเพลินเลย' } : { who: 'bento', good: false, text: 'อยากได้กาแฟระหว่างรอ', fix: 'cafe' });
    if (g.park >= 5 && g.lv.mud > 0)
        r.push(g.lv.bath ? { who: 'frenchie', good: true, text: 'Butter อาบน้ำหอมก่อนกลับบ้าน' } : { who: 'frenchie', good: false, text: 'Butter เลอะโคลนทั้งตัว ไม่มีที่อาบน้ำ', fix: 'bath' });
    if (g.park >= 3)
        r.push(g.lv.clean ? { who: 'schnauzer', good: true, text: 'สนามสะอาดเรียบร้อยดี' } : { who: 'jack', good: false, text: 'สนามเริ่มรก มีขนกับใบไม้เต็ม', fix: 'clean' });
    return r;
}
// ---- save / load (versioned; an older save starts a fresh game)
export function serialize(g) { return JSON.stringify(g); }
export function deserialize(s) {
    if (!s)
        return null;
    try {
        const o = JSON.parse(s);
        if (o.v !== SAVE_VERSION)
            return null;
        for (const it of ITEMS)
            if (o.lv[it.key] === undefined)
                o.lv[it.key] = it.startLv;
        return o;
    }
    catch {
        return null;
    }
}
// ---- newbie missions
export function nbDoneNow(g, id) {
    const n = g.nb;
    if (!n)
        return false;
    switch (id) {
        case 'nb_collect': return g.collected >= 1;
        case 'nb_help': return n.helps >= 1;
        case 'nb_cafe': return g.cafe;
        case 'nb_park2': return g.park >= 2;
        case 'nb_lost': return n.lost >= 1;
    }
    return false;
}
export function nbClaim(g, id) {
    const n = g.nb, t = NEWBIE.find(x => x.id === id);
    if (!n || !t)
        return 'ไม่พบภารกิจนี้';
    if (n.done.includes(id))
        return 'รับรางวัลไปแล้ว';
    if (!nbDoneNow(g, id))
        return 'ยังทำไม่เสร็จ';
    n.done.push(id);
    g.money += t.reward;
    return null;
}
export function nbBonus(g) {
    const n = g.nb;
    if (!n || n.bonus)
        return 'รับไปแล้ว';
    if (n.done.length < NEWBIE.length)
        return 'ทำภารกิจให้ครบก่อน';
    n.bonus = true;
    g.money += NEWBIE_BONUS;
    return null;
}
export const nbActive = (g) => !!g.nb && !g.nb.bonus;
