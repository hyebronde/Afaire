// Paw Parku v3 — clay park rendered in Blender, dogs and owners roam the whole park
import { areaItems, NEWBIE, NEWBIE_BONUS, AREAS, CAFE_BUILD, DAILY, DOG_ORDER, DOGS, INNER_R, ITEMS, OFFLINE_CAP_MIN, OUTER_R, PARK_CENTER, PARK_MAX, PARK_UNLOCK, SAVE_KEY, SECTORS, TODOS, ZONES } from './data.js';
import * as S from './sim.js';
const AART = {};
const AG_READY = true, PIT_READY = true; // agility field + ball-pit play still being animated
const BUILT = ['cafe', 'race', 'water', 'festival', ...(AG_READY ? ['agility'] : [])]; // areas whose contents have been modelled
const XMAS_AREAS = ['cafe', 'festival']; // areas with a Christmas version, shown all of December
const XMAS = (() => { const q = new URLSearchParams(location.search).get('xmas'); return q === null ? new Date().getMonth() === 11 : q === '1'; })();
const artFile = (k) => `g3/AP_${k}${XMAS && XMAS_AREAS.includes(k) ? '_xmas' : ''}`;
// a bought piece of an outer area (each area's ground is free once the park reaches its level)
const own = (area, piece) => !piece || (g.lv[`${area}_${piece}`] ?? 0) > 0;
const areaOpen = (k) => g.park >= (AREAS.find(a => a.key === k)?.lv ?? 99);
let KING = null;
let KOFF = [0, 0], KSC = 2;
let META;
const IMG = {};
function load(n, src) { return new Promise(res => { const i = new Image(); i.onload = () => res(); i.onerror = () => res(); i.decoding = 'async'; i.src = src; IMG[n] = i; }); }
async function loadAll() {
    META = await (await fetch('g3/meta.json')).json();
    const jobs = [load('base', 'g3/base.webp')];
    for (const k in META.layers) {
        jobs.push(load('L_' + k, `g3/L_${k}.webp`));
        if (META.layers[k].g)
            jobs.push(load('G_' + k, `g3/G_${k}.webp`));
    }
    jobs.push(load('mask', 'g3/mask_lawn.webp'));
    try {
        KING = await (await fetch('g3/kingdom.json')).json();
    }
    catch {
        KING = null;
    }
    if (KING) {
        KSC = META.base.aff.ex[0] / KING.aff.ex[0];
        KOFF = [META.base.aff.o[0] - KSC * KING.aff.o[0], META.base.aff.o[1] - KSC * KING.aff.o[1]];
        for (let j = 0; j * 1024 < KING.res[1]; j++)
            for (let i = 0; i * 1024 < KING.res[0]; i++)
                jobs.push(load(`K_${j}_${i}`, `g3/K_${j}_${i}.webp`));
    }
    for (const k in META.chars)
        jobs.push(load('S_' + k, `g3/S_${k}.webp`));
    // built-out areas: a lawn patch drawn over the kingdom map once open, plus cut-outs of tall things for depth sorting
    for (const a of AREAS.filter(q => BUILT.includes(q.key)))
        jobs.push(fetch(`${artFile(a.key)}.json`).then(r => r.ok ? r.json() : null).then((j) => {
            if (!j)
                return;
            AART[a.key] = j;
            for (const st of j.seats ?? []) {
                const pc = st[4];
                SEATS.push({ x: st[0], y: st[1], z: st[2], flip: st[3] !== null && st[3] !== undefined ? !!st[3] : st[0] > RC.x, taken: null, layer: 'area_' + a.key, need: () => areaOpen(a.key) && own(a.key, pc) });
            }
            const f = artFile(a.key);
            return Promise.all([load('AG_' + a.key, `${f}_g.webp`), load('AO_' + a.key, `${f}_occ.webp`), ...Object.keys(j.pieces).map(pc => load(`AP_${a.key}_${pc}`, `${f}_${pc}.webp`))]).then(() => { });
        }).catch(() => { }));
    jobs.push(fetch('g3/decor.json').then(r => r.ok ? r.json() : null).then((j) => {
        if (!j)
            return;
        DECOR = j;
        return Promise.all(Object.entries(j.groups).flatMap(([k, gp]) => [...(gp.item ? [load('DP_' + k, `g3/D_${k}.webp`)] : []), ...(gp.occ.length ? [load('DO_' + k, `g3/D_${k}_occ.webp`)] : [])])).then(() => { });
    }).catch(() => { }));
    await Promise.all(jobs);
}
let DECOR = null;
const lampOpen = (i) => { const L = DECOR?.lights.filter(l => l.k === 'lamp')[i]; return !!L && sectorOpen(L.x, L.y); };
const sectorOpen = (x, y) => Math.hypot(x - PARK_CENTER.x, y - PARK_CENTER.y) < INNER_R || sectorAt(x, y).lv <= g.park;
// the ground decor (flowers, lamp posts, hedges) is baked into base.webp (base_plain.webp is the park without it)
const decorOn = (gp) => !gp.item || (g.lv[gp.item] ?? 0) > 0;
// ---------- state
const now = () => Date.now();
let g = S.deserialize(readLocal(SAVE_KEY)) ?? S.newGame(now());
if (!g.nb && g.park === 1 && !g.cafe)
    g.nb = { done: [], helps: 0, lost: 0, bonus: false }; // players still at the very start get the newbie list too
S.refreshDaily(g, now());
if (!g.apMig) { // areas a save had already opened keep their main piece
    const MAIN = { cafe: 'shop', race: 'arch', water: 'umbrellas', agility: 'hurdles', festival: 'stage' };
    for (const a of AREAS)
        if (g.park >= a.lv)
            g.lv[`${a.key}_${MAIN[a.key]}`] = Math.max(1, g.lv[`${a.key}_${MAIN[a.key]}`] ?? 0);
    g.apMig = true;
}
const awayAdded = S.accrue(g, now());
// storage can be full or blocked (private mode): say so once instead of silently losing progress
function readLocal(k) { try {
    return localStorage.getItem(k);
}
catch {
    return null;
} }
function writeLocal(k, v) {
    try {
        localStorage.setItem(k, v);
    }
    catch {
        if (k === SAVE_KEY && !document.getElementById('storage-warning')) {
            const el = document.createElement('div');
            el.id = 'storage-warning';
            el.setAttribute('role', 'alert');
            el.textContent = 'บันทึกเกมไม่ได้ กรุณาตรวจพื้นที่ว่างและสิทธิ์จัดเก็บข้อมูล';
            el.style.cssText = 'position:fixed;top:13%;left:10%;width:80%;background:#763623;color:white;z-index:100;text-align:center;border-radius:12px;padding:6px;pointer-events:none';
            document.body.append(el);
        }
    }
}
window.addEventListener('pagehide', () => save());
function save() { writeLocal(SAVE_KEY, S.serialize(g)); }
let zoneSel = 'park';
// ---------- world ↔ base image ↔ screen
const GROUND = .15; // lawn top
const B = (x, y, z = GROUND) => { const a = META.base.aff; return [a.o[0] + a.ex[0] * x + a.ey[0] * y + a.ez[0] * z, a.o[1] + a.ex[1] * x + a.ey[1] * y + a.ez[1] * z]; };
const cv = document.getElementById('world');
const ctx = cv.getContext('2d');
let VW = 0, VH = 0, DPR = 1;
const cam = { x: 1368, y: 1800, s: .4 }; // centre in base pixels, screen px per base px
const DESK = () => VW >= 900;
const SC = (bx, by) => [(bx - cam.x) * cam.s + VW / 2, (by - cam.y) * cam.s + VH / 2];
const W2S = (x, y, z = GROUND) => { const [bx, by] = B(x, y, z); return SC(bx, by); };
function resize() { DPR = Math.min(2, window.devicePixelRatio || 1); VW = cv.clientWidth; VH = cv.clientHeight; cv.width = Math.round(VW * DPR); cv.height = Math.round(VH * DPR); }
const WORLD = () => KING ? [KOFF[0], KOFF[1], KING.res[0] * KSC, KING.res[1] * KSC] : [0, 0, 2736, 3816];
const sMin = () => { const w = WORLD(); return Math.max(VW / w[2], VH / w[3]) * 1.02; }, sMax = 1.1;
function clampCam() {
    cam.s = Math.max(sMin(), Math.min(sMax, cam.s));
    const w = WORLD();
    const hw = VW / 2 / cam.s, hh = VH / 2 / cam.s;
    cam.x = Math.max(w[0] + hw, Math.min(w[0] + w[2] - hw, cam.x));
    cam.y = Math.max(w[1] + hh, Math.min(w[1] + w[3] - hh, cam.y));
}
function focusWorld(x, y) { const [bx, by] = B(x, y); cam.x = bx; cam.y = by; clampCam(); }
// ---------- park area: inner circle + unlocked slices
const ang = (x, y) => (Math.atan2(y - PARK_CENTER.y, x - PARK_CENTER.x) * 180 / Math.PI + 360) % 360;
const inSlice = (a, a0, a1) => a0 <= a1 ? a >= a0 && a < a1 : a >= a0 || a < a1;
function sectorAt(x, y) { const a = ang(x, y); return SECTORS.find(s => inSlice(a, s.a0, s.a1)); }
// open kingdom areas (unlocked by the main park level) and the paths that lead to them
function inArea(x, y) {
    for (const a of AREAS) {
        if (g.park < a.lv)
            continue;
        if (((x - a.c[0]) / (a.h[0] - .6)) ** 2 + ((y - a.c[1]) / (a.h[1] - .6)) ** 2 <= 1)
            return true;
        const P = KING?.paths[a.key];
        if (!P)
            continue;
        const hw = (KING.pathW / 2) - .25;
        for (let i = 0; i + 1 < P.length; i++) {
            const [ax, ay] = P[i], [bx, by] = P[i + 1];
            const dx = bx - ax, dy = by - ay;
            const t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)));
            if (Math.hypot(x - ax - dx * t, y - ay - dy * t) < hw)
                return true;
        }
    }
    return false;
}
function walkable(x, y) {
    const r = Math.hypot(x - PARK_CENTER.x, y - PARK_CENTER.y);
    if (Math.abs(x) < 1.1 && y < 0 && y > -17.5)
        return true; // path to the gate is always open
    if (inArea(x, y))
        return true;
    if (r > OUTER_R)
        return false;
    if (r <= INNER_R)
        return true;
    return sectorAt(x, y).lv <= g.park;
}
// ground footprints measured in Blender: [centre x, centre y, half length, half width, turn°] per object of a layer
const FOOT = {
    water: [[0.26, -1.2, .87, .6, 0]], quiet: [[0, 4.3, 1.66, .85, 0]], cafe: [[10.13, 9.06, 1.95, 1.82, -50]], bath: [[-10.13, 9.06, 2, 1.83, 50]],
    sitter: [[0, 12.66, 2.2, 2.1, 0]], clean: [[12.3, .6, 1.64, 1.5, -90]], hurdle1: [[10.06, 4.68, .77, .25, 22]], hurdle2: [[-2.7, -3.4, .77, .25, 35]],
    aframe: [[10.47, -2.77, 1.21, .44, -18]], tunnel: [[-10.35, 4.31, 1.65, .72, 161]], weave: [[0, -4.6, 1.3, .25, 0]], tire: [[-3.62, 10.4, .82, .3, 110]],
    mud: [[-8.97, -8.58, 2.55, 1.82, 136]], pool: [[9.21, -7.74, 2.6, 2, -132]],
    seatL_b: [[-3.54, .56, .83, .29, 90]], seatL_s: [[-4.4, .56, .3, .3, 0]], seatR_b: [[3.54, .56, .83, .29, -90]], seatR_s: [[4.4, .56, .3, .3, 0]],
    entry0_b: [[-2.64, -10.2, .83, .29, 90]], entry0_s: [[-3.5, -10.2, .3, .3, 0]], entry1_b: [[2.64, -10.2, .83, .29, -90]], entry1_s: [[3.5, -10.2, .3, .3, 0]],
    entry2_b: [[-2.64, -13.6, .83, .29, 90]], entry2_s: [[-3.5, -13.6, .3, .3, 0]], entry3_b: [[2.64, -13.6, .83, .29, -90]], entry3_s: [[3.5, -13.6, .3, .3, 0]],
};
const NAV = { x0: -48, y0: -18.5, cs: .3, nx: 350, ny: 222 };
let navCell = new Int16Array(NAV.nx * NAV.ny); // 0 open · -1 locked / off the park · n>0 blocked by layer n
let navLayers = [''], navSig = '';
const cellOf = (x, y) => { const i = Math.floor((x - NAV.x0) / NAV.cs), j = Math.floor((y - NAV.y0) / NAV.cs); return i < 0 || j < 0 || i >= NAV.nx || j >= NAV.ny ? -1 : j * NAV.nx + i; };
const cellXY = (c) => [NAV.x0 + (c % NAV.nx + .5) * NAV.cs, NAV.y0 + (Math.floor(c / NAV.nx) + .5) * NAV.cs];
function buildNav() {
    const P = placed();
    const sig = g.park + '|' + P.map(p => p.layer).join(',') + '|' + ITEMS.filter(i => i.area && g.lv[i.key]).map(i => i.key).join(',');
    refreshCourse();
    const cm = META.layers.cart;
    if (cm)
        FOOT.cart = [[cm.wx, cm.wy, .95, .65, -50]];
    if (sig === navSig)
        return;
    navSig = sig;
    navCell = new Int16Array(NAV.nx * NAV.ny);
    navLayers = [''];
    for (let c = 0; c < navCell.length; c++) {
        const [x, y] = cellXY(c);
        if (!walkable(x, y) && !(Math.abs(x) < 1.1 && y < -12 && y > GATE[1] - 1.6))
            navCell[c] = -1;
    } // the gate path stays open
    const PAD = .22; // body radius of a dog / owner
    const feet = [];
    for (const p of P)
        for (const f of FOOT[p.layer] ?? [])
            feet.push([p.layer, f]);
    for (const a of AREAS)
        if (g.park >= a.lv)
            for (const f of AART[a.key]?.foot ?? [])
                if (own(a.key, f[5]))
                    feet.push(['area_' + a.key, f]);
    for (const d of DECOR?.foot ?? [])
        if (d.item ? (g.lv[d.item] ?? 0) > 0 : d.lamp !== undefined ? lampOpen(d.lamp) : sectorOpen(d.f[0], d.f[1]))
            feet.push(['decor_' + d.g, d.f]);
    if (seaOpen() && AART.water)
        feet.push(['sea', [SEA.x, SEA.y, SEA.rx + .3, SEA.ry + .3, 0]]);
    if (pitOpen())
        feet.push(['pit', [PIT.x, PIT.y, 1.75, 1.75, 0]]);
    for (const [layer, f] of feet) {
        const id = navLayers.push(layer) - 1;
        const [fx, fy, hx, hy, deg] = f;
        const a = deg * Math.PI / 180, ca = Math.cos(a), sa = Math.sin(a);
        const r = Math.hypot(hx, hy) + PAD;
        for (let j = Math.max(0, Math.floor((fy - r - NAV.y0) / NAV.cs)); j <= Math.min(NAV.ny - 1, Math.floor((fy + r - NAV.y0) / NAV.cs)); j++)
            for (let i = Math.max(0, Math.floor((fx - r - NAV.x0) / NAV.cs)); i <= Math.min(NAV.nx - 1, Math.floor((fx + r - NAV.x0) / NAV.cs)); i++) {
                const c = j * NAV.nx + i;
                const [x, y] = cellXY(c);
                const dx = x - fx, dy = y - fy;
                const lx = dx * ca + dy * sa, ly = -dx * sa + dy * ca;
                if (Math.abs(lx) <= hx + PAD && Math.abs(ly) <= hy + PAD && navCell[c] === 0)
                    navCell[c] = id;
            }
    }
    // something new was built where someone stands (a table, a hedge): step them out to the nearest open spot
    for (const m of [...dogs.values(), ...owners.values(), ...(myDog ? [myDog] : [])]) {
        const a2 = m;
        if (a2.hidden || a2.mode === 'sit' || a2.act || a2.race || a2.ev !== undefined)
            continue;
        const c = cellOf(m.x, m.y);
        if (c < 0 || navCell[c] <= 0 || navLayers[navCell[c]] === m.pass)
            continue;
        const o = nearestOpen(c, m.pass);
        if (o < 0)
            continue;
        const [x, y] = cellXY(o);
        m.x = x;
        m.y = y;
        m.wp = [];
        m.tx = x;
        m.ty = y;
    }
}
// a cell can be entered when it is open, or blocked only by the thing this walker is allowed into (pool, mud, its bench)
const passable = (c, pass, esc) => c >= 0 && (navCell[c] === 0 || (navCell[c] > 0 && (navLayers[navCell[c]] === pass || navCell[c] === esc)));
function lineOk(ax, ay, bx, by, pass, esc) {
    const n = Math.ceil(Math.hypot(bx - ax, by - ay) / (NAV.cs * .15)); // fine enough that stepTo never meets a cell this skipped
    for (let k = 1; k <= n; k++) {
        const t = k / n;
        if (!passable(cellOf(ax + (bx - ax) * t, ay + (by - ay) * t), pass, esc))
            return false;
    }
    return true;
}
function nearestOpen(c, pass) {
    if (passable(c, pass))
        return c;
    if (c < 0)
        return -1;
    const seen = new Uint8Array(navCell.length);
    const q = [c];
    seen[c] = 1;
    for (let h = 0; h < q.length && h < 6000; h++) {
        const u = q[h];
        if (passable(u, pass))
            return u;
        const ui = u % NAV.nx, uj = Math.floor(u / NAV.nx);
        for (const [di, dj] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) {
            const i = ui + di, j = uj + dj;
            if (i < 0 || j < 0 || i >= NAV.nx || j >= NAV.ny)
                continue;
            const v = j * NAV.nx + i;
            if (!seen[v] && navCell[v] !== -1) {
                seen[v] = 1;
                q.push(v);
            }
        }
    }
    return -1;
}
// A* on the grid (8 directions, no corner cutting), then the path is pulled straight where the way is clear
function findPath(ax, ay, bx, by, pass) {
    const s0 = cellOf(ax, ay);
    const esc = s0 >= 0 && navCell[s0] > 0 && navLayers[navCell[s0]] !== pass ? navCell[s0] : undefined;
    const goal = nearestOpen(cellOf(bx, by), pass);
    if (s0 < 0 || goal < 0)
        return null;
    const N = navCell.length;
    const gS = new Float32Array(N).fill(1e9), from = new Int32Array(N).fill(-1), closed = new Uint8Array(N);
    const gi = goal % NAV.nx, gj = Math.floor(goal / NAV.nx);
    const hh = (c) => { const di = Math.abs(c % NAV.nx - gi), dj = Math.abs(Math.floor(c / NAV.nx) - gj); return Math.max(di, dj) + .414 * Math.min(di, dj); };
    const fS = new Float32Array(N).fill(1e9);
    gS[s0] = 0;
    fS[s0] = hh(s0);
    const heap = [s0];
    const push = (v) => { heap.push(v); let i = heap.length - 1; while (i > 0) {
        const pI = (i - 1) >> 1;
        if (fS[heap[pI]] <= fS[heap[i]])
            break;
        [heap[pI], heap[i]] = [heap[i], heap[pI]];
        i = pI;
    } };
    const pop = () => { const top = heap[0], last = heap.pop(); if (heap.length) {
        heap[0] = last;
        let i = 0;
        for (;;) {
            const l = 2 * i + 1, r = l + 1;
            let m = i;
            if (l < heap.length && fS[heap[l]] < fS[heap[m]])
                m = l;
            if (r < heap.length && fS[heap[r]] < fS[heap[m]])
                m = r;
            if (m === i)
                break;
            [heap[m], heap[i]] = [heap[i], heap[m]];
            i = m;
        }
    } return top; };
    let found = false, it = 0;
    while (heap.length && it++ < 80000) {
        const u = pop();
        if (u === goal) {
            found = true;
            break;
        }
        if (closed[u])
            continue;
        closed[u] = 1;
        const ui = u % NAV.nx, uj = Math.floor(u / NAV.nx);
        for (let dj = -1; dj <= 1; dj++)
            for (let di = -1; di <= 1; di++) {
                if (!di && !dj)
                    continue;
                const i = ui + di, j = uj + dj;
                if (i < 0 || j < 0 || i >= NAV.nx || j >= NAV.ny)
                    continue;
                const v = j * NAV.nx + i;
                if (closed[v] || !passable(v, pass, esc))
                    continue;
                if (di && dj && (!passable(uj * NAV.nx + i, pass, esc) || !passable(j * NAV.nx + ui, pass, esc)))
                    continue;
                const ng = gS[u] + (di && dj ? 1.414 : 1);
                if (ng < gS[v]) {
                    gS[v] = ng;
                    fS[v] = ng + hh(v);
                    from[v] = u;
                    push(v);
                }
            }
    }
    if (!found)
        return null;
    const cells = [];
    for (let c = goal; c !== -1; c = from[c])
        cells.push(c);
    cells.reverse();
    const pts = cells.map(cellXY);
    const out = [];
    let cx = ax, cy = ay, k = 0;
    while (k < pts.length - 1) {
        let far = k + 1;
        for (let m = pts.length - 1; m > k + 1; m--)
            if (lineOk(cx, cy, pts[m][0], pts[m][1], pass, esc)) {
                far = m;
                break;
            }
        out.push(pts[far]);
        [cx, cy] = pts[far];
        k = far;
    }
    return out;
}
function goTo(p, x, y) {
    p.tx = x;
    p.ty = y;
    p.wp = [];
    p.prog = undefined;
    if (lineOk(p.x, p.y, x, y, p.pass, (() => { const c = cellOf(p.x, p.y); return c >= 0 && navCell[c] > 0 ? navCell[c] : undefined; })()))
        return;
    const path = findPath(p.x, p.y, x, y, p.pass);
    if (!path) {
        p.tx = p.x;
        p.ty = p.y;
        return;
    } // nowhere to go from here: stay and pick again
    const goalOk = passable(cellOf(x, y), p.pass);
    if (!path.length) {
        if (!goalOk) {
            p.tx = p.x;
            p.ty = p.y;
        }
        p.wp = [];
        return;
    }
    const last = path[path.length - 1];
    if (!goalOk) {
        p.tx = last[0];
        p.ty = last[1];
        path.pop();
    } // stop at the nearest open spot
    else if (Math.hypot(last[0] - x, last[1] - y) < .3)
        path.pop();
    // the path starts from the centre of our cell; if the straight bit from where we really stand to the first corner clips a blocked cell, go via that centre
    const c0 = cellOf(p.x, p.y), f = path[0] ?? [p.tx, p.ty];
    if (c0 >= 0 && !lineOk(p.x, p.y, f[0], f[1], p.pass, navCell[c0] > 0 ? navCell[c0] : undefined))
        path.unshift(cellXY(c0));
    p.wp = path;
}
function placed() {
    const L = g.lv, out = [];
    const add = (layer, key, flat = false) => { if (META.layers[layer])
        out.push({ layer, key, flat }); };
    if (L.water)
        add('water', 'water');
    const sideL = L.bench >= 1, shL = L.shade >= 1, sideR = L.bench >= 2, shR = L.shade >= 2;
    if (sideL)
        add('seatL_b', 'bench');
    if (shL)
        add('seatL_s', 'shade');
    if (sideR)
        add('seatR_b', 'bench');
    if (shR)
        add('seatR_s', 'shade');
    if (L.quiet)
        add('quiet', 'quiet');
    if (g.park >= 2 && L.seats)
        for (const i of L.seats >= 2 ? [0, 1, 2, 3] : [0, 1]) {
            add(`entry${i}_b`, 'seats');
            add(`entry${i}_s`, 'seats');
        }
    if (L.hurdle) {
        add('hurdle2', 'hurdle');
        if (L.hurdle >= 2 && g.park >= 3)
            add('hurdle1', 'hurdle');
    }
    for (const k of ['aframe', 'weave', 'tire', 'tunnel', 'clean', 'bath', 'sitter'])
        if (L[k])
            add(k, k);
    for (const k of ['mud', 'pool', 'toys'])
        if (L[k])
            add(k, k, true);
    if (g.cafe)
        add(S.zoneLevel(g, 'cafe') >= 3 ? 'cafe' : 'cart', 'cafe');
    return out;
}
// where each not-yet-built thing would stand (shown as a plot you can tap)
const PLOT_LAYER = { water: 'water', bench: 'seatL_b', shade: 'seatL_s', quiet: 'quiet', seats: 'entry0', hurdle: 'hurdle2', aframe: 'aframe', weave: 'weave', tire: 'tire', tunnel: 'tunnel', clean: 'clean', bath: 'bath', sitter: 'sitter', mud: 'mud', pool: 'pool', toys: 'water' };
const BLOCK_R = { clean: 2.4, bath: 2.6, sitter: 2.6, cafe: 2.4, cart: 1.4, pool: 2.6, mud: 2.2, quiet: 1.8, water: .9, tunnel: 1.2, aframe: 1.2, weave: 1.4, tire: .9, hurdle1: .8, hurdle2: .8 };
const free = (x, y) => { const c = cellOf(x, y); return c >= 0 && navCell[c] === 0; };
const SEATS = [
    { x: -3.46, y: .56, flip: false, taken: null, layer: 'seatL_b', need: () => g.lv.bench >= 1 },
    { x: 3.46, y: .56, flip: true, taken: null, layer: 'seatR_b', need: () => g.lv.bench >= 2 },
    { x: -2.56, y: -10.2, flip: false, taken: null, layer: 'entry0_b', need: () => g.park >= 2 && g.lv.seats >= 1 },
    { x: 2.56, y: -10.2, flip: true, taken: null, layer: 'entry1_b', need: () => g.park >= 2 && g.lv.seats >= 1 },
    { x: -2.56, y: -13.6, flip: false, taken: null, layer: 'entry2_b', need: () => g.park >= 2 && g.lv.seats >= 2 },
    { x: 2.56, y: -13.6, flip: true, taken: null, layer: 'entry3_b', need: () => g.park >= 2 && g.lv.seats >= 2 },
];
// ---------- agents
let rs = 7;
const rnd = () => (rs = rs * 16807 % 2147483647) / 2147483647;
const dogs = new Map();
const owners = new Map();
const GATE = [0, -16.9];
function randomFree(cx = 0, cy = .56, r = OUTER_R) {
    for (let i = 0; i < 60; i++) {
        const a = rnd() * 6.283, d = Math.sqrt(rnd()) * r;
        const x = cx + Math.cos(a) * d, y = cy + Math.sin(a) * d;
        if (free(x, y))
            return [x, y];
    }
    return [rnd() * 6 - 3, rnd() * 6 - 2];
}
function itemSpot(key) {
    const p = placed().find(q => q.key === key);
    if (!p)
        return null;
    const m = META.layers[p.layer];
    for (let i = 0; i < 20; i++) {
        const a = rnd() * 6.283, d = (BLOCK_R[p.layer] ?? 1) + .5 + rnd() * 1.2;
        const x = m.wx + Math.cos(a) * d, y = m.wy + Math.sin(a) * d;
        if (free(x, y))
            return [x, y];
    }
    return null;
}
function planDog(d) {
    if (d.tr) {
        const [sx, sy] = COURSE0[0].a;
        goTo(d, sx + 1.2 + rnd() * 1.6, sy - 1.6 - rnd() * 1.2);
        d.mode = 'walk';
        d.wait = 1 + rnd() * 2;
        return;
    } // waiting for a turn in the timed agility run
    const prof = DOGS[d.k];
    const like = prof.likeItem && g.lv[prof.likeItem] ? itemSpot(prof.likeItem) : null;
    const r = rnd();
    if (like && r < .35) {
        goTo(d, like[0], like[1]);
        d.mode = prof.style === 'ball' ? 'run' : 'walk';
        d.around = like;
        d.loops = 2 + Math.floor(rnd() * 3);
        return;
    }
    if (prof.style === 'quiet') {
        const q = itemSpot('quiet') ?? itemSpot('bench');
        if (q) {
            goTo(d, q[0], q[1]);
            d.mode = 'walk';
            return;
        }
    }
    if (prof.style === 'edge') {
        for (let i = 0; i < 20; i++) {
            const a = rnd() * 6.283, rr = 6.4 + rnd() * 2.4;
            const x = Math.cos(a) * rr, y = .56 + Math.sin(a) * rr;
            if (free(x, y)) {
                goTo(d, x, y);
                break;
            }
        }
        d.mode = 'walk';
        return;
    }
    const open = AREAS.filter(a => g.park >= a.lv);
    if (open.length && rnd() < .25) {
        const a = open[Math.floor(rnd() * open.length)];
        if (a.key === 'cafe' && XMAS && AART.cafe && rnd() < .55) { // December: play in the snow by the snowman
            if (rnd() < .5) {
                const ang = rnd() * 6.283;
                goTo(d, SNOWMAN[0] + Math.cos(ang) * 1.6, SNOWMAN[1] + Math.sin(ang) * 1.2);
                d.mode = 'run';
                d.around = SNOWMAN;
                d.loops = 3 + Math.floor(rnd() * 3);
                return;
            }
            const spots = [[-1.6, -.8], [1.6, -.8], [0, -1.4]].map(o => [SNOWMAN[0] + o[0], SNOWMAN[1] + o[1]]).filter(p => ![...dogs.values()].some(q => q !== d && q.act === 'snow' && Math.hypot(q.tx - p[0], q.ty - p[1]) < 1));
            if (spots.length) {
                const p = spots[Math.floor(rnd() * spots.length)];
                d.act = 'snow';
                d.ph = 0;
                goTo(d, p[0], p[1]);
                d.mode = 'walk';
                return;
            }
        }
        if (a.key === 'agility' && AART.agility && !courseBy && !trial && courseAny() && rnd() < .75) {
            courseBy = d.k;
            d.act = 'course';
            d.ph = 0;
            goTo(d, COURSE[0].a[0], COURSE[0].a[1]);
            d.mode = 'walk';
            return;
        }
        if (a.key === 'agility' && AART.agility && agSpots().length) {
            const sps = agSpots();
            const sp = sps[Math.floor(rnd() * sps.length)];
            goTo(d, sp[0] + (rnd() - .5) * 2, sp[1] - 1.4);
            d.mode = 'run';
            d.around = sp;
            d.loops = 2 + Math.floor(rnd() * 3);
            return;
        }
        if (a.key === 'festival' && pitOpen() && !d.dirty && rnd() < .5 && inPit() < PIT_MAX) {
            d.act = 'pit';
            d.ph = 0;
            goTo(d, ...edgeNear(PIT, d.x, d.y, 1.45));
            d.mode = 'walk';
            return;
        }
        if (a.key === 'water' && AART.water && !d.dirty && rnd() < .6) {
            if (!boatBy && own('water', 'boat') && rnd() < .3) {
                boatBy = d.k;
                d.act = 'boat';
            }
            else
                d.act = 'sea';
            d.ph = 0;
            goTo(d, ...edgeNear(SEA, d.x, d.y, 1.25));
            d.mode = 'walk';
            return;
        }
        for (let i = 0; i < 20; i++) {
            const t = rnd() * 6.283, r = Math.sqrt(rnd()) * .8;
            const x = a.c[0] + Math.cos(t) * a.h[0] * r, y = a.c[1] + Math.sin(t) * a.h[1] * r;
            if (free(x, y)) {
                goTo(d, x, y);
                break;
            }
        }
    }
    else {
        const [x, y] = randomFree();
        goTo(d, x, y);
    }
    d.mode = prof.style === 'ball' && rnd() < .6 ? 'run' : 'walk';
}
function arrive(k, count = true, inside = false) {
    const [x, y] = inside ? randomFree(0, .56, 7.5) : GATE;
    const d = { k, x, y, tx: 0, ty: -8, mode: 'walk', pose: 'walkA', wait: 0, flip: false, phase: rnd() * 6, since: performance.now(), loops: 0 };
    if (inside)
        planDog(d);
    dogs.set(k, d);
    owners.set(k, { k, x: x + .6, y: y - .4, tx: x, ty: y, mode: 'walk', act: 'follow', until: performance.now() + 8000, flip: false, phase: rnd() * 6, seat: null });
    if (count) {
        S.visit(g, k);
        save();
    }
}
function leave(k) {
    const d = dogs.get(k), o = owners.get(k);
    if (d) {
        if (d.act === 'bath' || d.hidden || d.race || d.ev || d.tr)
            return;
        d.act = undefined;
        d.pass = undefined;
        d.mode = 'leave';
        goTo(d, GATE[0], GATE[1] - 1);
        d.wait = 0;
    }
    if (o) {
        if (o.seat)
            o.seat.taken = null;
        o.seat = null;
        o.act = 'leave';
        goTo(o, GATE[0] + .5, GATE[1] - 1);
    }
}
let nextChange = performance.now() + 3000;
function manageVisitors(t) {
    const present = [...dogs.values()].filter(a => a.mode !== 'leave').map(a => a.k);
    if (present.length < S.capacity(g) && t > nextChange - 2500) {
        const k = S.nextVisitor(g, [...dogs.keys()]);
        if (k) {
            arrive(k);
            nextChange = t + 5000 + rnd() * 5000;
        }
        return;
    }
    if (t > nextChange && present.length) {
        const old = present.map(k => dogs.get(k)).filter(a => t - a.since > 45000);
        if (old.length)
            leave(old[Math.floor(rnd() * old.length)].k);
        nextChange = t + 25000 + rnd() * 20000;
    }
}
function planOwner(o, t) {
    const d = dogs.get(o.k);
    const r = rnd();
    if (o.seat) {
        o.seat.taken = null;
        o.seat = null;
        o.pass = undefined;
    }
    const seats = SEATS.filter(s => s.need() && !s.taken);
    if (seats.length && r < .35) {
        const s = seats[Math.floor(rnd() * seats.length)];
        s.taken = o.k;
        o.seat = s;
        o.act = 'sit';
        o.pass = s.layer;
        goTo(o, s.x, s.y);
        o.until = t + 15000 + rnd() * 20000;
        S.track(g, 'd_sit');
        return;
    }
    if (d && r < .6) {
        o.act = 'play';
        o.until = t + 8000 + rnd() * 6000;
        return;
    }
    if (g.cafe && r < .72) {
        const m = META.layers[S.zoneLevel(g, 'cafe') >= 3 ? 'cafe' : 'cart'];
        const a = Math.atan2(m.wy - .56, m.wx);
        goTo(o, m.wx - Math.cos(a) * 2.8, m.wy - Math.sin(a) * 2.8);
        o.act = 'cafe';
        o.until = t + 9000 + rnd() * 8000;
        return;
    }
    o.act = 'follow';
    o.until = t + 10000 + rnd() * 10000;
}
function step(p, speed, dt) {
    if (p.wp && p.wp.length) {
        const [wx, wy] = p.wp[0];
        if (Math.hypot(wx - p.x, wy - p.y) < .15) {
            p.wp.shift();
            return step(p, speed, dt);
        }
        const q = { x: p.x, y: p.y, tx: wx, ty: wy, flip: p.flip, pass: p.pass };
        const ox = p.x, oy = p.y;
        stepTo(q, speed, dt);
        p.x = q.x;
        p.y = q.y;
        p.flip = q.flip;
        if (p.x === ox && p.y === oy) {
            p.wp = [];
            p.tx = p.x;
            p.ty = p.y;
            return true;
        } // blocked: stop and let the walker pick again
        return false;
    }
    return stepTo(p, speed, dt);
}
function stepTo(p, speed, dt) {
    const dx = p.tx - p.x, dy = p.ty - p.y, dist = Math.hypot(dx, dy);
    if (dist < .05)
        return true;
    const s_ = Math.min(dist, speed * dt);
    const nx = p.x + dx / dist * s_, ny = p.y + dy / dist * s_;
    const here = cellOf(p.x, p.y), esc = here >= 0 && navCell[here] > 0 ? navCell[here] : undefined;
    const nc = cellOf(nx, ny);
    // never into a locked area; never into an object, except to step out of the one we stand in (after leaving a bench)
    if (nc < 0 || navCell[nc] === -1 || (!passable(nc, p.pass, esc) && passable(here, p.pass))) {
        p.tx = p.x;
        p.ty = p.y;
        p.wp = [];
        return true;
    }
    p.x = nx;
    p.y = ny;
    if (Math.abs(dx) > .02)
        p.flip = dx < 0;
    return false;
}
// last resort for someone going home with no path: walk straight at the gate (rare; better than standing forever)
function straightTo(p, x, y, speed, dt) { const dx = x - p.x, dy = y - p.y, l = Math.hypot(dx, dy); if (l < .05)
    return; const s_ = Math.min(l, speed * dt); p.x += dx / l * s_; p.y += dy / l * s_; p.tx = p.x; p.ty = p.y; p.flip = dx < 0; }
// like straightTo but never into a locked (forest) cell: slides along x or y when the straight step is refused
function slideTo(p, x, y, speed, dt) {
    const dx = x - p.x, dy = y - p.y, l = Math.hypot(dx, dy);
    if (l < .05)
        return;
    const s_ = Math.min(l, speed * dt);
    const ok = (ax, ay) => { const c = cellOf(ax, ay); return c >= 0 && navCell[c] !== -1; };
    for (const [mx, my] of [[dx / l * s_, dy / l * s_], [Math.sign(dx) * s_, 0], [0, Math.sign(dy) * s_]])
        if (ok(p.x + mx, p.y + my)) {
            p.x += mx;
            p.y += my;
            break;
        }
    p.tx = p.x;
    p.ty = p.y;
    p.flip = dx < 0;
}
// walkers that make no progress for 2.5 s pick a new goal instead of pushing against something forever
function unlockNudge(p, dt) {
    const c = cellOf(p.x, p.y);
    if (c >= 0 && navCell[c] !== -1)
        return false;
    if (Math.abs(p.x) < 1.1 && p.y < 0)
        return false; // the path to the gate
    const dx = PARK_CENTER.x - p.x, dy = PARK_CENTER.y - p.y, l = Math.hypot(dx, dy) || 1;
    p.x += dx / l * 1.2 * dt;
    p.y += dy / l * 1.2 * dt;
    p.wp = [];
    p.tx = p.x;
    p.ty = p.y;
    return true;
}
function stuckCheck(p, t) {
    if (!p.prog) {
        p.prog = [p.x, p.y, t];
        return false;
    }
    if (Math.hypot(p.x - p.prog[0], p.y - p.prog[1]) > .25) {
        p.prog = [p.x, p.y, t];
        return false;
    }
    if (t - p.prog[2] > 2500 && Math.hypot(p.tx - p.x, p.ty - p.y) > .3) {
        p.prog = [p.x, p.y, t];
        return true;
    }
    return false;
}
// pool and mud pit footprints on the ground (world metres). Estimated from the renders; to be measured in Blender.
// measured in Blender: pool water 4.1 x 2.9 m turned -132°, surface 0.48; mud 4.4 x 3.6 m turned 136°, surface 0.33; bench seat 0.71
const POOL = { x: 9.21, y: -7.74, rx: 1.95, ry: 1.35, rot: -132 * Math.PI / 180, rect: true }, MUD = { x: -8.89, y: -8.65, rx: 2.0, ry: 1.55, rot: 136 * Math.PI / 180, rect: false };
const WATER_Z = .48, POOL_FLOOR_Z = .2, MUD_Z = .33;
// the beach (water area, Lv8): the sea in front, measured from pp_beach (water 7.4 x 4.0 m round (-38,-8.9), surface at ground level)
const SEA = { x: -38, y: -8.9, rx: 6.6, ry: 3.4, rot: 0, rect: false }, SEA_Z = .17;
const BOAT = { x: -33.6, y: -9.0, z: .22 }; // the yellow inflatable boat: one dog naps in it at a time
let boatBy = null;
const FLOATS = [[BOAT.x, BOAT.y, 1.7], [-42.4, -8.6, .9], [-38.4, -10.9, 1.4]]; // boat, ring, air mattress: swimmers paddle around them
function seaPt(k) { for (let i = 0; i < 20; i++) {
    const p = ellPt(SEA, k);
    if (FLOATS.filter((_, i) => own('water', i ? 'floats' : 'boat')).every(f => Math.hypot(p[0] - f[0], p[1] - f[1]) > f[2]))
        return p;
} return [SEA.x - 2, SEA.y + 1]; }
// festival ball pit (pp_festival: radius 1.75 m at (6.0,35.0), balls up to ~0.6 m): up to 3 dogs roll in it
const PIT = { x: 6.0, y: 35.0, rx: 1.45, ry: 1.45, rot: 0, rect: false }, PIT_TOP = .62, PIT_MAX = 3;
const pitOpen = () => PIT_READY && g.park >= (AREAS.find(a => a.key === 'festival')?.lv ?? 99) && !!AART.festival && own('festival', 'pit');
const inPit = () => [...dogs.values()].filter(d => d.act === 'pit').length;
// agility: course pieces dogs run round (pp_agility)
const AG_SPOTS = [[-36.4, 22.6], [-33.2, 24.6], [-29.4, 25.6], [-26.4, 24.6], [-27.0, 22.2], [-29.8, 19.8], [-35.2, 18.9], [-32.4, 19.0], [-37.2, 20.4], [-39.0, 22.2]];
const COURSE0 = (() => {
    const P = [[-38.9, 20.0], [-38.49, 20.21], [-35.91, 20.59], [-35.84, 21.78], [-36.97, 23.43], [-34.56, 24.6], [-31.84, 24.6], [-30.85, 25.6], [-27.95, 25.6],
        [-25.92, 25.48], [-26.88, 23.72], [-26.44, 23.64], [-27.56, 20.76], [-29.8, 20.9], [-29.8, 18.7], [-30.49, 19.0], [-34.31, 19.0], [-35.0, 19.88], [-35.3, 18.4], [-37.4, 19.4]];
    const K = ['run', 'seesaw', 'run', 'jump', 'run', 'aframe', 'run', 'weave', 'run', 'jump', 'run', 'tunnel', 'run', 'tire', 'run', 'walk', 'run', 'jump', 'run'];
    const V = { run: 3.0, jump: 3.0, aframe: 1.7, weave: 1.6, tunnel: 2.4, tire: 2.8, walk: 1.7, seesaw: 1.5 };
    return K.map((k, i) => ({ a: P[i], b: P[i + 1], k, v: V[k] }));
})();
const SEG_PIECE = { jump: 'hurdles', aframe: 'aframe', weave: 'weave', tunnel: 'tunnel', tire: 'tire', walk: 'walk', seesaw: 'seesaw' };
let COURSE = COURSE0, courseSig = '';
// pieces not bought yet are run straight past
function refreshCourse() { const sg = Object.values(SEG_PIECE).map(p => +own('agility', p)).join(''); if (sg === courseSig)
    return; courseSig = sg; COURSE = COURSE0.map(q => SEG_PIECE[q.k] && !own('agility', SEG_PIECE[q.k]) ? { ...q, k: 'run', v: 3.0 } : q); }
const courseAny = () => Object.values(SEG_PIECE).some(p => own('agility', p));
const AG_PIECE = ['hurdles', 'aframe', 'weave', 'hurdles', 'tunnel', 'tire', 'hurdles', 'walk', 'seesaw', 'seesaw'];
const agSpots = () => AG_SPOTS.filter((_, i) => own('agility', AG_PIECE[i]));
let courseBy = null;
const SNOWMAN = [30.9, 17.2]; // pp_xmas snowman on its drift (café plaza, December)
// height of the paws above the lawn, sideways sway (weave) and hidden (tunnel) along a segment, t in 0..1
function segFx(s, t) {
    const tri = 1 - Math.abs(2 * t - 1);
    switch (s.k) {
        case 'jump': return { z: .78 * Math.sin(Math.PI * t), side: 0, hide: false };
        case 'tire': return { z: .62 * Math.sin(Math.PI * t), side: 0, hide: false };
        case 'aframe': return { z: 1.24 * tri, side: 0, hide: false };
        case 'seesaw': return { z: .58 * Math.min(1, tri * 1.4), side: 0, hide: false };
        case 'walk': return { z: .8 * Math.min(1, tri / .48), side: 0, hide: false };
        case 'weave': return { z: 0, side: .3 * Math.sin(t * Math.PI * 8), side2: 0, hide: false };
        case 'tunnel': return { z: 0, side: 0, hide: t > .1 && t < .9 };
        default: return { z: 0, side: 0, hide: false };
    }
}
const BALL_R = .15, BALL_COLS = ['#F58A8A', '#FFD873', '#7FB2EE', '#7DD496', '#F9AECB', '#B79AEA'], BALL_COLS_X = ['#E8423F', '#2FA84F', '#F7F4EE', '#F2B33D'];
let balls = [];
function initBalls() {
    const r = new (class {
        constructor() {
            this.s = 7;
        }
        n() { this.s = (this.s * 16807) % 2147483647; return this.s / 2147483647; }
    })();
    balls = [];
    for (let i = 0; i < 46; i++) {
        const a = r.n() * 6.283, d = Math.sqrt(r.n()) * 1.5;
        balls.push({ hx: PIT.x + Math.cos(a) * d, hy: PIT.y + Math.sin(a) * d * .98, x: PIT.x + Math.cos(a) * d, y: PIT.y + Math.sin(a) * d * .98, z: 0, vx: 0, vy: 0, vz: 0, c: (XMAS ? BALL_COLS_X : BALL_COLS)[i % (XMAS ? 4 : 6)] });
    }
}
function ballStep(dt) {
    if (!balls.length)
        initBalls();
    const pushers = [...dogs.values()].filter(d => d.act === 'pit' && inEll(PIT, d.x, d.y, 1.1));
    for (const b of balls) {
        for (const d of pushers) {
            const dx = b.x - d.x, dy = b.y - d.y, l = Math.hypot(dx, dy);
            if (l < .42 && l > .001) {
                const f = (.42 - l) * 3;
                b.vx += dx / l * f * dt * 8;
                b.vy += dy / l * f * dt * 8;
                if (b.z < .02 && Math.random() < dt * 3) {
                    b.vz = 1.0 + Math.random() * 1.4;
                    b.vx += (Math.random() - .5) * .8;
                    b.vy += (Math.random() - .5) * .8;
                }
            }
        }
        b.vx += (b.hx - b.x) * .9 * dt;
        b.vy += (b.hy - b.y) * .9 * dt; // balls slowly settle back and fill the gaps
        b.vz -= 9.8 * dt;
        b.z = Math.max(0, b.z + b.vz * dt);
        if (b.z === 0) {
            b.vz = b.vz < -1 ? -b.vz * .35 : 0;
            b.vx *= Math.pow(.05, dt);
            b.vy *= Math.pow(.05, dt);
        }
        b.x += b.vx * dt;
        b.y += b.vy * dt;
        const dx = b.x - PIT.x, dy = b.y - PIT.y, l = Math.hypot(dx, dy);
        if (l > 1.55) {
            b.x = PIT.x + dx / l * 1.55;
            b.y = PIT.y + dy / l * 1.55;
            const vn = (b.vx * dx + b.vy * dy) / l;
            if (vn > 0) {
                b.vx -= 1.6 * vn * dx / l;
                b.vy -= 1.6 * vn * dy / l;
            }
        }
    }
}
function drawBall(b) {
    const [X, Y] = W2S(b.x, b.y, PIT_TOP - .1 + b.z);
    const r = Math.max(1.5, BALL_R * 72 * cam.s);
    const gr = ctx.createRadialGradient(X - r * .35, Y - r * .35, r * .1, X, Y, r);
    gr.addColorStop(0, '#fff');
    gr.addColorStop(.25, b.c);
    gr.addColorStop(1, b.c);
    ctx.fillStyle = gr;
    ctx.beginPath();
    ctx.arc(X, Y - r, r, 0, 6.283);
    ctx.fill();
}
const seaOpen = () => g.park >= (AREAS.find(a => a.key === 'water')?.lv ?? 99) && BUILT.includes('water');
const toLocal = (e, x, y) => { const c = Math.cos(-e.rot), s_ = Math.sin(-e.rot), dx = x - e.x, dy = y - e.y; return [dx * c - dy * s_, dx * s_ + dy * c]; };
const toWorld = (e, lx, ly) => { const c = Math.cos(e.rot), s_ = Math.sin(e.rot); return [e.x + lx * c - ly * s_, e.y + lx * s_ + ly * c]; };
const inEll = (e, x, y, k = 1) => { const [lx, ly] = toLocal(e, x, y); return e.rect ? Math.abs(lx) <= e.rx * k && Math.abs(ly) <= e.ry * k : (lx / (e.rx * k)) ** 2 + (ly / (e.ry * k)) ** 2 <= 1; };
// a point on the outline scaled by k (k<1 inside, k>1 outside); for the pool rectangle the outline is the rectangle
const ellPt = (e, k, a = rnd() * 6.283) => {
    let lx = Math.cos(a), ly = Math.sin(a);
    if (e.rect) {
        const m = Math.max(Math.abs(lx) / 1, Math.abs(ly) / 1);
        lx /= m;
        ly /= m;
    }
    if (k < 1) {
        const r = Math.sqrt(rnd());
        lx *= r;
        ly *= r;
    }
    return toWorld(e, lx * e.rx * k, ly * e.ry * k);
};
function edgeNear(e, x, y, k = 1.55) {
    const [lx, ly] = toLocal(e, x, y);
    for (let i = 0; i < 12; i++) {
        const a = Math.atan2(ly / e.ry, lx / e.rx) + (i % 2 ? 1 : -1) * Math.floor((i + 1) / 2) * .5;
        const pt = ellPt(e, k, a);
        if (walkable(pt[0], pt[1]))
            return pt;
    }
    return ellPt(e, k, -Math.PI / 2);
}
function bathDoor() { const m = META.layers.bath; const dx = PARK_CENTER.x - m.wx, dy = PARK_CENTER.y - m.wy, l = Math.hypot(dx, dy); return [m.wx + dx / l * 2.9, m.wy + dy / l * 2.9]; }
function startAct(d, t) {
    const st = DOGS[d.k].style;
    if (g.lv.pool && !d.dirty && st !== 'quiet' && rnd() < .16) {
        d.act = 'swim';
        d.ph = 0;
        goTo(d, ...edgeNear(POOL, d.x, d.y));
        return true;
    }
    if (g.lv.mud && !d.dirty && rnd() < .14) {
        d.act = 'mud';
        d.ph = 0;
        goTo(d, ...edgeNear(MUD, d.x, d.y));
        return true;
    }
    return false;
}
function endAct(d) {
    if (d === myDog) {
        d.act = undefined;
        d.pass = undefined;
        d.ph = 0;
        d.mode = 'walk';
        d.pose = 'stand';
        d.wait = 1.2;
        d.hidden = false;
        d.cz = 0;
        return;
    }
    d.act = undefined;
    d.pass = undefined;
    d.ph = 0;
    d.mode = 'rest';
    d.pose = 'stand';
    d.wait = .4;
    planDog(d);
}
// returns true while the activity drives the dog this frame
function actDog(d, t, dt) {
    const walkPose = () => Math.floor(d.phase) % 2 ? 'walkB' : 'walkA';
    if (d.act === 'snow') {
        if (d.ph === 0) {
            if (step(d, 1.5, dt)) {
                d.ph = 1;
                d.actUntil = t + 4500 + rnd() * 3000;
                d.flip = d.x > SNOWMAN[0];
            }
            else
                d.pose = walkPose();
            return;
        }
        d.pose = 'stand';
        if (t > (d.actUntil ?? 0))
            endAct(d);
        return;
    }
    if (d.act === 'course') {
        if (d.ph === 0) {
            if (step(d, 1.6, dt)) {
                d.ph = 1;
                d.seg = 0;
                d.segT = 0;
                d.pass = 'course';
                d.wait = .6;
                d.cs = t + 600;
                d.ct = undefined;
            }
            else
                d.pose = walkPose();
            return;
        }
        if (d.ph === 1) {
            if (d.wait > 0) {
                d.wait -= dt;
                d.pose = 'stand';
                d.flip = false;
                return;
            }
            const sg = COURSE[d.seg ?? 0];
            const L = Math.hypot(sg.b[0] - sg.a[0], sg.b[1] - sg.a[1]);
            d.segT = Math.min(1, (d.segT ?? 0) + sg.v * (d.spd ?? 1) * dt / Math.max(L, .1));
            const t2 = d.segT;
            const f = segFx(sg, t2);
            const nx = -(sg.b[1] - sg.a[1]) / L, ny = (sg.b[0] - sg.a[0]) / L;
            d.x = sg.a[0] + (sg.b[0] - sg.a[0]) * t2 + nx * f.side;
            d.y = sg.a[1] + (sg.b[1] - sg.a[1]) * t2 + ny * f.side;
            d.tx = d.x;
            d.ty = d.y;
            d.wp = [];
            if (Math.abs(sg.b[0] - sg.a[0]) > .05)
                d.flip = sg.b[0] < sg.a[0];
            d.cz = f.z;
            d.hidden = f.hide;
            d.mode = 'run';
            d.phase += dt * 3;
            d.pose = sg.k === 'jump' || sg.k === 'tire' ? 'run' : (sg.k === 'aframe' || sg.k === 'walk' || sg.k === 'seesaw' || sg.k === 'weave') ? walkPose() : 'run';
            if (t2 >= 1) {
                d.seg = (d.seg ?? 0) + 1;
                d.segT = 0;
                if (d.seg >= COURSE.length) {
                    d.ph = 2;
                    d.cz = 0;
                    d.hidden = false;
                    d.actUntil = t + 2200;
                    d.ct = (t - (d.cs ?? t)) / 1000;
                }
            }
            return;
        }
        if (d.ph === 2) {
            d.pose = Math.floor(t / 300) % 2 ? 'sniff' : 'stand';
            if (t > (d.actUntil ?? 0)) {
                if (courseBy === d.k)
                    courseBy = null;
                d.pass = undefined;
                d.spd = undefined;
                endAct(d);
            }
            return;
        }
    }
    if (d.act === 'boat') {
        if (d.ph === 0) {
            if (step(d, 1.5, dt)) {
                d.ph = 1;
                d.pass = 'sea';
                goTo(d, BOAT.x - .2, BOAT.y);
            }
            else
                d.pose = walkPose();
            return;
        }
        if (d.ph === 1) {
            if (step(d, .7, dt)) {
                d.ph = 3;
                d.x = BOAT.x;
                d.y = BOAT.y;
                d.actUntil = t + 12000 + rnd() * 8000;
            }
            else
                d.pose = walkPose();
            return;
        }
        if (d.ph === 3) {
            d.pose = 'sleep';
            if (t > (d.actUntil ?? 0)) {
                d.ph = 2;
                goTo(d, ...edgeNear(SEA, d.x, d.y, 1.25));
            }
            return;
        }
        if (d.ph === 2) {
            if (step(d, 1.2, dt)) {
                const c = cellOf(d.x, d.y);
                if (c >= 0 && navCell[c] > 0) {
                    goTo(d, ...edgeNear(SEA, d.x, d.y, 1.6));
                    return;
                }
                boatBy = null;
                endAct(d);
            }
            else
                d.pose = walkPose();
            return;
        }
    }
    if (d.act === 'swim' || d.act === 'mud' || d.act === 'sea' || d.act === 'pit') {
        const E = d.act === 'swim' ? POOL : d.act === 'sea' ? SEA : d.act === 'pit' ? PIT : MUD;
        if (d.ph === 1 && !inEll(E, d.x, d.y, 2.6)) {
            d.pass = undefined;
            endAct(d);
            return;
        } // pulled away (an event, a race): give up the swim instead of crossing the map with water rights
        if (d.ph === 0) {
            if (step(d, 1.5, dt)) {
                d.ph = 1;
                d.pass = d.act === 'swim' ? 'pool' : d.act === 'sea' ? 'sea' : d.act === 'pit' ? 'pit' : 'mud';
                goTo(d, ...(E === SEA ? seaPt(.8) : ellPt(E, .55)));
                d.actUntil = t + (d.act === 'mud' ? 6000 + rnd() * 4000 : 9000 + rnd() * 6000);
            }
            else
                d.pose = walkPose();
            return;
        }
        if (d.ph === 1) { // inside: paddle around, or roll in the mud
            if (t > (d.actUntil ?? 0)) {
                d.ph = 2;
                goTo(d, ...edgeNear(E, d.x, d.y));
                if (d.act === 'mud')
                    d.dirty = true;
                return;
            }
            if (d.act === 'pit') {
                if (step(d, .5, dt)) {
                    d.wait = 0;
                    goTo(d, ...ellPt(PIT, .6));
                }
                d.pose = Math.floor(t / 520) % 2 ? 'sniff' : 'walkA';
                if (rnd() < dt * .5)
                    d.flip = !d.flip;
            }
            else if (d.act !== 'mud') {
                if (step(d, .7, dt))
                    goTo(d, ...(E === SEA ? seaPt(.8) : ellPt(E, .6)));
                d.pose = walkPose();
            }
            else {
                d.pose = Math.floor(t / 650) % 3 === 2 ? 'sniff' : 'sleep';
                if (rnd() < dt * .4)
                    d.flip = !d.flip;
            }
            return;
        }
        if (d.ph === 2) {
            if (step(d, 1.5, dt)) {
                const c = cellOf(d.x, d.y);
                if (c >= 0 && navCell[c] > 0) {
                    goTo(d, ...edgeNear(E, d.x, d.y, 1.8));
                    return;
                }
                d.pass = undefined;
                if (d.dirty && g.lv.bath) {
                    d.act = 'bath';
                    d.ph = 0;
                    goTo(d, ...bathDoor());
                }
                else
                    endAct(d);
            }
            else
                d.pose = walkPose();
            return;
        }
    }
    if (d.act === 'bath') {
        if (d.ph === 0) {
            if (step(d, 1.4, dt)) {
                d.ph = 1;
                d.hidden = true;
                d.actUntil = t + 6000;
            }
            else
                d.pose = walkPose();
            return;
        }
        if (d.ph === 1) {
            if (t > (d.actUntil ?? 0)) {
                d.hidden = false;
                d.dirty = false;
                d.shine = t + 4500;
                d.act = undefined;
                d.mode = 'run';
                const [x, y] = randomFree(0, .56, 9);
                goTo(d, x, y);
            }
            return;
        }
    }
}
function moveAll(dt, t) {
    if (boatBy && dogs.get(boatBy)?.act !== 'boat')
        boatBy = null; // the napper left or was called away
    for (const d of dogs.values())
        if (d.act === 'course' && (d.mode === 'leave' || d.ev || d.race)) {
            d.act = undefined;
            d.hidden = false;
            d.cz = 0;
            d.pass = undefined;
        } // called home mid-run
    if (courseBy && courseBy !== 'me' && dogs.get(courseBy)?.act !== 'course') {
        const c = dogs.get(courseBy);
        if (c) {
            c.hidden = false;
            c.cz = 0;
        }
        courseBy = null;
    }
    if (pitOpen())
        ballStep(dt);
    for (const d of dogs.values()) {
        d.phase += dt * (d.mode === 'run' ? 9 : 6);
        if (d.ev) {
            evDog(d, t, dt);
            continue;
        }
        if (d.race) {
            raceDog(d, t, dt);
            continue;
        }
        if (d.act !== 'course' && unlockNudge(d, dt))
            continue; // the course run sets its own path, a little past the walkable edge at the start and finish
        if (d.mode === 'leave' && !d.wp?.length && Math.hypot(d.tx - GATE[0], d.ty - GATE[1] + 1) > .6) {
            goTo(d, GATE[0], GATE[1] - 1);
            if (Math.hypot(d.tx - d.x, d.ty - d.y) < .05)
                straightTo(d, GATE[0], GATE[1] - 1, 2.2, dt);
        }
        if (stuckCheck(d, t)) {
            if (d.mode === 'leave')
                goTo(d, GATE[0], GATE[1] - 1);
            else if (d.act) {
                const fx = d.act;
                d.act = undefined;
                d.pass = undefined;
                d.ph = 0;
                if (fx === 'bath')
                    d.hidden = false;
                planDog(d);
            }
            else
                planDog(d);
        }
        if (d.act && d.mode !== 'leave') {
            actDog(d, t, dt);
            continue;
        }
        if (d.wait > 0) {
            d.wait -= dt;
            continue;
        }
        const arrived = step(d, d.mode === 'run' ? 3.6 : d.mode === 'leave' ? 2.2 : 1.4, dt);
        if (!arrived) {
            d.pose = d.mode === 'run' ? 'run' : (Math.floor(d.phase) % 2 ? 'walkB' : 'walkA');
            continue;
        }
        if (d.mode === 'leave') {
            dogs.delete(d.k);
            continue;
        }
        if (d.around && d.loops > 0) {
            d.loops--;
            if (DOGS[d.k].likeItem === 'toys' || DOGS[d.k].style === 'ball') {
                d.pose = 'sniff';
                d.toy = true;
                d.wait = 1.6 + rnd();
            }
            const [cx, cy] = d.around;
            const a = rnd() * 6.283;
            const x = cx + Math.cos(a) * 1.6, y = cy + Math.sin(a) * 1.2;
            if (free(x, y))
                goTo(d, x, y);
            continue;
        }
        d.around = undefined;
        d.toy = false;
        const st = DOGS[d.k].style, r = rnd();
        if (st === 'quiet' && r < .6) {
            d.pose = 'sleep';
            d.wait = 7 + rnd() * 7;
        }
        else if (st === 'edge' && r < .7) {
            d.pose = 'sniff';
            d.wait = 2 + rnd() * 2;
        }
        else if (r < .3) {
            d.pose = 'sniff';
            d.wait = 1.5 + rnd() * 2;
        }
        else if (r < .42) {
            d.pose = 'sleep';
            d.wait = 4 + rnd() * 5;
        }
        else {
            d.pose = 'stand';
            d.wait = .6 + rnd() * 1.5;
        }
        d.mode = 'rest';
        if (!startAct(d, t))
            planDog(d);
    }
    for (const o of owners.values()) {
        o.phase += dt * (o.mode === 'run' ? 8 : 5);
        const d = dogs.get(o.k);
        {
            const c = cellOf(o.x, o.y); // standing up from a bench: step off it first
            if (o.mode !== 'sit' && o.act !== 'sit' && c >= 0 && navCell[c] > 0 && navLayers[navCell[c]] !== o.pass) {
                const n = nearestOpen(c);
                if (n >= 0) {
                    const [x, y] = cellXY(n);
                    o.tx = x;
                    o.ty = y;
                    o.wp = [];
                    const esc0 = navCell[c];
                    const nx = o.x + Math.sign(x - o.x) * Math.min(Math.abs(x - o.x), 1.3 * dt), ny = o.y + Math.sign(y - o.y) * Math.min(Math.abs(y - o.y), 1.3 * dt);
                    const nc = cellOf(nx, ny);
                    if (nc >= 0 && navCell[nc] !== -1) {
                        o.x = nx;
                        o.y = ny;
                        void esc0; /* escaping may cross a neighbouring object (bench + side seat) */
                    }
                    o.mode = 'walk';
                    continue;
                }
            }
        }
        if (o.ev) {
            o.mode = 'stand';
            o.tx = o.x;
            o.ty = o.y;
            o.wp = [];
            const d2 = dogs.get(o.k);
            if (d2)
                o.flip = d2.x < o.x;
            continue;
        }
        if (o.race) {
            const done = step(o, 2.6, dt);
            o.mode = done ? 'stand' : 'run';
            o.act = 'cheer';
            if (done)
                o.flip = RC.x < o.x;
            continue;
        }
        if (o.act === 'leave') {
            o.mode = 'walk';
            if (stuckCheck(o, t) || (!o.wp?.length && Math.hypot(o.tx - GATE[0] - .5, o.ty - GATE[1] + 1) > .6)) {
                goTo(o, GATE[0] + .5, GATE[1] - 1);
                if (Math.hypot(o.tx - o.x, o.ty - o.y) < .05)
                    straightTo(o, GATE[0] + .5, GATE[1] - 1, 1.6, dt);
            }
            const atGate = Math.hypot(o.x - GATE[0] - .5, o.y - GATE[1] + 1) < 1;
            if (atGate && d) {
                o.tx = o.x;
                o.ty = o.y;
                o.wp = [];
                o.mode = 'stand';
                continue;
            } // wait at the gate for the dog
            if ((step(o, 1.6, dt) || atGate) && !d)
                owners.delete(o.k);
            continue;
        } // the last step onto the gate path can be refused; close enough counts
        if (unlockNudge(o, dt))
            continue;
        if (stuckCheck(o, t) && o.act !== 'sit') {
            {
                o.act = 'follow';
                o.pass = undefined;
                o.until = t + 4000;
                if (d)
                    goTo(o, d.x, d.y);
            }
        }
        const dAct = d?.act === 'swim' && d.ph === 1 ? 'swim' : d?.act === 'mud' && d.ph === 1 ? 'mud' : (d?.act === 'sea' || d?.act === 'boat') && (d.ph === 1 || d.ph === 3) ? 'sea' : d?.act === 'pit' && d.ph === 1 ? 'pit' : d?.act === 'course' && (d.ph ?? 0) >= 1 ? 'course' : null;
        if (dAct && (o.act === 'follow' || o.act === 'play')) {
            if (dAct === 'swim') {
                if (rnd() < .5) {
                    o.act = 'wade';
                    o.pass = 'pool';
                    goTo(o, ...edgeNear(POOL, o.x, o.y, 1.1));
                }
                else {
                    o.act = 'watch';
                    goTo(o, ...edgeNear(POOL, o.x, o.y, 1.7));
                }
            }
            else if (dAct === 'course') {
                o.act = 'watch';
                goTo(o, -38.6 + (rnd() - .5) * 1.6, 17.9 + rnd() * .5);
            }
            else if (dAct === 'pit') {
                o.act = 'watch';
                goTo(o, ...edgeNear(PIT, d.x, d.y + 1, 1.55 + rnd() * .3));
            }
            else if (dAct === 'sea') {
                o.act = 'watch';
                goTo(o, ...edgeNear(SEA, d.x + (rnd() - .5) * 6, d.y + 1, 1.3 + rnd() * .25));
            } // spread out along the shore near their dog
            else {
                o.act = 'cheer';
                goTo(o, ...edgeNear(MUD, o.x, o.y, 1.7));
            }
            o.until = t + 60000;
        }
        if ((o.act === 'wade' || o.act === 'watch' || o.act === 'cheer') && !dAct) {
            o.act = 'follow';
            o.until = t + 8000;
            if (o.pass === 'pool' && inEll(POOL, o.x, o.y, 1.05)) {
                goTo(o, ...edgeNear(POOL, o.x, o.y, 1.6));
                o.wp = o.wp ?? [];
            }
        }
        if (o.act === 'wade' || o.act === 'watch' || o.act === 'cheer') {
            if (o.act === 'wade' && d && Math.hypot(o.tx - o.x, o.ty - o.y) < .05 && Math.hypot(d.x - o.x, d.y - o.y) > 1.4) {
                const a = Math.atan2(o.y - d.y, o.x - d.x);
                const x = d.x + Math.cos(a) * .9, y = d.y + Math.sin(a) * .7;
                if (inEll(POOL, x, y, .8))
                    goTo(o, x, y);
            }
            const done = step(o, 1.2, dt);
            o.mode = done ? 'stand' : 'walk';
            if (done)
                o.flip = (o.act === 'cheer' ? MUD.x : d ? d.x : o.x) < o.x;
            continue;
        }
        if (o.pass === 'pool' && !inEll(POOL, o.x, o.y, 1.05))
            o.pass = undefined;
        if (t > o.until)
            planOwner(o, t);
        if (o.act === 'follow' || o.act === 'play') {
            if (d) {
                const far = Math.hypot(d.x - o.x, d.y - o.y);
                if (far > (o.act === 'play' ? 1 : 2.4)) {
                    let fx = d.x + (o.x < d.x ? -.8 : .8), fy = d.y + .3;
                    if (!walkable(fx, fy)) {
                        fx = d.x;
                        fy = d.y;
                    }
                    if (Math.abs(fx - o.tx) + Math.abs(fy - o.ty) > .4 || !o.wp)
                        goTo(o, fx, fy);
                }
                else {
                    o.tx = o.x;
                    o.ty = o.y;
                    o.wp = [];
                }
            }
            const run = o.act === 'play' && d?.mode === 'run';
            const done = step(o, run ? 3.2 : 1.3, dt);
            o.mode = done ? 'stand' : run ? 'run' : 'walk';
            if (done && d)
                o.flip = d.x < o.x;
            continue;
        }
        const done = step(o, 1.3, dt);
        if (!done) {
            o.mode = 'walk';
            continue;
        }
        if (o.act === 'sit' && o.seat) {
            o.x = o.seat.x;
            o.y = o.seat.y;
            o.mode = 'sit';
            o.flip = o.seat.flip;
        }
        else {
            o.mode = 'stand';
            if (o.act === 'cafe') {
                o.sipAt = o.sipAt ?? t;
                const m = META.layers[S.zoneLevel(g, 'cafe') >= 3 ? 'cafe' : 'cart'];
                o.flip = m.wx < o.x;
            }
            else if (d)
                o.flip = d.x < o.x;
        }
        if (o.act !== 'cafe')
            o.sipAt = undefined;
    }
}
// ---------- draw
let lastT = performance.now(), lastAccrue = 0;
let hits = [];
// ---------- races on the race track: up to 4 dogs line up, 3-2-1, one lap; the winner earns a bonus and a trophy
const RC = { x: 38, y: -8.6, lh: 6.2, rin: 2.16, lw: .72 }; // measured in Blender (pp_race)
const laneR = (l) => RC.rin + (l + .5) * RC.lw;
const lapLen = (r) => 4 * RC.lh + 2 * Math.PI * r;
function lanePos(r, s) {
    const L = RC.lh, P = Math.PI * r, T = lapLen(r);
    s = ((s % T) + T) % T;
    if (s < L)
        return [RC.x + s, RC.y - r];
    s -= L;
    if (s < P) {
        const a = -Math.PI / 2 + s / r;
        return [RC.x + L + Math.cos(a) * r, RC.y + Math.sin(a) * r];
    }
    s -= P;
    if (s < 2 * L)
        return [RC.x + L - s, RC.y + r];
    s -= 2 * L;
    if (s < P) {
        const a = Math.PI / 2 + s / r;
        return [RC.x - L + Math.cos(a) * r, RC.y + Math.sin(a) * r];
    }
    s -= P;
    return [RC.x - L + s, RC.y - r];
}
const BACK = .9; // dogs wait this far behind the line
let race = null;
let nextRace = performance.now() + 30000;
const raceOpen = () => g.park >= AREAS.find(a => a.key === 'race').lv && !!AART.race && own('race', 'arch'); // races start once the finish arch is built
const onScreen = (x, y) => { const [X, Y] = W2S(x, y); return X > -80 && X < VW + 80 && Y > -80 && Y < VH + 80; };
const getD = (k) => k === 'me' ? myDog ?? undefined : dogs.get(k);
function raceRelease(k) {
    if (k === 'me') {
        if (myDog) {
            myDog.race = false;
            myDog.mode = 'walk';
            myDog.wp = [];
            myDog.wait = 1.5;
        }
        return;
    }
    const d = dogs.get(k), o = owners.get(k);
    if (d) {
        d.race = false;
        d.mode = 'walk';
        d.wp = [];
        planDog(d);
    }
    if (o) {
        o.race = false;
        o.act = 'follow';
        o.until = performance.now() + 6000;
    }
}
function raceTick(t) {
    if (!race) {
        if (!raceOpen() || t < nextRace || trial)
            return;
        const pool = [...dogs.values()].filter(d => d.mode !== 'leave' && !d.act && !d.hidden && !d.ev && !d.vip && !d.tr && owners.has(d.k));
        if (pool.length < 3) {
            nextRace = t + 15000;
            return;
        }
        pool.sort((p, q) => Math.hypot(p.x - RC.x, p.y - RC.y) - Math.hypot(q.x - RC.x, q.y - RC.y) + (rnd() - .5) * 8); // mostly the dogs nearest the track
        const picks = pool.slice(0, 4);
        race = { ph: 'line', t0: t, dogs: picks.map(d => d.k), lane: {}, q: {}, v: {}, done: [] };
        picks.forEach((d, i) => { race.lane[d.k] = i; d.race = true; d.rb = 0; d.wait = 0; d.pass = undefined; d.around = undefined; d.mode = 'walk'; goTo(d, RC.x - BACK, RC.y - laneR(i)); });
        picks.forEach((d, i) => { const o = owners.get(d.k); if (!o)
            return; if (o.seat) {
            o.seat.taken = null;
            o.seat = null;
        } o.race = true; o.act = 'cheer'; o.mode = 'walk'; o.pass = undefined; goTo(o, RC.x - 3.6 + i * 2.4, RC.y - RC.rin - 4 * RC.lw - 1.2); });
        if (onScreen(RC.x, RC.y))
            toast('🏁 การแข่งวิ่งกำลังจะเริ่ม!');
        return;
    }
    const R = race;
    const ds = R.dogs.map(getD).filter(Boolean);
    if (R.ph === 'line') {
        const at = (d) => Math.hypot(d.x - (RC.x - BACK), d.y - (RC.y - laneR(R.lane[d.k]))) < .4;
        if (ds.every(at) || t - R.t0 > 35000) {
            for (const d of ds)
                if (!at(d)) {
                    R.dogs = R.dogs.filter(k => k !== d.k);
                    raceRelease(d.k);
                }
            if (R.dogs.length < 2 || (R.mine && !R.dogs.includes('me'))) {
                if (R.mine)
                    myRaceRefund(R);
                R.dogs.forEach(raceRelease);
                race = null;
                nextRace = t + 30000;
                return;
            }
            R.ph = 'count';
            R.t0 = t;
        }
    }
    else if (R.ph === 'count') {
        if (t - R.t0 > 3000) {
            R.ph = 'go';
            R.t0 = t;
            for (const k of R.dogs) {
                R.q[k] = 0;
                R.v[k] = k === 'me' ? mySpeed() : 3.2 + rnd() * .9 + (DOGS[k].style === 'ball' ? .4 : 0) + (R.mine === 'league' ? .45 : 0);
            }
        }
    }
    else if (R.ph === 'go') {
        if (R.done.length >= R.dogs.length || t - R.t0 > 40000) {
            R.ph = 'done';
            R.t0 = t;
            const win = R.done[0];
            if (R.mine)
                myRaceDone('run', R.mine, [...R.done, ...R.dogs.filter(k => !R.done.includes(k))], R.dogs.length);
            else if (win) {
                const bonus = Math.max(200, Math.round(S.totalRate(g) * 3 / 10) * 10);
                g.money += bonus;
                g.wins = g.wins ?? {};
                g.wins[win] = (g.wins[win] ?? 0) + 1;
                const d = dogs.get(win);
                if (d)
                    d.shine = t + 2600;
                sfxCoin();
                save();
                toast(`🏆 ${DOGS[win].name} ชนะการแข่ง! +${fmt(bonus)}`);
            }
        }
    }
    else if (t - R.t0 > 2600) {
        R.dogs.forEach(raceRelease);
        race = null;
        nextRace = t + 60000 + rnd() * 60000;
    }
}
function raceDog(d, t, dt) {
    const R = race;
    if (!R || !R.dogs.includes(d.k)) {
        d.race = false;
        return;
    }
    const r = laneR(R.lane[d.k]);
    if (R.ph === 'line') {
        d.phase += dt * 6;
        const sx = RC.x - BACK, sy = RC.y - r;
        let arrived = step(d, R.mine ? 4.6 : 3.0, dt); // the player's race: everyone hurries to the line
        if (arrived && Math.hypot(d.x - sx, d.y - sy) > .4) {
            d.rb = (d.rb ?? 0) + 1;
            if (d.rb < 20)
                goTo(d, sx, sy);
            if (d.rb >= 20 || Math.hypot(d.tx - d.x, d.ty - d.y) < .05)
                slideTo(d, sx, sy, 3.0, dt);
            arrived = false;
        } // blocked on the way: re-plan, then go straight
        if (arrived) {
            d.pose = 'stand';
            d.flip = false;
        }
        else {
            d.pose = 'run';
            d.mode = 'run';
        }
        return;
    }
    if (R.ph === 'count') {
        [d.x, d.y] = lanePos(r, -BACK);
        d.tx = d.x;
        d.ty = d.y;
        d.pose = 'stand';
        d.flip = false;
        return;
    }
    if (R.done.includes(d.k) || R.ph === 'done') {
        d.pose = 'stand';
        d.mode = 'rest';
        return;
    }
    const T = lapLen(r) + BACK, l = R.lane[d.k];
    R.q[d.k] += R.v[d.k] * (1 + .12 * Math.sin((t - R.t0) / 650 + l * 1.9)) * dt / T;
    const [x, y] = lanePos(r, -BACK + Math.min(1, R.q[d.k]) * T);
    if (Math.abs(x - d.x) > 1e-4)
        d.flip = x < d.x;
    d.x = x;
    d.y = y;
    d.tx = x;
    d.ty = y;
    d.mode = 'run';
    d.phase += dt * 9;
    d.pose = 'run';
    if (R.q[d.k] >= 1)
        R.done.push(d.k);
}
function drawRaceSign(t) {
    const R = race;
    if (!R || (R.ph !== 'count' && !(R.ph === 'go' && t - R.t0 < 800)))
        return;
    const txt = R.ph === 'count' ? String(3 - Math.min(2, Math.floor((t - R.t0) / 1000))) : 'GO!';
    const [X, Y] = W2S(RC.x, RC.y - RC.rin - 2 * RC.lw, 4.2);
    const sz = Math.max(26, 56 * Math.min(1.4, cam.s * 2));
    ctx.save();
    ctx.font = `800 ${sz}px -apple-system,sans-serif`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.lineWidth = sz / 7;
    ctx.strokeStyle = 'rgba(40,40,60,.85)';
    ctx.strokeText(txt, X, Y);
    ctx.fillStyle = txt === 'GO!' ? '#FFD34D' : '#fff';
    ctx.fillText(txt, X, Y);
    ctx.restore();
}
const COMP_CD = 5 * 60000;
const mySpeed = () => 3.25 + .1 * (g.my?.lv ?? 1) + rnd() * .9; // lane speed in the track race (rivals 3.2–4.5)
const myCourseSpd = () => .9 + .03 * (g.my?.lv ?? 1) + rnd() * .2; // course speed factor (rivals .85–1.1)
const compBase = () => Math.max(300, Math.round(S.totalRate(g) * 3 / 10) * 10);
const compFee = (c) => { const f = Math.max(2000, Math.round(S.totalRate(g) * 8 / 100) * 100); return c === 'agil' ? Math.round(f * 1.5 / 100) * 100 : f; };
const PRIZE_FREE = [1, .5, .25, 0], PRIZE_LEAGUE = [4, 1.5, .5, 0], XP_FREE = [5, 3, 2, 1], XP_LEAGUE = [15, 8, 4, 2];
const compPrize = (c, kind, place) => kind === 'free' ? Math.round(compBase() * PRIZE_FREE[Math.min(3, place - 1)] / 10) * 10 : Math.round(compFee(c) * PRIZE_LEAGUE[Math.min(3, place - 1)] / 10) * 10;
const compXp = (kind, place) => (kind === 'free' ? XP_FREE : XP_LEAGUE)[Math.min(3, place - 1)];
const cdLeft = (c) => Math.max(0, (g.my?.cd?.[c] ?? 0) + COMP_CD - now());
const compBusy = () => !!(race?.mine || trial);
function compBlock(c) {
    if (!g.my || !myDog)
        return 'ยังไม่มีหมาของฉัน';
    if (c === 'run' && !raceOpen())
        return g.park < AREAS.find(a => a.key === 'race').lv ? `ลู่วิ่งเปิดเมื่อสนาม Lv.${AREAS.find(a => a.key === 'race').lv}` : 'สร้างซุ้มเส้นชัยที่ลู่วิ่งก่อน';
    if (c === 'agil' && !(g.park >= AREAS.find(a => a.key === 'agility').lv && AART.agility && courseAny()))
        return g.park < AREAS.find(a => a.key === 'agility').lv ? `สนามอจิลิตี้เปิดเมื่อสนาม Lv.${AREAS.find(a => a.key === 'agility').lv}` : 'ซื้อด่านในสนามอจิลิตี้ก่อน';
    return null;
}
let compMeta = null;
function rivalsNear(x, y, n) {
    const pool = [...dogs.values()].filter(d => d.mode !== 'leave' && !d.act && !d.hidden && !d.race && !d.tr && d.ev === undefined && !d.vip && owners.has(d.k));
    pool.sort((p, q) => Math.hypot(p.x - x, p.y - y) - Math.hypot(q.x - x, q.y - y));
    return pool.slice(0, n);
}
function startComp(c, kind) {
    const m = myDog;
    if (!m || !g.my)
        return;
    const bl = compBlock(c);
    if (bl) {
        toast(bl);
        return;
    }
    if (compBusy()) {
        toast('กำลังแข่งอยู่ รอรอบนี้จบก่อน');
        return;
    }
    if (c === 'run' && race) {
        toast('มีการแข่งวิ่งอยู่ รอสักครู่แล้วลองใหม่');
        return;
    }
    if (kind === 'free' && cdLeft(c) > 0) {
        toast(`แข่งฟรีได้อีกใน ${Math.ceil(cdLeft(c) / 60000)} นาที`);
        return;
    }
    const fee = kind === 'league' ? compFee(c) : 0;
    if (fee > g.money) {
        toast(`เงินไม่พอ ขาดอีก ${fmt(fee - g.money)}`);
        return;
    }
    const riv = c === 'run' ? rivalsNear(RC.x, RC.y, 3) : rivalsNear(COURSE0[0].a[0], COURSE0[0].a[1], 2);
    if (!riv.length) {
        toast('ตอนนี้ไม่มีหมาในสวนมาแข่งด้วย รอหมามาเที่ยวก่อนนะ');
        return;
    }
    g.money -= fee;
    if (kind === 'free') {
        g.my.cd = { ...(g.my.cd ?? {}), [c]: now() };
    }
    save();
    compMeta = { c, kind, fee };
    m.task = undefined;
    m.wait = 0;
    m.wp = [];
    if (m.act === 'course')
        endAct(m);
    $('#mydog').classList.remove('on');
    mdTry = null;
    if (c === 'run') {
        const all = [m, ...riv];
        const t = performance.now();
        race = { mine: kind, ph: 'line', t0: t, dogs: all.map(d => d.k), lane: {}, q: {}, v: {}, done: [] };
        all.forEach((d, i) => { race.lane[d.k] = i; d.race = true; d.rb = 0; d.wait = 0; d.pass = undefined; d.around = undefined; d.mode = 'walk'; goTo(d, RC.x - BACK, RC.y - laneR(i)); });
        riv.forEach((d, i) => { const o = owners.get(d.k); if (!o)
            return; if (o.seat) {
            o.seat.taken = null;
            o.seat = null;
        } o.race = true; o.act = 'cheer'; o.mode = 'walk'; o.pass = undefined; goTo(o, RC.x - 3.6 + (i + 1) * 2.4, RC.y - RC.rin - 4 * RC.lw - 1.2); });
        focusWorld(RC.x, RC.y - 1);
        cam.s = Math.max(cam.s, .42);
        clampCam();
    }
    else {
        riv.forEach(d => { d.tr = true; d.around = undefined; planDog(d); });
        trial = { q: [...riv, m], i: 0, times: {}, started: false, st: 0 };
        const [sx, sy] = COURSE0[0].a;
        focusWorld(sx + 6, sy + 3);
        cam.s = Math.max(cam.s, .4);
        clampCam();
    }
    toast(`${c === 'run' ? '🏁' : '🐾'} ${g.my.name} ลงแข่ง${kind === 'league' ? 'ลีกถ้วยทอง' : ''}!`);
}
// a race that never got going (rivals wandered off): give the fee and the free turn back
function myRaceRefund(R) { if (!g.my)
    return; if (R.mine === 'league')
    g.money += compMeta?.fee ?? 0;
else if (g.my.cd)
    g.my.cd.run = 0; compMeta = null; save(); toast('การแข่งยกเลิก คืนสิทธิ์ให้แล้ว'); }
let trial = null;
function trialTick(t) {
    const T = trial;
    if (!T)
        return;
    const d = T.q[T.i];
    const gone = !d || (d !== myDog && !dogs.has(d.k));
    if (!gone && !T.started) {
        if (courseBy && courseBy !== d.k)
            return; // someone is still on the course
        d.tr = true;
        d.race = false;
        d.act = 'course';
        d.ph = 0;
        d.wp = [];
        d.around = undefined;
        d.wait = 0;
        d.spd = d === myDog ? myCourseSpd() : .85 + rnd() * .25 + (compMeta?.kind === 'league' ? .1 : 0);
        if (d !== myDog)
            courseBy = d.k;
        goTo(d, COURSE[0].a[0], COURSE[0].a[1]);
        d.mode = 'walk';
        T.started = true;
        T.st = t;
        return;
    }
    if (!gone && d.act === 'course' && t - T.st < 120000)
        return;
    if (d) {
        T.times[d.k] = d.ct ?? 999;
        d.tr = false;
        if (d.act === 'course') {
            d.hidden = false;
            d.cz = 0;
            endAct(d);
        }
    }
    T.i++;
    T.started = false;
    if (T.i >= T.q.length) {
        const order = T.q.map(q => q.k).sort((a, b) => (T.times[a] ?? 999) - (T.times[b] ?? 999));
        trial = null;
        for (const q of T.q)
            q.tr = false;
        myRaceDone('agil', compMeta?.kind ?? 'free', order, T.q.length, T.times);
    }
}
const dogName = (k) => k === 'me' ? g.my?.name ?? '' : DOGS[k].name;
function myRaceDone(c, kind, order, n, times) {
    if (!g.my)
        return;
    const place = Math.max(1, order.indexOf('me') + 1 || n);
    const money = compPrize(c, kind, place), xp = compXp(kind, place);
    g.money += money;
    addXp(xp);
    if (place <= 3) {
        const cu = g.my.cups ?? [0, 0, 0];
        cu[place - 1]++;
        g.my.cups = cu;
    }
    S.track(g, 'd_play');
    save();
    compMeta = null;
    if (myDog)
        myDog.shine = performance.now() + 2600;
    if (money)
        sfxCoin();
    const medal = ['🥇', '🥈', '🥉'][place - 1] ?? '🐾';
    const myT = times?.['me'];
    const others = order.filter(k => k !== 'me').map(dogName).join(', ');
    const line = c === 'agil' && myT !== undefined ? `เวลา ${myT < 900 ? myT.toFixed(1) + ' วินาที' : 'ไม่จบ'} · ${order.map(k => `${dogName(k)} ${(times?.[k] ?? 999) < 900 ? times[k].toFixed(1) : '–'}`).join(' · ')}` : place === 1 ? `ชนะ ${others}` : `แข่งกับ ${others}`;
    const res = $('#raceres');
    res.innerHTML = `<div class="card"><div class="md">${medal}</div><b>${esc(g.my.name)} ได้ที่ ${place}${place === 1 ? '!' : ''}</b><div class="sub">${c === 'run' ? 'วิ่งแข่งรอบสนาม' : 'อจิลิตี้จับเวลา'}${kind === 'league' ? ' · ลีกถ้วยทอง' : ''}<br>${line}</div>
    <div class="pr">${money ? `<span class="m">+${fmt(money)}</span>` : ''}<span class="x">⭐ +${xp}</span>${place <= 3 ? `<span>🏆 ถ้วย${['ทอง', 'เงิน', 'ทองแดง'][place - 1]}</span>` : ''}</div><button class="btn p wide" data-res="ok">${place <= 2 ? 'เยี่ยม!' : 'ไว้แข่งใหม่'}</button></div>`;
    res.classList.add('on');
}
// the pill under the top card while the player's dog competes
function compBar(t) {
    const el2 = $('#racebar');
    let txt = '';
    if (race?.mine && g.my) {
        const R = race;
        const ln = (R.lane['me'] ?? 0) + 1;
        if (R.ph === 'line')
            txt = `🏁 ${esc(g.my.name)} เดินไปที่ลู่ ${ln}`;
        else if (R.ph === 'count')
            txt = `🏁 ${esc(g.my.name)} พร้อม · ลู่ ${ln}`;
        else {
            const rank = [...R.dogs].sort((a, b) => (R.done.includes(b) ? 1e3 - R.done.indexOf(b) : R.q[b] ?? 0) - (R.done.includes(a) ? 1e3 - R.done.indexOf(a) : R.q[a] ?? 0)).indexOf('me') + 1;
            txt = `🏁 ${esc(g.my.name)} ลู่ ${ln} · อันดับตอนนี้ ${rank}/${R.dogs.length}`;
        }
    }
    else if (trial && g.my) {
        const T = trial;
        const d = T.q[T.i];
        if (d) {
            const run = d.act === 'course' && d.ph === 1 && d.cs !== undefined ? Math.max(0, (t - d.cs) / 1000) : null;
            txt = `🐾 ${T.i + 1}/${T.q.length} · ${esc(dogName(d.k))} ${run !== null ? `⏱ ${run.toFixed(1)} วิ` : d.act === 'course' && d.ph === 2 ? `⏱ ${(d.ct ?? 0).toFixed(1)} วิ` : 'กำลังไปจุดเริ่ม'}`;
        }
    }
    if (txt) {
        const cb = document.querySelector('#hud .cap')?.getBoundingClientRect(), st = $('#stage').getBoundingClientRect();
        if (cb)
            el2.style.top = (cb.bottom - st.top + 8) + 'px';
        if (el2.innerHTML !== txt)
            el2.innerHTML = txt;
        el2.classList.add('on');
    }
    else
        el2.classList.remove('on');
}
function raceTabHtml() {
    if (!g.my)
        return '';
    const cu = g.my.cups ?? [0, 0, 0];
    const lv = g.my.lv, lo = HELPER_XP[lv - 1] ?? 0, hi = HELPER_XP[lv] ?? lo + 100;
    const pct = Math.min(100, (g.my.xp - lo) / (hi - lo) * 100);
    const card = (c, title, desc) => {
        const bl = compBlock(c);
        const cd = cdLeft(c);
        const fee = compFee(c);
        const busy = compBusy();
        const free = bl ? `<button class="f" disabled>🔒<small>${bl}</small></button>` : cd > 0 ? `<button class="f" disabled>พักอีก ${Math.floor(cd / 60000)}:${String(Math.floor(cd / 1000) % 60).padStart(2, '0')}<small>แข่งฟรีได้ทุก 5 นาที</small></button>` : `<button class="f" data-comp="${c}:free" ${busy ? 'disabled' : ''}>แข่งเลย ฟรี<small>ชนะได้ ${fmt(compPrize(c, 'free', 1))} · ⭐+${XP_FREE[0]}</small></button>`;
        const lg = bl ? '' : `<button class="l" data-comp="${c}:league" ${busy ? 'disabled' : ''} ${fee > g.money ? 'data-dim="1"' : ''}>ลีกถ้วยทอง ${fmt(fee)}<small>คู่แข่งเก่ง · ชนะได้ ${fmt(compPrize(c, 'league', 1))} · ⭐+${XP_LEAGUE[0]}</small></button>`;
        return `<div class="rc"><h4>${title}</h4><div class="s">${desc}</div><div class="row">${free}${lg}</div></div>`;
    };
    const nOwn = Object.values(SEG_PIECE).filter(p => own('agility', p)).length;
    return `<div class="tro"><span>🏆 ถ้วยของ ${esc(g.my.name)}</span><span>🥇 ${cu[0]} · 🥈 ${cu[1]} · 🥉 ${cu[2]}</span></div>
    <div class="spd">⚡ ความเร็ว Lv.${lv}<div class="bar2"><i style="width:${pct}%"></i></div><div class="s">ช่วยงานด่วนและลงแข่งได้ ⭐ เลเวลขึ้น วิ่งเร็วขึ้น</div></div>
    ${card('run', '🏁 วิ่งแข่งรอบสนาม', 'แข่งกับหมาในสวน 3 ตัว · 1 รอบลู่')}
    ${card('agil', '🐾 อจิลิตี้จับเวลา', `ผลัดกันวิ่งทีละตัว ผ่านด่านที่ซื้อแล้ว ${nOwn}/7 · เวลาดีที่สุดชนะ`)}
    <div class="note">เวลาแข่งกล้องจะพาไปดูที่สนาม · ได้ที่ 1–3 รับถ้วย</div>`;
}
// ---------- my dog: adopted once (random breed + colour, named by the player); it helps with events the player taps
const TINTS = [{ n: 'สีดั้งเดิม', c: null }, { n: 'สีช็อกโกแลต', c: [118, 70, 40] }, { n: 'สีครีม', c: [232, 208, 160] }, { n: 'สีเทาเงิน', c: [150, 152, 162] }, { n: 'สีดำ', c: [62, 56, 56] }, { n: 'สีส้มแดง', c: [206, 112, 52] }];
const HELPER_XP = [0, 10, 25, 45, 70, 100, 140, 190, 250, 320]; // xp needed for Lv.1, 2, 3 ...
const helperLv = (xp) => HELPER_XP.filter(v => xp >= v).length;
let myDog = null; // rebuilt when breed or colour changes
function tintSheet(src, c) {
    const cv2 = document.createElement('canvas');
    cv2.width = src.width;
    cv2.height = src.height;
    const x = cv2.getContext('2d');
    x.drawImage(src, 0, 0);
    if (!c)
        return cv2;
    const d = x.getImageData(0, 0, cv2.width, cv2.height), p = d.data, lc = (c[0] + c[1] + c[2]) / 765;
    for (let i = 0; i < p.length; i += 4) {
        if (p[i + 3] < 8)
            continue;
        const r = p[i], gg = p[i + 1], b = p[i + 2], mx = Math.max(r, gg, b), mn = Math.min(r, gg, b);
        const l = (mx + mn) / 510, sat = mx ? (mx - mn) / mx : 0;
        if (l < .14)
            continue; // eyes and nose stay
        const warm = r >= b;
        if (!warm && sat > .42)
            continue; // collars, tongues in cool colours stay
        const w = !warm ? .85 : sat > .12 ? Math.min(1, sat * 2.4) : (l > .93 ? .55 : .85);
        if (w <= .02)
            continue; // coloured fur fully, grey/white fur too (lighter)
        const k = Math.min(1.6, l / lc);
        for (let j = 0; j < 3; j++)
            p[i + j] = p[i + j] + (Math.min(255, c[j] * k) - p[i + j]) * w;
    }
    x.putImageData(d, 0, 0);
    return cv2;
}
const myDogNow = () => myDog;
function setupMyDog() {
    if (!g.my || myDog)
        return;
    const base = g.my.k;
    const im = IMG['S_' + base];
    if (!im?.width || !META.chars[base])
        return;
    META.chars.me = META.chars[base];
    IMG.S_me = mySheet(base, g.my.tint, myCollar());
    const [x, y] = randomFree();
    myDog = { k: 'me', x, y, tx: x, ty: y, mode: 'walk', pose: 'stand', wait: 1, flip: false, phase: 0, since: 0, loops: 0 };
}
function myStep(t, dt) {
    setupMyDog();
    const m = myDog;
    if (!m || !g.my)
        return;
    m.phase += dt * (m.mode === 'run' ? 9 : 6);
    if (m.race) {
        raceDog(m, t, dt);
        return;
    }
    if (m.act === 'course') {
        m.task = undefined;
        actDog(m, t, dt);
        return;
    }
    const ev = evs.find(e => e.id === m.task);
    if (m.task !== undefined && !ev)
        m.task = undefined;
    if (ev) { // on a job: run to the dog that needs help
        const tg = evTarget(ev);
        if (!tg) {
            m.task = undefined;
            return;
        }
        if (!m.at || t - m.at > 500) {
            goTo(m, tg[0], tg[1]);
            m.at = t;
        }
        const sp = 2.6 + .35 * g.my.lv;
        const done = step(m, sp, dt);
        if (Math.hypot(m.x - tg[0], m.y - tg[1]) < 1.1 || (done && Math.hypot(m.tx - tg[0], m.ty - tg[1]) < 1.2)) {
            m.task = undefined;
            evHelped(ev, t);
            m.mode = 'walk';
            m.pose = 'stand';
            m.wait = 1.5;
            return;
        }
        if (done && Math.hypot(m.x - tg[0], m.y - tg[1]) > 1.2) {
            slideTo(m, tg[0], tg[1], sp, dt);
        }
        m.mode = 'run';
        m.pose = 'run';
        return;
    }
    if (m.wait > 0) {
        m.wait -= dt;
        m.pose = m.wait > .8 && m.loops % 2 ? 'sniff' : 'stand';
        return;
    }
    if (step(m, 1.5, dt)) {
        m.loops++;
        m.wait = 1.5 + rnd() * 3;
        const [x, y] = randomFree();
        goTo(m, x, y);
        m.mode = 'walk';
        return;
    }
    m.mode = 'walk';
    m.pose = Math.floor(m.phase) % 2 ? 'walkB' : 'walkA';
}
function drawMyDog(t) {
    const m = myDog;
    if (!m || !g.my)
        return;
    const lift = m.pose === 'run' ? Math.abs(Math.sin(m.phase)) * 6 * cam.s : 0;
    if (m.hidden)
        return;
    const sg = COURSE[m.seg ?? 0];
    const fx = m.act === 'course' && m.ph === 1 && m.cz ? { z: GROUND + m.cz, shadowZ: (sg?.k === 'aframe' || sg?.k === 'walk' || sg?.k === 'seesaw') ? GROUND + m.cz : GROUND } : {};
    const r = drawChar('me', m.pose, m.x, m.y, m.flip, lift, fx);
    if (!r)
        return;
    hits.push({ kind: 'me', id: 'me', ...r });
    charRects.push({ ...r, wy: m.y });
    if (m.shine && t < m.shine)
        sparkle(r, t);
    const ev = evs.find(e => e.id === m.task);
    const label = `${g.my.name}${ev ? (ev.type === 'sick' ? ' 🩹' : ' 💨') : ''}`;
    LATE.push(() => {
        ctx.save();
        ctx.font = `700 ${Math.round(Math.max(11, Math.min(15, 26 * cam.s)))}px -apple-system,sans-serif`;
        const tw = ctx.measureText(label).width + 14, th = Math.max(17, Math.min(22, 36 * cam.s));
        const X = r.x + r.w / 2;
        let Y = r.y + r.h * .12 - th - 2;
        const tb = () => ({ x: X - tw / 2, y: Y, w: tw, h: th });
        const coins = ['#coin-park', '#coin-cafe'].map(q => $(q)).filter(e => e.style.display !== 'none').map(e => { const q = e.getBoundingClientRect(); return { x: q.left, y: q.top, w: q.width, h: q.height }; });
        const ui = ['#hud .cap', '.side', '#b-sound', '#b-home', '#bar', '#zbar'].map(q => document.querySelector(q)).filter(e => e && getComputedStyle(e).display !== 'none').map(e => { const q = e.getBoundingClientRect(); return { x: q.left, y: q.top, w: q.width, h: q.height }; });
        const blocked = () => coins.some(c => hitBox(c, tb(), 2)) || ui.some(c => hitBox(c, tb(), 2)) || X - tw / 2 < 2 || X + tw / 2 > VW - 2;
        if (blocked()) {
            Y = r.y + r.h + 2;
            if (blocked())
                return;
        } // a bubble or a button sits over the tag: try under the paws, else skip it this frame
        ctx.fillStyle = '#7B6CF6';
        ctx.beginPath();
        ctx.roundRect(X - tw / 2, Y, tw, th, th / 2);
        ctx.fill();
        ctx.fillStyle = '#fff';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(label, X, Y + th / 2 + 1);
        ctx.restore();
    });
}
const EV_LV = { fight: 1, sick: 1, lost: 2, vip: 3 };
const EV_XP = { fight: 2, sick: 3, lost: 3, vip: 6 };
const EV_MIN = { fight: 1.5, sick: 2, lost: 2, vip: 8 }; // reward in minutes of income
const VIP_NEEDS = ['💧', '🎾', '🦴'];
const evs = [];
let evSeq = 1;
let nextEv = performance.now() + 40000;
const evRects = new Map();
const freeDog = (d) => d.mode !== 'leave' && !d.act && !d.hidden && !d.race && !d.tr && d.ev === undefined && !d.vip && owners.has(d.k) && inPark(d.x, d.y);
const inPark = (x, y) => Math.hypot(x, y - .56) < OUTER_R + .5;
const evReward = (ty, f = 1) => Math.max(50, Math.round(S.totalRate(g) * EV_MIN[ty] * f / 10) * 10);
function evTarget(ev) {
    const a = dogs.get(ev.a);
    if (!a)
        return null;
    if (ev.type === 'fight') {
        const b = dogs.get(ev.b);
        return b ? [(a.x + b.x) / 2, (a.y + b.y) / 2 - .4] : [a.x, a.y - .4];
    }
    return [a.x + (a.x > 0 ? -.7 : .7), a.y - .3];
}
function evTick(t) {
    if (!g.my)
        return;
    for (const ev of [...evs]) {
        if (!dogs.has(ev.a) && ev.type !== 'vip') {
            evEnd(ev, t, false, true);
            continue;
        }
        if (t > ev.until) {
            evEnd(ev, t, false);
            continue;
        }
        if (ev.type === 'fight' && ev.ph === 0) {
            const a = dogs.get(ev.a), b = dogs.get(ev.b);
            if (!a || !b) {
                evEnd(ev, t, false, true);
                continue;
            }
            if (Math.hypot(a.x - b.x, a.y - b.y) < 1.1) {
                ev.ph = 1;
                ev.t0 = t;
                ev.until = t + 25000;
            }
            else if (t - ev.t0 > 15000) {
                evEnd(ev, t, false, true);
                continue;
            }
        }
        if (ev.type === 'lost' && ev.ph === 0) {
            const a = dogs.get(ev.a);
            if (Math.hypot(a.tx - a.x, a.ty - a.y) < .1 || t - ev.t0 > 12000) {
                ev.ph = 1;
                ev.t0 = t;
                ev.until = t + 50000;
                const o = owners.get(ev.a);
                if (o) {
                    o.ev = ev.id;
                    if (o.seat) {
                        o.seat.taken = null;
                        o.seat = null;
                    }
                    o.act = 'follow';
                }
            }
        }
        if (ev.type === 'vip') {
            const a = dogs.get(ev.a);
            if (!a) {
                evEnd(ev, t, false, true);
                continue;
            }
            if (ev.need === undefined && (ev.done ?? 0) < VIP_NEEDS.length && t > (ev.needAt ?? 0) && inPark(a.x, a.y)) {
                ev.need = ev.done ?? 0;
            }
        }
    }
    if (t < nextEv || evs.length >= 2)
        return;
    const learning = S.nbActive(g);
    nextEv = t + (learning ? 25000 + rnd() * 20000 : 50000 + rnd() * 70000);
    const lv = g.my.lv;
    let kinds = Object.keys(EV_LV).filter(k => lv >= EV_LV[k] && !evs.some(e => e.type === k));
    if (learning && g.nb.lost === 0 && g.nb.helps >= 1 && g.park >= 2 && !evs.some(e => e.type === 'lost'))
        kinds = ['lost'];
    else if (learning && g.nb.helps === 0)
        kinds = kinds.filter(k => k === 'fight' || k === 'sick');
    if (!kinds.length)
        return;
    const ty = kinds[Math.floor(rnd() * kinds.length)];
    const pool = [...dogs.values()].filter(freeDog);
    const pick = () => pool.splice(Math.floor(rnd() * pool.length), 1)[0];
    const ev = { id: evSeq++, type: ty, t0: t, until: t + 60000, a: '', ph: 0 };
    if (ty === 'fight') {
        if (pool.length < 2)
            return;
        const a = pick();
        pool.sort((p, q) => Math.hypot(p.x - a.x, p.y - a.y) - Math.hypot(q.x - a.x, q.y - a.y));
        const b = pool[0];
        ev.a = a.k;
        ev.b = b.k;
        a.ev = b.ev = ev.id;
        a.wp = [];
        a.tx = a.x;
        a.ty = a.y;
        a.mode = 'rest';
        a.pose = 'stand';
        b.mode = 'run';
        goTo(b, a.x + (b.x < a.x ? -.8 : .8), a.y);
    }
    else if (ty === 'sick') {
        if (!pool.length)
            return;
        const a = pick();
        ev.a = a.k;
        a.ev = ev.id;
        a.wp = [];
        a.tx = a.x;
        a.ty = a.y;
        a.mode = 'rest';
        a.pose = 'sleep';
        ev.ph = 1;
        ev.until = t + 40000;
    }
    else if (ty === 'lost') {
        if (!pool.length)
            return;
        const a = pick();
        const o = owners.get(a.k);
        ev.a = a.k;
        a.ev = ev.id;
        let best = randomFree();
        for (let i = 0; i < 12; i++) {
            const p = randomFree();
            if (Math.hypot(p[0] - o.x, p[1] - o.y) > Math.hypot(best[0] - o.x, best[1] - o.y))
                best = p;
        }
        a.mode = 'run';
        goTo(a, best[0], best[1]);
    }
    else {
        const k = S.nextVisitor(g, [...dogs.keys()]);
        if (!k)
            return;
        arrive(k);
        const a = dogs.get(k);
        a.vip = true;
        ev.a = k;
        ev.ph = 1;
        ev.done = 0;
        ev.needAt = t + 9000;
        ev.until = t + 130000;
    }
    evs.push(ev);
    const [X, Y] = W2S(...(evTarget(ev) ?? [0, 0]));
    if (X < 0 || X > VW || Y < 0 || Y > VH)
        toast(ty === 'fight' ? '💢 มีหมาทะเลาะกันในสวน!' : ty === 'sick' ? '🤒 มีน้องไม่สบาย ไปช่วยหน่อย!' : ty === 'lost' ? '🧭 มีน้องหลงทาง!' : '👑 แขก VIP มาเยี่ยมสวน!');
    else if (ty === 'vip')
        toast(`👑 แขก VIP: ${DOGS[ev.a].name} มาเยี่ยมสวน!`);
}
function evDog(d, t, dt) {
    const ev = evs.find(e => e.id === d.ev);
    if (!ev) {
        d.ev = undefined;
        return;
    }
    d.phase += dt * 6;
    const hold = () => { d.mode = 'rest'; d.tx = d.x; d.ty = d.y; d.wp = []; }; // standing still on purpose
    if (ev.type === 'fight') {
        if (ev.ph === 0 && d.k === ev.b) {
            if (step(d, 2.4, dt)) {
                d.pose = 'stand';
                hold();
            }
            else {
                d.pose = 'run';
                d.mode = 'run';
            }
            return;
        }
        hold();
        const o = dogs.get(d.k === ev.a ? ev.b : ev.a);
        if (o)
            d.flip = o.x < d.x;
        d.pose = ev.ph === 1 && Math.floor(t / 260) % 2 ? 'sniff' : 'stand';
        return;
    }
    if (ev.type === 'sick') {
        hold();
        d.pose = frameOf(d.k, 'sleep', 'stand');
        return;
    }
    if (ev.type === 'lost') {
        if (ev.ph === 0) {
            if (step(d, 2.6, dt)) {
                d.pose = 'stand';
                hold();
            }
            else {
                d.pose = 'run';
                d.mode = 'run';
            }
            return;
        }
        hold();
        if (dragEv === ev.id) {
            d.pose = 'walkA';
            return;
        }
        d.pose = Math.floor(t / 900) % 3 === 0 ? 'sniff' : 'stand';
        return;
    }
}
function evRelease(ev) {
    for (const k of [ev.a, ev.b]) {
        if (!k)
            continue;
        const d = dogs.get(k);
        if (d) {
            d.ev = undefined;
            d.mode = 'walk';
            d.wp = [];
            planDog(d);
        }
        const o = owners.get(k);
        if (o && o.ev === ev.id)
            o.ev = undefined;
    }
    const v = dogs.get(ev.a);
    if (ev.type === 'vip' && v) {
        v.vip = false;
        leave(ev.a);
    }
}
function evEnd(ev, t, ok, quiet = false) {
    const i = evs.indexOf(ev);
    if (i >= 0)
        evs.splice(i, 1);
    evRelease(ev);
    if (myDog?.task === ev.id)
        myDog.task = undefined;
    if (quiet || !g.my)
        return;
    const name = DOGS[ev.a]?.name ?? '';
    if (ok && g.nb) {
        g.nb.helps++;
        if (ev.type === 'lost')
            g.nb.lost++;
    }
    if (ok) {
        const f = ev.type === 'vip' ? 1 : 1;
        const bonus = evReward(ev.type, f);
        g.money += bonus;
        addXp(EV_XP[ev.type]);
        sfxCoin();
        const d = dogs.get(ev.a);
        if (d)
            d.shine = t + 1800;
        toast(ev.type === 'fight' ? `${g.my.name}แยกน้องๆ แล้ว! +${fmt(bonus)} · ⭐+${EV_XP.fight}` : ev.type === 'sick' ? `${g.my.name}ช่วย ${name} แล้ว! +${fmt(bonus)} · ⭐+${EV_XP.sick}` : ev.type === 'lost' ? `${name} เจอเจ้าของแล้ว! +${fmt(bonus)} · ⭐+${EV_XP.lost}` : `👑 ดูแล ${name} ครบ! +${fmt(bonus)} · ⭐+${EV_XP.vip}`);
    }
    else if (ev.type === 'vip' && (ev.done ?? 0) > 0) {
        const bonus = evReward('vip', (ev.done ?? 0) / VIP_NEEDS.length * .5);
        g.money += bonus;
        addXp(2);
        toast(`👑 ${name}กลับแล้ว ดูแลได้ ${ev.done}/${VIP_NEEDS.length} · +${fmt(bonus)}`);
    }
    else if (ev.type === 'fight' || ev.type === 'sick') {
        g.satBonus = Math.max(-6, g.satBonus - 1);
        toast(ev.type === 'fight' ? '💢 ปล่อยให้ทะเลาะนานไป · ความพอใจ -1' : `🤒 เจ้าของพา ${name} กลับบ้านแล้ว · ความพอใจ -1`);
        if (ev.type === 'sick')
            leave(ev.a);
    }
    else if (ev.type === 'lost') {
        const d = dogs.get(ev.a), o = owners.get(ev.a);
        if (d && o)
            goTo(d, o.x, o.y);
    }
    save();
}
function evHelped(ev, t) {
    if (ev.type === 'vip') {
        ev.done = (ev.done ?? 0) + 1;
        ev.need = undefined;
        ev.needAt = t + 6000;
        const d = dogs.get(ev.a);
        if (d)
            d.shine = t + 900;
        if (ev.done >= VIP_NEEDS.length)
            evEnd(ev, t, true);
        return;
    }
    if (ev.type === 'fight' || ev.type === 'sick')
        evEnd(ev, t, true);
}
function addXp(n) {
    if (!g.my)
        return;
    const before = g.my.lv;
    g.my.xp += n;
    g.my.lv = helperLv(g.my.xp);
    if (g.my.lv > before) {
        const unlock = Object.keys(EV_LV).filter(k => EV_LV[k] === g.my.lv).map(k => k === 'lost' ? 'หมาหลง' : k === 'vip' ? 'แขก VIP' : k);
        setTimeout(() => toast(`🎉 ${g.my.name} เป็นผู้ช่วย Lv.${g.my.lv} · รายได้สนาม +${S.helperPct(g)}%${unlock.length ? ' · เปิด' + unlock.join(', ') : ''}`), 2700);
    }
}
function evIcon(ev) { return ev.type === 'fight' ? ['💢', 'แตะแยก!'] : ev.type === 'sick' ? ['🤒', 'แตะช่วย'] : ev.type === 'lost' ? (ev.ph === 1 ? ['🥺', 'ลากไปหาเจ้าของ'] : ['', '']) : ev.need !== undefined ? [VIP_NEEDS[ev.need], 'แตะดูแล'] : ['', '']; }
// a job off screen gets a pointer at the edge of the free area: tap it to fly there
function evWhere(ev) { const a = dogs.get(ev.a); if (!a)
    return null; if (ev.type === 'fight') {
    const b = dogs.get(ev.b);
    if (b)
        return [(a.x + b.x) / 2, (a.y + b.y) / 2];
} return [a.x, a.y]; }
function goToEv(ev) {
    const p = evWhere(ev);
    if (!p)
        return;
    const from = [cam.x, cam.y], s0 = cam.s, s1 = Math.max(cam.s, .45);
    const [bx, by] = B(p[0], p[1]);
    const t0 = performance.now();
    const step = () => { const k = Math.min(1, (performance.now() - t0) / 450), e = k * k * (3 - 2 * k); cam.x = from[0] + (bx - from[0]) * e; cam.y = from[1] + (by - from[1]) * e; cam.s = s0 + (s1 - s0) * e; clampCam(); if (k < 1)
        requestAnimationFrame(step); };
    requestAnimationFrame(step);
}
function drawEvPointers(t) {
    for (const ev of evs) {
        if (ev.type === 'fight' && ev.ph === 0)
            continue;
        const p = evWhere(ev);
        if (!p)
            continue;
        const [ic] = evIcon(ev);
        if (!ic)
            continue;
        const [X, Y] = W2S(p[0], p[1], 1.1);
        const L = UIL + 30, Rr = UIR - 30, T = UIT + 34, Bm = UIB - 30;
        if (X > L && X < Rr && Y > T && Y < Bm)
            continue; // on screen: its own bubble shows
        const cx = (L + Rr) / 2, cy = (T + Bm) / 2, dx = X - cx, dy = Y - cy;
        const k = Math.min((Rr - cx) / Math.max(1e-3, Math.abs(dx)), (Bm - cy) / Math.max(1e-3, Math.abs(dy)));
        const PX = cx + dx * k, PY = cy + dy * k, ang = Math.atan2(dy, dx), pulse = 1 + .08 * Math.sin(t / 180);
        ctx.save();
        ctx.translate(PX, PY);
        ctx.fillStyle = '#FF8A3C';
        ctx.shadowColor = 'rgba(0,0,0,.25)';
        ctx.shadowBlur = 8;
        ctx.save();
        ctx.rotate(ang);
        ctx.beginPath();
        ctx.moveTo(30 * pulse, 0);
        ctx.lineTo(14, -11);
        ctx.lineTo(14, 11);
        ctx.closePath();
        ctx.fill();
        ctx.restore();
        ctx.beginPath();
        ctx.arc(0, 0, 21 * pulse, 0, 6.283);
        ctx.fill();
        ctx.shadowBlur = 0;
        ctx.fillStyle = '#fff';
        ctx.beginPath();
        ctx.arc(0, 0, 17 * pulse, 0, 6.283);
        ctx.fill();
        ctx.font = '19px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(ic, 0, 1);
        ctx.restore();
        hits.push({ kind: 'evgo', id: String(ev.id), x: PX - 28, y: PY - 28, w: 56, h: 56 });
    }
}
function drawEvents(t) {
    for (const ev of evs) {
        const [ic, tip] = evIcon(ev);
        if (!ic)
            continue;
        if (ev.type === 'fight' && ev.ph === 0)
            continue;
        const a = dogs.get(ev.a);
        if (!a)
            continue;
        const r = evRects.get(ev.a);
        let X, Y;
        if (ev.type === 'fight') {
            const b = dogs.get(ev.b);
            [X, Y] = W2S((a.x + b.x) / 2, (a.y + b.y) / 2, 1.25);
        }
        else if (r) {
            X = r.x + r.w / 2;
            Y = r.y + r.h * .05 - 22;
        }
        else
            [X, Y] = W2S(a.x, a.y, 1.1);
        const R = 19, frac = Math.max(0, (ev.until - t) / (ev.until - ev.t0)), helping = myDog?.task === ev.id;
        ctx.save();
        ctx.fillStyle = '#fff';
        ctx.shadowColor = 'rgba(0,0,0,.25)';
        ctx.shadowBlur = 8;
        ctx.beginPath();
        ctx.arc(X, Y, R, 0, 6.283);
        ctx.fill();
        ctx.shadowBlur = 0;
        ctx.strokeStyle = frac < .3 ? '#FF5A4E' : '#FF9A3C';
        ctx.lineWidth = 4;
        ctx.beginPath();
        ctx.arc(X, Y, R - 2, -Math.PI / 2, -Math.PI / 2 + 6.283 * frac);
        ctx.stroke();
        ctx.font = '20px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(ic, X, Y + 1);
        const lab = dragEv === ev.id ? '' : helping ? `${g.my.name}กำลังไป…` : tip;
        ctx.font = '700 12px -apple-system,sans-serif';
        const tw = ctx.measureText(lab).width + 14;
        if (lab) {
            ctx.fillStyle = 'rgba(255,255,255,.95)';
            ctx.beginPath();
            ctx.roundRect(X - tw / 2, Y - R - 24, tw, 20, 10);
            ctx.fill();
            ctx.fillStyle = '#5A5870';
            ctx.fillText(lab, X, Y - R - 13.5);
        }
        ctx.restore();
        if (ev.type === 'lost' && r)
            hits.push({ kind: 'lost', id: String(ev.id), x: r.x - 8, y: Math.min(r.y, Y - R) - 8, w: r.w + 16, h: r.y + r.h - Math.min(r.y, Y - R) + 16 });
        else
            hits.push({ kind: 'ev', id: String(ev.id), x: X - R - 10, y: Y - R - 26, w: 2 * R + 20, h: 2 * R + 34 });
        if (ev.type === 'lost' && ev.ph === 1) {
            const o = owners.get(ev.a);
            if (o) {
                const [OX, OY] = W2S(o.x, o.y, 2.0);
                ctx.save();
                ctx.fillStyle = '#fff';
                ctx.shadowColor = 'rgba(0,0,0,.25)';
                ctx.shadowBlur = 6;
                ctx.beginPath();
                ctx.arc(OX, OY - 12, 13, 0, 6.283);
                ctx.fill();
                ctx.shadowBlur = 0;
                ctx.font = '15px sans-serif';
                ctx.textAlign = 'center';
                ctx.textBaseline = 'middle';
                ctx.fillText('❓', OX, OY - 11);
                ctx.restore(); // the owner looking for the dog
                if (dragEv === ev.id) {
                    const [DX, DY] = W2S(a.x, a.y, .5);
                    ctx.save();
                    ctx.setLineDash([9, 7]);
                    ctx.lineWidth = 4;
                    ctx.strokeStyle = '#FF8A3C';
                    ctx.beginPath();
                    ctx.moveTo(DX, DY);
                    ctx.lineTo(OX, OY + 4);
                    ctx.stroke();
                    ctx.restore();
                }
            }
        }
    }
}
function evTap(id) {
    const ev = evs.find(e => e.id === id);
    if (!ev || !myDog || !g.my)
        return;
    if (myDog.race || myDog.act === 'course' || trial?.q.includes(myDog)) {
        toast(`${g.my.name} กำลังแข่งอยู่ เดี๋ยวค่อยช่วยนะ`);
        return;
    }
    if (ev.type === 'vip' && ev.need === undefined)
        return;
    myDog.task = ev.id;
    myDog.at = 0;
    myDog.wait = 0;
    S.track(g, 'd_play');
}
// dragging a lost dog back to its owner
let dragEv = null;
function S2W(X, Y) {
    const a = META.base.aff, bx = cam.x + (X - VW / 2) / cam.s - a.o[0] - a.ez[0] * GROUND, by = cam.y + (Y - VH / 2) / cam.s - a.o[1] - a.ez[1] * GROUND;
    const det = a.ex[0] * a.ey[1] - a.ey[0] * a.ex[1];
    return [(bx * a.ey[1] - a.ey[0] * by) / det, (a.ex[0] * by - bx * a.ex[1]) / det];
}
function dragMove(X, Y) {
    const ev = evs.find(e => e.id === dragEv);
    const d = ev && dogs.get(ev.a);
    if (!ev || !d) {
        dragEv = null;
        return;
    }
    const [x, y] = S2W(X, Y + 18);
    const c = cellOf(x, y);
    if (c >= 0 && navCell[c] !== -1) {
        if (Math.abs(x - d.x) > .01)
            d.flip = x < d.x;
        d.x = x;
        d.y = y;
        d.tx = x;
        d.ty = y;
        d.wp = [];
    }
}
function dragEnd() {
    const ev = evs.find(e => e.id === dragEv);
    dragEv = null;
    if (!ev)
        return;
    const d = dogs.get(ev.a), o = owners.get(ev.a);
    if (!d)
        return;
    const c = cellOf(d.x, d.y);
    if (c >= 0 && navCell[c] > 0) {
        const n = nearestOpen(c);
        if (n >= 0)
            [d.x, d.y] = cellXY(n);
    }
    if (o && Math.hypot(d.x - o.x, d.y - o.y) < 1.8)
        evEnd(ev, performance.now(), true);
}
// newbie missions: a chip in the top card, a list in its own sheet
let nbSig = '';
function nbHud() {
    const el2 = $('#nb');
    if (!S.nbActive(g) || !g.my) {
        if (el2.style.display !== 'none') {
            el2.style.display = 'none';
            measureUI();
        }
        return;
    }
    const done = g.nb.done.length, ready = NEWBIE.some(m => !g.nb.done.includes(m.id) && S.nbDoneNow(g, m.id)) || done === NEWBIE.length;
    const sig = done + '|' + ready;
    if (sig === nbSig && el2.style.display !== 'none')
        return;
    nbSig = sig;
    el2.style.display = '';
    el2.innerHTML = `<span>🎓 ภารกิจมือใหม่ ${done}/${NEWBIE.length}</span>${ready ? '<b>รับรางวัล!</b>' : ''}<em>›</em>`;
    measureUI();
}
const nbText = (m) => m.text.replace('{name}', g.my ? esc(g.my.name) : 'หมาของเรา');
function newbieSheet() {
    const n = g.nb;
    const rows = NEWBIE.map(m => {
        const got = n.done.includes(m.id), ok = S.nbDoneNow(g, m.id);
        return `<div class="it ${got ? 'nbdone' : ''}"><div class="ic">${m.icon}</div><div class="t"><b>${nbText(m)}</b>รางวัล ${fmt(m.reward)}</div>${got ? `<button class="btn g" disabled>✓</button>` : ok ? `<button class="btn ok" data-act="nb:${m.id}">รับ</button>` : `<button class="btn g" disabled>ยังไม่เสร็จ</button>`}</div>`;
    }).join('');
    const all = n.done.length === NEWBIE.length;
    return `<h3>ภารกิจมือใหม่</h3><div class="sub">ทำทีละข้อ ได้เงินทุกข้อ ครบแล้วรับโบนัสก้อนใหญ่</div>
    <div class="nbhero"><div class="big">🎁</div><div style="flex:1"><b>ครบ ${NEWBIE.length} ข้อ รับ ${fmt(NEWBIE_BONUS)}</b><span>ทำไปแล้ว ${n.done.length}/${NEWBIE.length}</span></div>${all ? `<button class="btn ok" data-act="nbbonus">รับโบนัส</button>` : ''}</div>${rows}`;
}
function urgentEv() { return [...evs].filter(e => !(e.type === 'fight' && e.ph === 0) && !(e.type === 'lost' && e.ph === 0)).sort((a, b) => a.until - b.until)[0]; }
function helperHud(t) {
    const el2 = $('#helper');
    if (!g.my) {
        el2.style.display = 'none';
        return;
    }
    el2.style.display = '';
    const urgent = urgentEv();
    let h;
    if (urgent) {
        const left = Math.max(0, Math.ceil((urgent.until - t) / 1000));
        const nm = DOGS[urgent.a]?.name ?? '';
        const txt = urgent.type === 'fight' ? '💢 หมาทะเลาะกัน · แตะแยก' : urgent.type === 'sick' ? `🤒 ${nm} ไม่สบาย · แตะช่วย` : urgent.type === 'lost' ? `🧭 ${nm} หลงทาง · ลากไปหาเจ้าของ` : `👑 VIP ${nm} · ดูแล ${urgent.done ?? 0}/${VIP_NEEDS.length}`;
        h = `<span class="ev">${txt} · ${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')}</span><em>ไปดู ›</em>`;
    }
    else {
        const lv = g.my.lv, lo = HELPER_XP[lv - 1] ?? 0, hi = HELPER_XP[lv] ?? lo + 100;
        const pct = Math.min(100, (g.my.xp - lo) / (hi - lo) * 100);
        h = `<span>🐶 ${esc(g.my.name)} · Lv.${lv} · ⭐ ${g.my.xp}/${hi}</span><i class="bar"><b style="width:${pct}%"></b></i><em>แต่ง ›</em>`;
    }
    if (el2.dataset.h !== h) {
        el2.innerHTML = h;
        el2.dataset.h = h;
    }
}
const esc = (s) => s.replace(/[&<>"]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]));
// adoption: offered once the park reaches Lv.2; the player picks breed, colour and name (and can change them later from the dog book)
const BREEDS = (() => { const seen = new Set(); return Object.keys(DOGS).filter(k => { const b = DOGS[k].breed; if (seen.has(b))
    return false; seen.add(b); return true; }); })();
const FRAME_URL = {};
function frameURL(k, tint) {
    const key = k + ':' + tint;
    if (FRAME_URL[key])
        return FRAME_URL[key];
    const im = IMG['S_' + k], m = META.chars[k];
    if (!im?.width || !m)
        return '';
    const c = document.createElement('canvas');
    c.width = m.fw;
    c.height = m.fh;
    c.getContext('2d').drawImage(im, 0, 0, m.fw, m.fh, 0, 0, m.fw, m.fh);
    return FRAME_URL[key] = tintSheet(c, TINTS[tint].c).toDataURL();
}
const pick = { k: '', tint: 0 };
let adoptEdit = false;
function openAdopt(edit) {
    adoptEdit = edit;
    pick.k = g.my?.k ?? BREEDS[Math.floor(Math.random() * BREEDS.length)];
    pick.tint = g.my?.tint ?? 0;
    $('#adopt-name').value = g.my?.name ?? '';
    $('#adopt h3').textContent = edit ? '🐶 แก้ไขหมาของฉัน' : '🎉 รับเลี้ยงหมาของคุณ';
    $('#adopt-go').textContent = edit ? 'บันทึก' : 'รับเลี้ยง 🐾';
    $('#adopt .x').style.display = edit ? '' : 'none';
    renderAdopt();
    hideToast();
    $('#adopt').classList.add('on');
}
function renderAdopt() {
    const k = pick.k;
    $('#adopt-img').setAttribute('src', frameURL(k, pick.tint));
    $('#adopt-tags').innerHTML = `<span>${DOGS[k].breed}</span><span>${TINTS[pick.tint].n}</span><span>ชอบ${DOGS[k].likes}</span>`;
    $('#adopt-breeds').innerHTML = BREEDS.map(b => `<button class="${b === pick.k ? 'on' : ''}" data-k="${b}"><img src="${frameURL(b, pick.tint)}" alt=""><small>${DOGS[b].breed}</small></button>`).join('');
    $('#adopt-tints').innerHTML = TINTS.map((t, i) => `<button class="${i === pick.tint ? 'on' : ''}" data-t="${i}"><i style="background:${t.c ? `rgb(${t.c.join(',')})` : 'conic-gradient(#E8B36A 0 33%,#FFF 0 66%,#6B4A35 0)'}"></i>${t.n.replace('สี', '')}</button>`).join('');
    requestAnimationFrame(() => { const on = $('#adopt-breeds .on'), row = $('#adopt-breeds'); if (on)
        row.scrollLeft = on.offsetLeft - row.clientWidth / 2 + on.clientWidth / 2; });
}
function adoptCheck() { if (!g.my && !$('#adopt').classList.contains('on') && !$('#storywrap').classList.contains('on'))
    openAdopt(false); }
function bindAdopt() {
    $('#adopt').addEventListener('click', e => {
        const t = e.target;
        const b = t.closest('[data-k]'), c = t.closest('[data-t]');
        if (b) {
            pick.k = b.dataset.k;
            renderAdopt();
        }
        else if (c) {
            pick.tint = +c.dataset.t;
            renderAdopt();
        }
        else if (t.closest('.x'))
            $('#adopt').classList.remove('on');
    });
    $('#adopt-go').addEventListener('click', () => {
        const name = $('#adopt-name').value.trim().slice(0, 12);
        if (!name) {
            $('#adopt-name').focus();
            toast('ตั้งชื่อน้องก่อนนะ');
            return;
        }
        const was = myDog ? [myDog.x, myDog.y] : null;
        if (g.my) {
            g.my.k = pick.k;
            g.my.tint = pick.tint;
            g.my.name = name;
        }
        else
            g.my = { k: pick.k, tint: pick.tint, name, xp: 0, lv: 1 };
        g.adoptRoll = undefined;
        save();
        $('#adopt').classList.remove('on');
        myDog = null;
        setupMyDog();
        const nd = myDogNow();
        if (nd && was) {
            [nd.x, nd.y] = was;
            nd.tx = nd.x;
            nd.ty = nd.y;
        }
        if (nd) {
            focusWorld(nd.x, nd.y);
            nd.shine = performance.now() + 2500;
        }
        nbHud();
        helperHud(performance.now());
        if (adoptEdit)
            toast(`บันทึกแล้ว · ${name}`);
        else {
            toast(`${name} มาอยู่ที่สวนแล้ว! คอยแตะงานด่วนให้${name}ไปช่วย`);
            nextEv = performance.now() + 25000;
        }
    });
}
// ---------- collar for my dog: colour, pattern and a charm, bought with coins, painted onto the sprite along the modelled collar
const COLLAR_COL = { red: ['แดง', '#D9443A', 0], pink: ['ชมพู', '#EF7FA6', 200], sky: ['ฟ้า', '#4FB3EE', 200], navy: ['น้ำเงิน', '#2F4FA8', 200], green: ['เขียว', '#3FA45A', 200], yellow: ['เหลือง', '#F2C230', 200], purple: ['ม่วง', '#8A62D6', 200], black: ['ดำ', '#2B2626', 200] };
const COLLAR_PAT = { plain: ['เรียบ', 0], stripe: ['ลายทาง', 600], dots: ['ลายจุด', 600], duo: ['สองสี', 900] };
const COLLAR_TAG = { none: ['ไม่มีจี้', 0, ''], gold: ['จี้กลมทอง', 1000, '#F2C230'], bone: ['จี้กระดูก', 1500, '#DDE2EA'], heart: ['จี้หัวใจ', 1500, '#F06292'], star: ['จี้ดาว', 2000, '#FFD54A'] };
const myCollar = () => g.my?.collar ?? { c: 'red', p: 'plain', t: 'none' };
const owns = (id) => !!g.my && (id.endsWith(':red') || id.endsWith(':plain') || id.endsWith(':none') || (g.my.own ?? []).includes(id));
const hexRGB = (h) => [1, 3, 5].map(i => parseInt(h.slice(i, i + 2), 16));
let cmWait = false;
function paintCollar(sheet, base, col) {
    const cm = IMG['CM_' + base], m = META.chars[base];
    if (!cm?.width || !m)
        return false;
    const W = sheet.width, H = sheet.height, x = sheet.getContext('2d');
    const mc = document.createElement('canvas');
    mc.width = W;
    mc.height = H;
    const mx = mc.getContext('2d');
    mx.drawImage(cm, 0, 0, W, H);
    const M = mx.getImageData(0, 0, W, H).data, d = x.getImageData(0, 0, W, H), p = d.data;
    const c1 = hexRGB(COLLAR_COL[col.c]?.[1] ?? '#D9443A'), c2 = [250, 248, 242];
    const r = m.fw > 120 ? 2 : 1, si = Math.max(0, m.frames.indexOf('stand'));
    let standMaxX = 0;
    for (let y = 0; y < H; y++)
        for (let xx = 0; xx < m.fw; xx++)
            if (M[(y * W + si * m.fw + xx) * 4] > 127)
                standMaxX = Math.max(standMaxX, xx);
    const tags = [];
    m.frames.forEach((f, i) => {
        const ox = i * m.fw, toy = f.startsWith('toy');
        let by = -1, bx = 0, cy = 0, n = 0;
        const on = (xx, y) => xx >= 0 && xx < m.fw && y >= 0 && y < H && M[(y * W + ox + xx) * 4] > 127 && !(toy && xx > standMaxX + 3);
        for (let y = 0; y < H; y++)
            for (let xx = 0; xx < m.fw; xx++)
                if (on(xx, y)) {
                    cy += y;
                    n++;
                    if (y > by) {
                        by = y;
                        bx = xx;
                    }
                }
        if (!n)
            return;
        cy /= n;
        for (let y = 0; y < H; y++)
            for (let xx = 0; xx < m.fw; xx++) {
                let hit = false, core = on(xx, y);
                for (let dy = -r; dy <= r && !hit; dy++)
                    for (let dx = -r; dx <= r && !hit; dx++)
                        if (dx * dx + dy * dy <= r * r + 1 && on(xx + dx, y + dy))
                            hit = true;
                if (!hit)
                    continue;
                const k = (y * W + ox + xx) * 4;
                if (p[k + 3] < 40 && !core)
                    continue;
                const u = xx + y; // runs across the band, good enough at this size
                const alt = col.p === 'stripe' ? Math.floor(u / 3) % 2 === 1 : col.p === 'dots' ? (xx % 4 === 1 && y % 4 === 1) : col.p === 'duo' ? y < cy : false;
                const c = alt ? c2 : c1, sh = core ? 1 : .8;
                p[k] = c[0] * sh;
                p[k + 1] = c[1] * sh;
                p[k + 2] = c[2] * sh;
                p[k + 3] = 255;
            }
        if (col.t !== 'none' && by >= 0)
            tags.push([ox + bx, by]);
    });
    x.putImageData(d, 0, 0);
    const tc = COLLAR_TAG[col.t]?.[2];
    if (tc) {
        const tr = Math.max(2, Math.round(m.fw / 42));
        for (const [tx, ty] of tags) {
            x.fillStyle = tc;
            x.strokeStyle = 'rgba(60,40,20,.55)';
            x.lineWidth = 1;
            x.beginPath();
            x.arc(tx, ty + tr + 1, tr, 0, 6.283);
            x.fill();
            x.stroke();
            x.fillStyle = 'rgba(255,255,255,.7)';
            x.fillRect(tx - tr * .45, ty + tr * .55, Math.max(1, tr * .5), Math.max(1, tr * .5));
        }
    }
    return true;
}
function mySheet(base, tint, col) {
    const im = IMG['S_' + base];
    const sh = tintSheet(im, TINTS[tint]?.c ?? null);
    if (!paintCollar(sh, base, col) && !IMG['CM_' + base] && !cmWait) {
        cmWait = true;
        load('CM_' + base, `g3/CM_${base}.png`).then(() => { cmWait = false; myDog = null; mdRender(); });
    }
    return sh;
}
// the "my dog" window
let mdTry = null;
function openMyDog() { if (!g.my)
    return; hideToast(); mdTry = { ...myCollar() }; mdRender(); $('#mydog').classList.add('on'); }
function mdRender() {
    if (!g.my || !$('#mydog').classList.contains('on') && mdTry === null)
        return;
    const t = mdTry ?? myCollar();
    const k = g.my.k, m = META.chars[k];
    if (!m)
        return;
    const sh = mySheet(k, g.my.tint, t);
    const cv2 = $('#md-pic');
    cv2.width = m.fw * 2;
    cv2.height = m.fh * 2;
    const x = cv2.getContext('2d');
    x.imageSmoothingQuality = 'high';
    x.drawImage(sh, 0, 0, m.fw, m.fh, 0, 0, m.fw * 2, m.fh * 2);
    drawCollarArt($('#md-collar'), t);
    $('#md-name').textContent = g.my.name;
    $('#md-sub').textContent = `${DOGS[k].breed} · ${TINTS[g.my.tint].n} · ผู้ช่วย Lv.${g.my.lv} · รายได้สนาม +${S.helperPct(g)}%`;
    const chip = (grp, id, label, price, sw) => {
        const own = owns(grp + ':' + id), on = t[grp] === id;
        return `<button class="${on ? 'on' : ''}" data-md="${grp}:${id}">${sw}${label}${own ? '' : `<small>${fmt(price)}</small>`}</button>`;
    };
    $('#md-col').innerHTML = Object.entries(COLLAR_COL).map(([id, [n, h, pr]]) => chip('c', id, n, pr, `<i style="background:${h}"></i>`)).join('');
    $('#md-pat').innerHTML = Object.entries(COLLAR_PAT).map(([id, [n, pr]]) => chip('p', id, n, pr, '')).join('');
    $('#md-tag').innerHTML = Object.entries(COLLAR_TAG).map(([id, [n, pr, h]]) => chip('t', id, n, pr, h ? `<i style="background:${h}"></i>` : '')).join('');
    const need = ['c', 'p', 't'].filter(gk => !owns(gk + ':' + t[gk]));
    const cost = need.reduce((s, gk) => s + (gk === 'c' ? COLLAR_COL[t.c][2] : gk === 'p' ? COLLAR_PAT[t.p][1] : COLLAR_TAG[t.t][1]), 0);
    const same = JSON.stringify(t) === JSON.stringify(myCollar());
    const b = $('#md-go');
    b.textContent = same ? 'ใส่อยู่' : cost ? `ซื้อแล้วใส่ ${fmt(cost)}` : 'ใส่ปลอกคอนี้';
    b.disabled = same;
    b.dataset.dim = cost > g.money ? '1' : '';
    if (!b.dataset.dim)
        delete b.dataset.dim;
    $('#md-money').textContent = `มีอยู่ ${fmt(g.money)}`;
    for (const b of document.querySelectorAll('#md-tabs [data-mdtab]'))
        b.classList.toggle('on', b.dataset.mdtab === mdTab);
    $('#md-tab-collar').style.display = mdTab === 'collar' ? '' : 'none';
    $('#md-tab-race').style.display = mdTab === 'race' ? '' : 'none';
    if (mdTab === 'race') {
        const h = raceTabHtml();
        if ($('#md-tab-race').innerHTML !== h)
            $('#md-tab-race').innerHTML = h;
    }
}
let mdTab = 'collar', mdTick = 0;
function drawCollarArt(c, t) {
    const W = 300, H = 110;
    c.width = W * 2;
    c.height = H * 2;
    const x = c.getContext('2d');
    x.scale(2, 2);
    x.clearRect(0, 0, W, H);
    const col = COLLAR_COL[t.c][1];
    x.save();
    x.beginPath();
    x.ellipse(W / 2, 18, 120, 46, 0, .12 * Math.PI, .88 * Math.PI);
    x.lineWidth = 20;
    x.strokeStyle = col;
    x.lineCap = 'round';
    x.stroke();
    x.clip(new Path2D(`M0 0H${W}V${H}H0Z`));
    x.restore();
    // pattern drawn along the band
    for (let i = 0; i <= 40; i++) {
        const a = (.12 + .76 * i / 40) * Math.PI, px = W / 2 + Math.cos(a) * 120, py = 18 + Math.sin(a) * 46;
        if (t.p === 'stripe' && i % 4 < 2) {
            x.fillStyle = '#FAF8F2';
            x.beginPath();
            x.arc(px, py, 5.5, 0, 6.283);
            x.fill();
        }
        if (t.p === 'dots' && i % 4 === 0) {
            x.fillStyle = '#FAF8F2';
            x.beginPath();
            x.arc(px, py, 3.2, 0, 6.283);
            x.fill();
        }
        if (t.p === 'duo') {
            x.fillStyle = '#FAF8F2';
            x.beginPath();
            x.arc(px + Math.cos(a) * 5, py - 5, 3.5, 0, 6.283);
            x.fill();
        }
    }
    const tg = COLLAR_TAG[t.t];
    if (tg[2]) {
        const tx = W / 2, ty = 18 + 46 + 22;
        x.strokeStyle = '#B99A55';
        x.lineWidth = 2;
        x.beginPath();
        x.moveTo(tx, ty - 22);
        x.lineTo(tx, ty - 12);
        x.stroke();
        x.fillStyle = tg[2];
        x.beginPath();
        if (t.t === 'heart') {
            x.moveTo(tx, ty + 12);
            x.bezierCurveTo(tx - 18, ty, tx - 12, ty - 14, tx, ty - 6);
            x.bezierCurveTo(tx + 12, ty - 14, tx + 18, ty, tx, ty + 12);
        }
        else if (t.t === 'star') {
            for (let i = 0; i < 10; i++) {
                const a = -Math.PI / 2 + i * Math.PI / 5, rr = i % 2 ? 6 : 14;
                x.lineTo(tx + Math.cos(a) * rr, ty + Math.sin(a) * rr);
            }
            x.closePath();
        }
        else if (t.t === 'bone') {
            x.roundRect(tx - 12, ty - 4, 24, 8, 4);
            for (const [sx, sy] of [[-12, -4], [-12, 4], [12, -4], [12, 4]])
                x.moveTo(tx + sx + 5, ty + sy), x.arc(tx + sx, ty + sy, 5, 0, 6.283);
        }
        else
            x.arc(tx, ty, 12, 0, 6.283);
        x.fill();
        x.strokeStyle = 'rgba(90,60,20,.4)';
        x.lineWidth = 1.5;
        x.stroke();
        if (t.t === 'gold') {
            x.fillStyle = '#7A5A1A';
            x.font = '700 9px -apple-system,sans-serif';
            x.textAlign = 'center';
            x.textBaseline = 'middle';
            x.fillText(g.my.name.slice(0, 4), tx, ty + 1);
        }
    }
}
function bindMyDog() {
    $('#mydog').addEventListener('click', e => {
        const t = e.target;
        const b = t.closest('[data-md]');
        if (b && mdTry) {
            const [gk, id] = b.dataset.md.split(':');
            mdTry[gk] = id;
            mdRender();
            return;
        }
        const tb = t.closest('[data-mdtab]');
        if (tb) {
            mdTab = tb.dataset.mdtab;
            mdRender();
            return;
        }
        const cp = t.closest('[data-comp]');
        if (cp && !cp.disabled) {
            const [c, k] = cp.dataset.comp.split(':');
            startComp(c, k);
            return;
        }
        if (t.closest('.x')) {
            $('#mydog').classList.remove('on');
            mdTry = null;
            return;
        }
        if (t.closest('#md-edit')) {
            $('#mydog').classList.remove('on');
            mdTry = null;
            openAdopt(true);
            return;
        }
    });
    $('#md-go').addEventListener('click', () => {
        if (!g.my || !mdTry)
            return;
        const t = mdTry;
        const need = ['c', 'p', 't'].filter(gk => !owns(gk + ':' + t[gk]));
        const cost = need.reduce((s, gk) => s + (gk === 'c' ? COLLAR_COL[t.c][2] : gk === 'p' ? COLLAR_PAT[t.p][1] : COLLAR_TAG[t.t][1]), 0);
        if (cost > g.money) {
            toast(`เงินไม่พอ ขาดอีก ${fmt(cost - g.money)}`);
            return;
        }
        g.money -= cost;
        g.my.own = [...(g.my.own ?? []), ...need.map(gk => gk + ':' + t[gk])];
        g.my.collar = { ...t };
        save();
        myDog && (IMG.S_me = mySheet(g.my.k, g.my.tint, g.my.collar));
        if (myDog)
            myDog.shine = performance.now() + 1800;
        if (cost)
            sfxCoin();
        toast(cost ? `ใส่ปลอกคอใหม่แล้ว · ใช้ ${fmt(cost)}` : 'ใส่ปลอกคอแล้ว');
        mdRender();
    });
    $('#raceres').addEventListener('click', e => { if (e.target.closest('[data-res]'))
        $('#raceres').classList.remove('on'); });
    $('#helper').addEventListener('click', () => { if (!g.my)
        return; const u = urgentEv(); if (u) {
        goToEv(u);
        return;
    } openMyDog(); });
}
let lastAdopt = 0;
function frame(t) {
    const dt = Math.min(.1, (t - lastT) / 1000);
    lastT = t;
    if (t - lastAccrue > 250) {
        S.accrue(g, now());
        lastAccrue = t;
    }
    manageVisitors(t);
    raceTick(t);
    trialTick(t);
    evTick(t);
    moveAll(dt, t);
    myStep(t, dt);
    compBar(t);
    if (t - lastAdopt > 1500) {
        lastAdopt = t;
        adoptCheck();
    }
    clampCam();
    draw(t);
    updateHud(t);
    requestAnimationFrame(frame);
}
function drawLayer(name, pre = 'L_', alpha = 1) {
    const m = META.layers[name], im = IMG[pre + name];
    if (!m || !im?.width)
        return;
    const [X, Y] = SC(m.x, m.y);
    const w = im.width * cam.s, h = im.height * cam.s;
    if (X > VW || Y > VH || X + w < 0 || Y + h < 0)
        return;
    if (alpha < 1) {
        ctx.save();
        ctx.globalAlpha = alpha;
        ctx.drawImage(im, X, Y, w, h);
        ctx.restore();
    }
    else
        ctx.drawImage(im, X, Y, w, h);
}
const isCanopy = (layer) => /^(seat[LR]_s|entry\d_s)$/.test(layer);
// screen rectangles of characters drawn this frame, to see through an umbrella that hides someone
let charRects = [];
// a frame with mud splashed on the lower body, cached per sprite frame
const MUDDY = {};
function muddyFrame(key, i) {
    const id = key + ':' + i;
    if (MUDDY[id])
        return MUDDY[id];
    const m = META.chars[key], im = IMG['S_' + key];
    const c = document.createElement('canvas');
    c.width = m.fw;
    c.height = m.fh;
    const x = c.getContext('2d');
    x.drawImage(im, i * m.fw, 0, m.fw, m.fh, 0, 0, m.fw, m.fh);
    x.globalCompositeOperation = 'source-atop';
    let r = 11 + key.length;
    const R = () => (r = r * 16807 % 2147483647) / 2147483647;
    const top = m.ay * .22;
    x.fillStyle = 'rgba(92,62,36,.85)';
    x.fillRect(0, m.ay * .66, m.fw, m.fh);
    for (let n = 0; n < 44; n++) {
        x.globalAlpha = .55 + R() * .35;
        x.beginPath();
        x.ellipse(R() * m.fw, top + R() * (m.ay - top), 4 + R() * 9, 3 + R() * 7, R() * 3, 0, 6.283);
        x.fill();
    }
    return (MUDDY[id] = c);
}
// first frame name the sheet has, so characters without the new poses fall back to the old ones
function frameOf(key, ...names) { const f = META.chars[key]?.frames ?? []; return names.find(n => f.includes(n)) ?? names[names.length - 1]; }
function drawChar(key, pose, x, y, flip, lift = 0, fx = {}) {
    const m = META.chars[key], im = IMG['S_' + key];
    if (!m || !im?.width)
        return null;
    const i = Math.max(0, m.frames.indexOf(pose));
    const k = cam.s * .5; // sprites are 144 px/m, the base 72 px/m
    const [X, Y] = W2S(x, y, fx.z ?? GROUND);
    const w = m.fw * k, h = m.fh * k;
    if (X + w < 0 || X - w > VW || Y + h < 0 || Y - h > VH)
        return null;
    if (fx.cutZ !== undefined)
        fx.cut = (Y - W2S(x, y, fx.cutZ)[1]) / (m.ay * k);
    if (!fx.noShadow && !fx.cut) {
        const SY = fx.shadowZ !== undefined ? W2S(x, y, fx.shadowZ)[1] : Y;
        ctx.save();
        ctx.globalAlpha = .22;
        ctx.fillStyle = '#23361f';
        ctx.beginPath();
        ctx.ellipse(X, SY, w * .32, w * .1, 0, 0, 6.283);
        ctx.fill();
        ctx.restore();
    }
    ctx.save();
    ctx.translate(X, Y - lift);
    if (fx.cut) {
        const cy = -m.ay * k * fx.cut;
        ctx.beginPath();
        ctx.rect(-w * 2, -h * 3, w * 4, h * 3 + cy);
        ctx.clip();
    }
    if (flip)
        ctx.scale(-1, 1);
    if (fx.mud)
        ctx.drawImage(muddyFrame(key, i), -m.ax * k, -m.ay * k, w, h);
    else
        ctx.drawImage(im, i * m.fw, 0, m.fw, m.fh, -m.ax * k, -m.ay * k, w, h);
    ctx.restore();
    if (fx.cut) {
        const cy = Y - lift - m.ay * k * fx.cut;
        ctx.save();
        ctx.strokeStyle = 'rgba(255,255,255,.75)';
        ctx.lineWidth = Math.max(1, 2 * cam.s * 2);
        ctx.beginPath();
        ctx.ellipse(X, cy, w * .34, w * .08, 0, 0, 6.283);
        ctx.stroke();
        ctx.restore();
    }
    return { x: X - (flip ? w - m.ax * k : m.ax * k), y: Y - m.ay * k - lift, w, h };
}
// placeholders until the cheer and coffee poses are sculpted: a small emoji by the hands
function emojiAt(e, r, t, kind) {
    const sz = Math.max(10, r.h * .16);
    ctx.save();
    ctx.font = `${sz}px sans-serif`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    if (kind === 0)
        ctx.fillText(e, r.x + r.w / 2, r.y - sz * .2 - Math.abs(Math.sin(t / 160)) * sz * .3);
    else {
        ctx.globalAlpha = Math.floor(t / 2500) % 2 ? 1 : .0;
        ctx.fillText(e, r.x + r.w * .7, r.y + r.h * .45);
    }
    ctx.restore();
}
function sparkle(r, t) {
    ctx.save();
    ctx.fillStyle = '#FFF6C8';
    for (let i = 0; i < 5; i++) {
        const a = t / 300 + i * 1.26;
        const x = r.x + r.w / 2 + Math.cos(a) * r.w * .45, y = r.y + r.h * .45 + Math.sin(a * 1.3) * r.h * .35;
        const s = (2 + 2 * Math.abs(Math.sin(t / 200 + i))) * Math.max(1, cam.s * 2);
        ctx.beginPath();
        ctx.moveTo(x, y - s * 2);
        ctx.lineTo(x + s * .6, y);
        ctx.lineTo(x, y + s * 2);
        ctx.lineTo(x - s * .6, y);
        ctx.closePath();
        ctx.fill();
        ctx.beginPath();
        ctx.moveTo(x - s * 2, y);
        ctx.lineTo(x, y + s * .6);
        ctx.lineTo(x + s * 2, y);
        ctx.lineTo(x, y - s * .6);
        ctx.closePath();
        ctx.fill();
    }
    ctx.restore();
}
function hidesSomeone(layer) {
    const m = META.layers[layer];
    const ob = m.ob ?? [0, 0, m.w, m.h];
    const [X, Y] = SC(m.x + ob[0], m.y + ob[1]);
    const w = ob[2] * cam.s, h = ob[3] * cam.s * .75;
    return charRects.some(c => c.wy > m.wy - .6 && c.x < X + w && c.x + c.w > X && c.y < Y + h && c.y + c.h > Y && (Math.min(c.y + c.h, Y + h) - Math.max(c.y, Y)) > c.h * .3);
}
function sectorPath(lv) {
    const s = SECTORS.find(q => q.lv === lv);
    let a0 = s.a0, a1 = s.a1;
    if (a1 <= a0)
        a1 += 360;
    ctx.beginPath();
    const N = 28;
    for (let i = 0; i <= N; i++) {
        const a = (a0 + (a1 - a0) * i / N) * Math.PI / 180;
        const [X, Y] = W2S(PARK_CENTER.x + Math.cos(a) * (OUTER_R + .6), PARK_CENTER.y + Math.sin(a) * (OUTER_R + .6));
        i ? ctx.lineTo(X, Y) : ctx.moveTo(X, Y);
    }
    for (let i = N; i >= 0; i--) {
        const a = (a0 + (a1 - a0) * i / N) * Math.PI / 180;
        const [X, Y] = W2S(PARK_CENTER.x + Math.cos(a) * INNER_R, PARK_CENTER.y + Math.sin(a) * INNER_R);
        ctx.lineTo(X, Y);
    }
    ctx.closePath();
    return s;
}
const inBand = (X, Y) => X > UIL && X < UIR && Y > UIT && Y < UIB; // inside the part of the screen not covered by the bars
let LATE = []; // map labels + my dog's tag, drawn over everything after the depth-sorted pass
let LBL = [];
const hitBox = (a, b, pad = 4) => a.x < b.x + b.w + pad && b.x < a.x + a.w + pad && a.y < b.y + b.h + pad && b.y < a.y + a.h + pad;
function reserveFrame() {
    LBL = [];
    for (const q of ['#hud .cap', '#b-sound', '.side', '#bar', '#zbar', '#b-home', '#coin-park', '#coin-cafe', '#review', '#tip.on', '#toast.on']) {
        const el2 = document.querySelector(q);
        if (!el2 || getComputedStyle(el2).display === 'none')
            continue;
        const r = el2.getBoundingClientRect();
        if (r.width && r.height)
            LBL.push({ x: r.left, y: r.top, w: r.width, h: r.height });
    }
    if (myDog && g.my) {
        const [X, Y] = W2S(myDog.x, myDog.y, .95);
        LBL.push({ x: X - 45, y: Y - 26, w: 90, h: 28 });
    }
    for (const ev of evs) {
        const tg = evTarget(ev);
        if (!tg)
            continue;
        const [X, Y] = W2S(tg[0], tg[1], 1.2);
        LBL.push({ x: X - 60, y: Y - 50, w: 120, h: 70 });
    }
}
function placeBox(cx, cy, w, h) {
    for (const k of [0, -1, 1, -2, 2, -3]) {
        const b = { x: cx - w / 2, y: cy - h / 2 + k * (h + 6), w, h };
        if (b.x < 4 || b.x + b.w > VW - 4 || b.y < 4 || b.y + b.h > VH - 4)
            continue;
        if (!LBL.some(o => hitBox(o, b))) {
            LBL.push(b);
            return b;
        }
    }
    return null;
}
// ---------- cinematic light, painted into the canvas itself. It used to be CSS layers with backdrop blur on top of the canvas,
// and iPhone composited those a frame late while panning/zooming, so the picture looked doubled and shifted
function ellipseGrad(cx, cy, rx, ry, stops, op) {
    ctx.save();
    ctx.globalCompositeOperation = op;
    ctx.translate(cx, cy);
    ctx.scale(1, ry / rx);
    const gr = ctx.createRadialGradient(0, 0, 0, 0, 0, rx);
    for (const [o, c] of stops)
        gr.addColorStop(o, c);
    ctx.fillStyle = gr;
    ctx.fillRect(-cx, -cy * rx / ry, VW, VH * rx / ry);
    ctx.restore();
}
function drawFx() {
    if (document.body.classList.contains('fx-off'))
        return;
    ctx.save();
    ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
    const hz = ctx.createLinearGradient(0, 0, 0, VH);
    hz.addColorStop(0, 'rgba(255,228,186,.32)');
    hz.addColorStop(.22, 'rgba(255,224,178,.144)');
    hz.addColorStop(.5, 'rgba(255,220,170,0)');
    ctx.fillStyle = hz;
    ctx.fillRect(0, 0, VW, VH);
    ellipseGrad(VW * .1, -VH * .1, VW * 1.1 * 1.25, VH * .8 * 1.25, [[0, 'rgba(255,214,140,.5)'], [.4, 'rgba(255,180,100,.175)'], [.72, 'rgba(255,160,90,0)']], 'screen');
    ctx.globalCompositeOperation = 'multiply';
    ctx.fillStyle = 'rgba(255,150,70,.16)';
    ctx.fillRect(0, 0, VW, VH);
    ctx.restore();
    ellipseGrad(VW * .5, VH * .55, VW * 1.3 * .75, VH * 1.0 * .75, [[.55, 'rgba(70,40,15,0)'], [1, 'rgba(70,40,15,.24)']], 'multiply');
    ctx.restore();
}
const POrder = {};
function pieceOrder(k) {
    var _a, _b;
    if (POrder[k])
        return POrder[k];
    const art = AART[k];
    const ys = {};
    for (const f of art.foot)
        if (f[5])
            (ys[_a = f[5]] ?? (ys[_a] = [])).push(f[1]);
    for (const o of art.occ)
        if (o.piece)
            (ys[_b = o.piece] ?? (ys[_b] = [])).push(o.wy);
    const avg = (p) => ys[p]?.length ? ys[p].reduce((a, b) => a + b, 0) / ys[p].length : 0;
    return (POrder[k] = Object.keys(art.pieces).sort((p, q) => avg(q) - avg(p)));
}
// where a piece stands (for dust and the camera)
function pieceAt(k, pc) { const f = AART[k]?.foot.find(q => q[5] === pc); if (f)
    return [f[0], f[1]]; const o = AART[k]?.occ.find(q => q.piece === pc); const a = AREAS.find(q => q.key === k); return o ? [a.c[0], o.wy] : [a.c[0], a.c[1]]; }
function S2Wfoot(o) { const m = /hedge(\d+)/.exec(o.k); if (m) {
    const i = +m[1];
    return [(i % 2 ? 1 : -1) * 1.26, -9.6 - Math.floor(i / 2) * .81];
} return [0, o.wy]; }
const TOD_KEY = 'pawparku.tod';
let tod = (() => { try {
    const v = localStorage.getItem(TOD_KEY);
    return v === 'morning' || v === 'night' ? v : 'golden';
}
catch {
    return 'golden';
} })();
let glowSpr = null;
function glowSprite() {
    if (glowSpr)
        return glowSpr;
    const c = document.createElement('canvas');
    c.width = c.height = 128;
    const x = c.getContext('2d');
    const gr = x.createRadialGradient(64, 64, 0, 64, 64, 64);
    gr.addColorStop(0, 'rgba(255,214,140,.95)');
    gr.addColorStop(.18, 'rgba(255,190,110,.55)');
    gr.addColorStop(.5, 'rgba(255,160,80,.18)');
    gr.addColorStop(1, 'rgba(255,150,70,0)');
    x.fillStyle = gr;
    x.fillRect(0, 0, 128, 128);
    return (glowSpr = c);
}
let noDecor = false, noGrade = false, gradeGold = null;
function gradeWorld(t) {
    if (noGrade)
        return;
    ctx.save();
    ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
    if (tod === 'golden') { // one warm multiply, stronger towards the low sun (top left) and a touch of lilac in the far corner
        if (!gradeGold || gradeGold[1] !== VW || gradeGold[2] !== VH) {
            const gr = ctx.createLinearGradient(0, 0, VW, VH);
            gr.addColorStop(0, 'rgb(255,214,168)');
            gr.addColorStop(.55, 'rgb(255,230,196)');
            gr.addColorStop(1, 'rgb(236,214,226)');
            gradeGold = [gr, VW, VH];
        }
        ctx.globalCompositeOperation = 'multiply';
        ctx.fillStyle = gradeGold[0];
        ctx.fillRect(0, 0, VW, VH);
    }
    else if (tod === 'morning') {
        ctx.globalCompositeOperation = 'multiply';
        ctx.fillStyle = 'rgb(246,252,255)';
        ctx.fillRect(0, 0, VW, VH);
    }
    else {
        ctx.globalCompositeOperation = 'multiply';
        ctx.fillStyle = 'rgb(98,112,172)';
        ctx.fillRect(0, 0, VW, VH);
        if (DECOR) {
            const sp = glowSprite();
            ctx.globalCompositeOperation = 'lighter';
            const fl = 1 + .04 * Math.sin(t / 420);
            DECOR.lights.forEach((L, i) => {
                if (L.item ? !((g.lv[L.item] ?? 0) > 0) : !lampOpen(i))
                    return;
                const [X, Y] = W2S(L.x, L.y, L.z);
                const r = L.r * 72 * cam.s * fl;
                if (X + r < 0 || X - r > VW || Y + r < 0 || Y - r > VH)
                    return;
                ctx.globalAlpha = .9;
                ctx.drawImage(sp, X - r, Y - r, r * 2, r * 2);
                const [GX, GY] = W2S(L.x, L.y, GROUND);
                ctx.globalAlpha = .45;
                ctx.drawImage(sp, GX - r * 1.2, GY - r * .55, r * 2.4, r * 1.1);
            }); // the pool of light on the lawn
            ctx.globalAlpha = 1;
        }
    }
    ctx.restore();
}
function setTod(v) { tod = v; try {
    localStorage.setItem(TOD_KEY, v);
}
catch { /* storage blocked */ } for (const b of document.querySelectorAll('#tod [data-tod]'))
    b.setAttribute('aria-pressed', String(b.dataset.tod === v)); }
function drawAreas() {
    for (const a of AREAS) {
        const locked = g.park < a.lv;
        if (locked) {
            ctx.save();
            ctx.beginPath();
            for (let i = 0; i <= 40; i++) {
                const t = i / 40 * 6.283;
                const [X, Y] = W2S(a.c[0] + Math.cos(t) * a.h[0] * .97, a.c[1] + Math.sin(t) * a.h[1] * .97);
                i ? ctx.lineTo(X, Y) : ctx.moveTo(X, Y);
            }
            ctx.closePath();
            ctx.fillStyle = 'rgba(38,58,34,.42)';
            ctx.fill();
            ctx.setLineDash([8, 7]);
            ctx.strokeStyle = 'rgba(255,252,240,.85)';
            ctx.lineWidth = 2;
            ctx.stroke();
            ctx.restore();
        }
        if (!locked && AART[a.key]) { // built-out areas get their sign at the front rim, drawn over everything (areaSign)
            const [X0, Y0] = W2S(a.c[0] - a.h[0] * .8, a.c[1] + a.h[1] * .8), [X1, Y1] = W2S(a.c[0] + a.h[0] * .8, a.c[1] - a.h[1] * .8);
            hits.push({ kind: 'area', id: a.key, x: X0, y: Y0, w: X1 - X0, h: Y1 - Y0 }); // tap anywhere in the area: its shop list
            const its = areaItems(a.key);
            const nOwn = its.filter(i => g.lv[i.key]).length;
            if (nOwn < its.length && cam.s >= .3)
                LATE.push(() => areaBuildChip(a, nOwn, its.length));
            continue;
        }
        LATE.push(() => areaSign(a, locked, a.c[1]));
    }
}
// a small chip on an open area that still has pieces to buy
function areaBuildChip(a, n, of) {
    const [X0, Y0] = W2S(a.c[0], a.c[1] - a.h[1] * .92);
    if (X0 < -100 || X0 > VW + 100 || Y0 < -40 || Y0 > VH + 40)
        return;
    const label = n ? `🛠 ${a.name} ${n}/${of}` : `🛠 สร้าง${a.name}`;
    ctx.font = '600 12px -apple-system,sans-serif';
    const tw = ctx.measureText(label).width + 20;
    const bx = placeBox(X0, Y0, tw, 26);
    if (!bx)
        return;
    const X = bx.x + tw / 2, Y = bx.y + 13;
    ctx.fillStyle = 'rgba(255,255,255,.93)';
    ctx.beginPath();
    ctx.roundRect(X - tw / 2, Y - 13, tw, 26, 13);
    ctx.fill();
    ctx.fillStyle = '#5A5870';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(label, X, Y + 1);
    hits.push({ kind: 'area', id: a.key, x: X - tw / 2, y: Y - 13, w: tw, h: 26 });
}
function areaSign(a, locked, wy) {
    if (!locked && cam.s >= .3)
        return; // up close the area speaks for itself; its name only shows on the zoomed-out map, never over the snowman or the tables
    const [X0, Y0] = W2S(a.c[0], wy);
    if (X0 < -200 || X0 > VW + 200 || Y0 < -60 || Y0 > VH + 60)
        return;
    const label = locked ? `🔒 ${a.name} · สนาม Lv.${a.lv}` : a.name;
    ctx.font = '600 13px -apple-system,sans-serif';
    const tw = ctx.measureText(label).width + 22;
    const bx = placeBox(X0, Y0, tw, 30);
    if (!bx)
        return;
    const X = bx.x + tw / 2, Y = bx.y + 15;
    ctx.fillStyle = 'rgba(255,255,255,.93)';
    ctx.beginPath();
    ctx.roundRect(X - tw / 2, Y - 15, tw, 30, 15);
    ctx.fill();
    ctx.fillStyle = '#5A5870';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(label, X, Y + 1);
    hits.push(locked ? { kind: 'expand', id: String(a.lv), x: X - tw / 2, y: Y - 15, w: tw, h: 30 } : { kind: 'area', id: a.key, x: X - tw / 2, y: Y - 15, w: tw, h: 30 });
}
// locked slices: drawn once into a base-image-sized canvas (quarter scale), clipped by the lawn mask so trees in front stay bright
let shadeCv = null, shadeFor = -1;
function drawLockShade() {
    const mk = IMG.mask;
    if (!mk?.width)
        return;
    if (shadeFor !== g.park || !shadeCv) {
        shadeFor = g.park;
        const c = shadeCv ?? document.createElement('canvas');
        shadeCv = c;
        c.width = mk.width;
        c.height = mk.height;
        const x = c.getContext('2d');
        x.clearRect(0, 0, c.width, c.height);
        const k = mk.width / 2736;
        const toC = (wx, wy) => { const [bx, by] = B(wx, wy); return [bx * k, by * k]; };
        for (const s of SECTORS) {
            if (s.lv <= g.park)
                continue;
            let a0 = s.a0, a1 = s.a1;
            if (a1 <= a0)
                a1 += 360;
            const N = 36;
            x.beginPath();
            for (let i = 0; i <= N; i++) {
                const a = (a0 + (a1 - a0) * i / N) * Math.PI / 180;
                const [X, Y] = toC(PARK_CENTER.x + Math.cos(a) * (OUTER_R + 1.2), PARK_CENTER.y + Math.sin(a) * (OUTER_R + 1.2));
                i ? x.lineTo(X, Y) : x.moveTo(X, Y);
            }
            for (let i = N; i >= 0; i--) {
                const a = (a0 + (a1 - a0) * i / N) * Math.PI / 180;
                const [X, Y] = toC(PARK_CENTER.x + Math.cos(a) * INNER_R, PARK_CENTER.y + Math.sin(a) * INNER_R);
                x.lineTo(X, Y);
            }
            x.closePath();
            x.fillStyle = 'rgba(38,58,34,.5)';
            x.fill();
            x.setLineDash([3, 3]);
            x.strokeStyle = 'rgba(255,252,240,.8)';
            x.lineWidth = 1;
            x.stroke();
        }
        // keep the paths clear: the gate path into the park and the paths out to the areas stay bright through a locked slice
        x.globalCompositeOperation = 'destination-out';
        x.lineCap = 'round';
        x.lineJoin = 'round';
        x.setLineDash([]);
        x.strokeStyle = '#000';
        const pxm = Math.hypot(...(() => { const a = toC(0, 0), b2 = toC(1, 0); return [b2[0] - a[0], b2[1] - a[1]]; })());
        const line = (pts, w) => { x.lineWidth = w * pxm; x.beginPath(); pts.forEach((p, i) => { const [X, Y] = toC(p[0], p[1]); i ? x.lineTo(X, Y) : x.moveTo(X, Y); }); x.stroke(); };
        line([[0, -20], [0, PARK_CENTER.y - INNER_R + .3]], 2.3);
        for (const pts of Object.values(KING?.paths ?? {}))
            line(pts.slice(0, 6), (KING?.pathW ?? 2.2) * .95);
        x.globalCompositeOperation = 'destination-in';
        x.drawImage(mk, 0, 0);
        x.globalCompositeOperation = 'source-over';
    }
    const [X, Y] = SC(0, 0);
    ctx.drawImage(shadeCv, X, Y, 2736 * cam.s, 3816 * cam.s);
}
function draw(t) {
    unscrollStage();
    hits = [];
    LATE = [];
    reserveFrame();
    ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
    ctx.fillStyle = '#4E7044';
    ctx.fillRect(0, 0, VW, VH);
    if (KING)
        for (let j = 0; j * 1024 < KING.res[1]; j++)
            for (let i = 0; i * 1024 < KING.res[0]; i++) {
                const im = IMG[`K_${j}_${i}`];
                if (!im?.width)
                    continue;
                const [X, Y] = SC(KOFF[0] + i * 1024 * KSC, KOFF[1] + j * 1024 * KSC);
                const w = im.width * KSC * cam.s, h = im.height * KSC * cam.s;
                if (X > VW || Y > VH || X + w < 0 || Y + h < 0)
                    continue;
                ctx.drawImage(im, X, Y, w + .5, h + .5);
            }
    const base = IMG.base;
    if (base?.width) {
        const [X, Y] = SC(0, 0);
        ctx.drawImage(base, X, Y, 2736 * cam.s, 3816 * cam.s);
    }
    for (const a of AREAS) {
        const art = AART[a.key];
        if (!art || g.park < a.lv)
            continue;
        const put = (im, at) => { if (!im?.width)
            return; const [X, Y] = SC(KOFF[0] + at[0] * KSC, KOFF[1] + at[1] * KSC); const w = im.width * KSC * cam.s, h = im.height * KSC * cam.s; if (X > VW || Y > VH || X + w < 0 || Y + h < 0)
            return; ctx.drawImage(im, X, Y, w, h); };
        put(IMG['AG_' + a.key], art.ground);
        for (const pc of pieceOrder(a.key))
            if (own(a.key, pc))
                put(IMG[`AP_${a.key}_${pc}`], art.pieces[pc]);
    }
    drawAreas();
    // locked slices: shaded with a dashed fence and the level that opens them
    drawLockShade();
    const lateSectors = () => {
        for (const s of [...SECTORS].sort((p, q) => p.lv - q.lv)) {
            if (s.lv <= g.park)
                continue;
            let a0 = s.a0, a1 = s.a1;
            if (a1 <= a0)
                a1 += 360;
            const am = (a0 + a1) / 2 * Math.PI / 180, rm = (INNER_R + OUTER_R) / 2;
            let [X, Y] = W2S(PARK_CENTER.x + Math.cos(am) * rm, PARK_CENTER.y + Math.sin(am) * rm);
            const label = s.lv === g.park + 1 ? `🔒 ขยายสนาม Lv.${s.lv}` : `🔒 Lv.${s.lv}`;
            ctx.font = '600 13px -apple-system,sans-serif';
            const tw = ctx.measureText(label).width + 20;
            if (!inBand(X, Y))
                continue; // the slice is off screen: don't pin its label to the edge
            const bx = placeBox(X, Y, tw, 28);
            if (!bx)
                continue;
            X = bx.x + tw / 2;
            Y = bx.y + 14;
            ctx.fillStyle = 'rgba(255,255,255,.92)';
            ctx.beginPath();
            ctx.roundRect(X - tw / 2, Y - 14, tw, 28, 14);
            ctx.fill();
            ctx.fillStyle = '#5A5870';
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';
            ctx.fillText(label, X, Y + 1);
            hits.push({ kind: 'expand', id: String(s.lv), x: X - tw / 2, y: Y - 14, w: tw, h: 28 });
        }
    };
    LATE.unshift(lateSectors);
    const P = placed();
    buildNav();
    P.forEach(p => { if (!p.flat && META.layers[p.layer]?.g)
        drawLayer(p.layer, 'G_'); });
    P.filter(p => p.flat).forEach(p => { if (META.layers[p.layer]?.g)
        drawLayer(p.layer, 'G_'); drawLayer(p.layer); });
    // empty plots for things you can build now
    for (const it of ITEMS) {
        if (it.zone !== 'park' || g.lv[it.key] || (it.needPark ?? 1) > g.park || !PLOT_LAYER[it.key] || it.key === 'toys')
            continue;
        const m = META.layers[PLOT_LAYER[it.key]];
        const [X, Y] = W2S(m.wx, m.wy);
        const r = 16 * Math.max(.7, cam.s * 2.2);
        ctx.save();
        ctx.globalAlpha = .9;
        ctx.setLineDash([5, 5]);
        ctx.strokeStyle = '#fff';
        ctx.lineWidth = 2;
        ctx.fillStyle = 'rgba(255,248,230,.35)';
        ctx.beginPath();
        ctx.ellipse(X, Y, r * 1.3, r * .6, 0, 0, 6.283);
        ctx.fill();
        ctx.stroke();
        ctx.restore();
        ctx.font = `${Math.round(r)}px sans-serif`;
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(it.icon, X, Y - r * .5);
        hits.push({ kind: 'item', id: it.key, x: X - r * 1.3, y: Y - r * 1.4, w: r * 2.6, h: r * 2 });
    }
    if (!g.cafe) {
        const m = META.layers.cart;
        const [X, Y] = W2S(m.wx, m.wy);
        const r = 18 * Math.max(.7, cam.s * 2.2);
        ctx.save();
        ctx.setLineDash([5, 5]);
        ctx.strokeStyle = '#fff';
        ctx.lineWidth = 2;
        ctx.fillStyle = 'rgba(255,248,230,.4)';
        ctx.beginPath();
        ctx.ellipse(X, Y, r * 1.5, r * .7, 0, 0, 6.283);
        ctx.fill();
        ctx.stroke();
        ctx.restore();
        ctx.font = `${Math.round(r)}px sans-serif`;
        ctx.textAlign = 'center';
        ctx.fillText('☕', X, Y - r * .5);
        hits.push({ kind: 'zone', id: 'cafe', x: X - r * 1.5, y: Y - r * 1.5, w: r * 3, h: r * 2.2 });
    }
    // depth-sorted: buildings, dogs, owners (further = larger world y = drawn first)
    const items = [];
    charRects = [];
    for (const p of P)
        if (!p.flat) {
            const m = META.layers[p.layer];
            const can = isCanopy(p.layer);
            items.push({ y: can ? m.wy - .6 : m.wy, f: () => { drawLayer(p.layer, 'L_', can && hidesSomeone(p.layer) ? .45 : 1); const [X, Y] = SC(m.x, m.y); hits.push({ kind: p.key === 'cafe' ? 'zone' : 'item', id: p.key === 'cafe' ? 'cafe' : p.key, x: X, y: Y, w: m.w * cam.s, h: m.h * cam.s }); } });
        }
    for (const a of AREAS) {
        const art = AART[a.key], im = IMG['AO_' + a.key];
        if (!art || !im?.width || g.park < a.lv)
            continue;
        items.push({ y: -1e9, f: () => areaSign(a, false, a.c[1] - a.h[1] * 1.2) });
        for (const o of art.occ)
            if (own(a.key, o.piece))
                items.push({ y: o.wy, f: () => { const [X, Y] = SC(KOFF[0] + o.x * KSC, KOFF[1] + o.y * KSC); ctx.drawImage(im, o.sx, 0, o.w, o.h, X, Y, o.w * KSC * cam.s, o.h * KSC * cam.s); } });
    }
    if (DECOR && !noDecor)
        for (const [k, gp] of Object.entries(DECOR.groups)) {
            if (!decorOn(gp))
                continue;
            const oi = IMG['DO_' + k];
            if (gp.item && gp.pwy !== null) {
                const im = IMG['DP_' + k];
                if (im?.width)
                    items.push({ y: gp.pwy, f: () => { const [X, Y] = SC(gp.patch[0], gp.patch[1]); ctx.drawImage(im, X, Y, gp.patch[2] * cam.s, gp.patch[3] * cam.s); } });
            } // planters over their building
            if (oi?.width)
                for (const o of gp.occ) {
                    if (o.lamp !== undefined ? !lampOpen(o.lamp) : !gp.item && !sectorOpen(...S2Wfoot(o)))
                        continue;
                    items.push({ y: o.wy, f: () => { const [X, Y] = SC(o.x, o.y); ctx.drawImage(oi, o.sx, 0, o.w, o.h, X, Y, o.w * cam.s, o.h * cam.s); } });
                }
        }
    items.push({ y: -1e8, f: () => gradeWorld(t) }); // time of day: the world only, before signs and labels
    if (pitOpen())
        for (const b of balls)
            items.push({ y: b.y, f: () => drawBall(b) });
    for (const d of dogs.values())
        if (!d.hidden)
            items.push({ y: d.y, f: () => {
                    const fighting = d.ev !== undefined && evs.find(e => e.id === d.ev)?.type === 'fight' && evs.find(e => e.id === d.ev)?.ph === 1;
                    const lift = d.pose === 'run' ? Math.abs(Math.sin(d.phase)) * 6 * cam.s : fighting ? Math.abs(Math.sin(t / 55)) * 5 * cam.s : 0;
                    const sea = seaOpen() && !(d.act === 'boat' && d.ph === 3) && inEll(SEA, d.x, d.y, (d.act === 'sea' || d.act === 'boat') ? 1.08 : 1); // anyone in the water swims, even on the way out
                    const swim = d.act === 'swim' && inEll(POOL, d.x, d.y, .98);
                    const inMud = d.act === 'mud' && d.ph === 1 && inEll(MUD, d.x, d.y, 1);
                    const two = Math.floor(t / 380) % 2;
                    let pose = d.pose, fx = { mud: !!d.dirty };
                    if (swim) {
                        pose = frameOf(d.k, two ? 'swimB' : 'swimA', d.pose);
                        const hM = META.chars[d.k].ay / 144;
                        fx = { ...fx, z: WATER_Z - hM * .42, cutZ: WATER_Z };
                    }
                    else if (sea) {
                        pose = frameOf(d.k, two ? 'swimB' : 'swimA', d.pose);
                        const hM = META.chars[d.k].ay / 144;
                        fx = { ...fx, z: SEA_Z - hM * .42, cutZ: SEA_Z };
                    }
                    else if (d.act === 'course' && d.ph === 1 && d.cz) {
                        fx = { ...fx, z: GROUND + d.cz, shadowZ: (COURSE[d.seg ?? 0]?.k === 'aframe' || COURSE[d.seg ?? 0]?.k === 'walk' || COURSE[d.seg ?? 0]?.k === 'seesaw') ? GROUND + d.cz : GROUND };
                    }
                    else if (d.act === 'pit' && inEll(PIT, d.x, d.y, 1.05)) {
                        pose = frameOf(d.k, Math.floor(t / 420) % 2 ? 'swimA' : 'swimB', d.pose);
                        const hM = META.chars[d.k].ay / 144;
                        fx = { ...fx, z: PIT_TOP - hM * .38, cutZ: PIT_TOP };
                    }
                    else if (d.act === 'boat' && d.ph === 3) {
                        pose = 'sleep';
                        fx = { ...fx, z: BOAT.z };
                    }
                    else if (d.act === 'snow' && d.ph === 1) {
                        pose = frameOf(d.k, Math.floor(t / 380) % 2 ? 'rollB' : 'rollA', d.pose);
                    }
                    else if (inMud) {
                        pose = frameOf(d.k, Math.floor(t / 520) % 2 ? 'rollB' : 'rollA', d.pose);
                        fx = { ...fx, z: MUD_Z };
                    }
                    else if (d.pose === 'sniff' && d.toy)
                        pose = frameOf(d.k, two ? 'toyB' : 'toyA', 'sniff');
                    const r = drawChar(d.k, pose, d.x, d.y, d.flip, lift, fx);
                    if (r && d.shine && t < d.shine)
                        sparkle(r, t);
                    if (r) {
                        hits.push({ kind: 'dog', id: d.k, ...r });
                        charRects.push({ ...r, wy: d.y });
                        evRects.set(d.k, r);
                    }
                    if (r && d.vip) {
                        ctx.save();
                        ctx.font = `${Math.max(14, 30 * cam.s)}px sans-serif`;
                        ctx.textAlign = 'center';
                        ctx.fillText('👑', r.x + r.w / 2, r.y + r.h * .18);
                        ctx.restore();
                    }
                } });
    if (myDog)
        items.push({ y: myDog.y, f: () => drawMyDog(t) });
    for (const o of owners.values())
        items.push({ y: o.mode === 'sit' ? o.y - .05 : o.y - .01, f: () => {
                const pose = o.mode === 'sit' ? 'sit' : o.mode === 'run' ? 'run' : o.mode === 'walk' ? (Math.floor(o.phase) % 2 ? 'walkB' : 'walkA') : 'stand';
                const wading = o.act === 'wade' && inEll(POOL, o.x, o.y, .98);
                const cheer = o.act === 'cheer' && o.mode === 'stand';
                const sip = o.act === 'cafe' && !!o.sipAt && o.mode === 'stand';
                const ok = 'own_' + o.k;
                let p2 = pose;
                if (cheer)
                    p2 = frameOf(ok, Math.floor(t / 300) % 2 ? 'cheerB' : 'cheerA', 'stand');
                else if (wading && o.mode === 'stand')
                    p2 = frameOf(ok, 'wade', 'stand');
                else if (sip)
                    p2 = frameOf(ok, (t - (o.sipAt ?? 0)) % 4200 < 1500 ? 'sipA' : 'sipB', 'stand');
                const real = META.chars[ok]?.frames.includes(p2) && p2 !== 'stand';
                const r = drawChar(ok, p2, o.x, o.y, o.flip, cheer && !real ? Math.abs(Math.sin(t / 160)) * 5 * cam.s : 0, wading ? { z: POOL_FLOOR_Z, cutZ: WATER_Z } : o.mode === 'sit' && o.seat?.z ? { z: GROUND + o.seat.z, noShadow: true } : {});
                if (r && cheer && !real)
                    emojiAt('👏', r, t, 0);
                if (r && sip && !real)
                    emojiAt('☕', r, t, 1);
                if (r) {
                    hits.push({ kind: 'owner', id: o.k, ...r });
                    charRects.push({ ...r, wy: o.y });
                }
            } });
    items.sort((a, b) => b.y - a.y).forEach(i => i.f());
    for (const f of LATE)
        f();
    drawRaceSign(t);
    drawEvents(t);
    drawEvPointers(t);
    if (g.lv.lights)
        lights(t);
    if (g.cafe)
        steam(t);
    placeOverlays();
}
function steam(t) {
    const big = S.zoneLevel(g, 'cafe') >= 3;
    const m = META.layers[big ? 'cafe' : 'cart'];
    const [X, Y] = W2S(m.wx, m.wy, big ? 4.2 : 3.1);
    for (let i = 0; i < 3; i++) {
        const k = (t / 1600 + i / 3) % 1;
        ctx.save();
        ctx.globalAlpha = .55 * (1 - k);
        ctx.fillStyle = '#fff';
        ctx.beginPath();
        ctx.arc(X + Math.sin(k * 6 + i) * 6 * cam.s * 2, Y - k * 60 * cam.s, (3 + k * 6) * cam.s * 2, 0, 6.283);
        ctx.fill();
        ctx.restore();
    }
}
function lights(t) {
    for (let i = 0; i < 48; i++) {
        const a = i / 48 * 6.283;
        const [X, Y] = W2S(Math.cos(a) * 8.9, .56 + Math.sin(a) * 8.9, 1.4);
        const on = .55 + .45 * Math.sin(t / 400 + i);
        ctx.save();
        ctx.globalAlpha = on;
        ctx.fillStyle = ['#FFE27A', '#FF9C7A', '#9FE3FF', '#C6F08A'][i % 4];
        ctx.beginPath();
        ctx.arc(X, Y, Math.max(2, 5 * cam.s), 0, 6.283);
        ctx.fill();
        ctx.restore();
    }
}
// ---------- DOM UI
const $ = (s) => document.querySelector(s);
const fmt = (n) => '฿' + Math.floor(n).toLocaleString('en-US');
const rate = (n) => '฿' + (Math.round(n * 10) / 10).toLocaleString('en-US');
function el(html) { const t = document.createElement('template'); t.innerHTML = html.trim(); return t.content.firstElementChild; }
function toast(msg) {
    const t = $('#toast');
    const cb = document.querySelector('#hud .cap')?.getBoundingClientRect();
    if (cb && cb.height)
        t.style.top = (cb.bottom + 8) + 'px'; // always just under the top card, which grows with the helper and newbie rows
    const mod = document.querySelector('#mydog.on .card, #adopt.on .card');
    if (mod) {
        const r = mod.getBoundingClientRect(), st = $('#stage').getBoundingClientRect(); // a window is open: never over its name or buttons — under it if there is room, else at the very bottom
        const pv = document.querySelector('#mydog.on #md-collar, #adopt.on #adopt-img');
        const pr = pv?.getBoundingClientRect();
        t.style.top = (r.bottom + 44 < st.bottom ? r.bottom - st.top + 10 : pr && pr.height ? pr.bottom - st.top - 44 : st.height - 52) + 'px';
    } // no room below: over the bottom of the picture box, clear of the name and every button
    t.textContent = msg;
    t.classList.add('on');
    clearTimeout(t._h);
    t._h = setTimeout(() => t.classList.remove('on'), 2600);
}
function hideToast() { $('#toast').classList.remove('on'); }
function floatAt(text, X, Y) { const f = el(`<div class="float">${text}</div>`); f.style.left = X + 'px'; f.style.top = (Y - 30) + 'px'; $('#stage').appendChild(f); setTimeout(() => f.remove(), 1200); }
const THUMB = {};
function thumb(key, pose = 'stand') {
    const id = key + ':' + pose;
    if (THUMB[id])
        return THUMB[id];
    const m = META.chars[key], im = IMG['S_' + key];
    if (!m || !im?.width)
        return '';
    const i = Math.max(0, m.frames.indexOf(pose));
    const c = document.createElement('canvas');
    c.width = m.fw;
    c.height = m.fh;
    c.getContext('2d').drawImage(im, i * m.fw, 0, m.fw, m.fh, 0, 0, m.fw, m.fh);
    return (THUMB[id] = c.toDataURL());
}
let reviewShow = null, nextReview = performance.now() + 15000;
function coinAt(z) {
    if (z === 'cafe') {
        const big = S.zoneLevel(g, 'cafe') >= 3;
        const m = META.layers[big ? 'cafe' : 'cart'];
        return W2S(m.wx, m.wy, big ? 4.6 : 3.4);
    }
    return W2S(0, -1.2, 1.8);
}
function placeOverlays() {
    for (const z of ['park', 'cafe']) {
        const b = $(`#coin-${z}`);
        const p = Math.floor(g.pending[z]);
        if (p < 1 || (z === 'cafe' && !g.cafe)) {
            b.style.display = 'none';
            continue;
        }
        const [X0, Y0] = coinAt(z);
        if (X0 < -30 || X0 > VW + 30 || Y0 < -30 || Y0 > VH + 60) {
            b.style.display = 'none';
            continue;
        } // its place is off screen: no floating bubble at the edge
        b.style.display = 'flex';
        const hw = (b.offsetWidth || 80) / 2 + 6; // keep the whole bubble on screen and clear of the bars
        const X = Math.max(UIL + hw, Math.min(UIR - hw, X0));
        let Y = Math.max(UIT + (b.offsetHeight || 40) + 6, Math.min(UIB - 6, Y0));
        for (const ev of evs) {
            const p = evWhere(ev);
            if (!p)
                continue;
            const [EX, EY] = W2S(p[0], p[1], 1.1);
            if (Math.abs(EX - X) < hw + 26 && Y > EY - 50 && Y - (b.offsetHeight || 40) < EY + 26)
                Y = EY - 50;
        } // never sit on a job's icon
        b.style.left = X + 'px';
        b.style.top = Y + 'px';
        b.classList.toggle('full', g.pending[z] >= S.zoneRate(g, z) * OFFLINE_CAP_MIN * .999);
        b.querySelector('b').textContent = fmt(p);
    }
    const rv = $('#review');
    const t = performance.now();
    if (reviewShow && t < reviewShow.until && owners.has(reviewShow.k)) {
        const o = owners.get(reviewShow.k);
        const [X, Y0] = W2S(o.x, o.y, 1.6);
        if (!inBand(X, Y0 + 30)) {
            rv.style.display = 'none';
        }
        else {
            const Y = Math.max(UIT + rv.offsetHeight + 8, Y0);
            rv.style.display = 'block';
            const hw = rv.offsetWidth / 2 + 6;
            rv.style.left = Math.max(UIL + hw, Math.min(UIR - hw, X)) + 'px';
            rv.style.top = Y + 'px';
            rv.innerHTML = `${DOGS[reviewShow.k].owner} (เจ้าของ ${DOGS[reviewShow.k].name}): “${reviewShow.text}”`;
        }
    }
    else {
        rv.style.display = 'none';
        if (t > nextReview) {
            const bad = S.reviews(g).filter(r => !r.good && owners.has(r.who));
            if (bad.length) {
                const r = bad[Math.floor(rnd() * bad.length)];
                reviewShow = { k: r.who, text: r.text + ' 😕', until: t + 6000 };
            }
            nextReview = t + 22000;
        }
    }
    if (tipDog) {
        const d = dogs.get(tipDog);
        const tp = $('#tip');
        if (!d) {
            tp.classList.remove('on');
            tipDog = null;
        }
        else {
            const [X, Y] = W2S(d.x, d.y, .9);
            tp.style.left = Math.max(90, Math.min(VW - 90, X)) + 'px';
            tp.style.top = Y + 'px';
        }
    }
}
function updateHud(t) {
    if (mdTab === 'race' && $('#mydog').classList.contains('on') && t - mdTick > 1000) {
        mdTick = t;
        const h = raceTabHtml();
        if ($('#md-tab-race').innerHTML !== h)
            $('#md-tab-race').innerHTML = h;
    }
    $('#money').textContent = fmt(g.money);
    helperHud(t);
    nbHud();
    $('#rate').textContent = `+${rate(S.totalRate(g))}/นาที`;
    $('#sat').textContent = String(S.satisfaction(g));
    $('#count').textContent = String([...dogs.values()].filter(a => a.mode !== 'leave').length);
    const dailyReady = g.daily.ids.some(id => !g.daily.claimed.includes(id) && S.dailyDone(g, id));
    $('#dot-todo').style.display = dailyReady || S.openTodos(g).some(td => S.todoDoneNow(g, td.id)) ? 'block' : 'none';
    $('#dot-story').style.display = S.storyReady(g, now()) ? 'block' : 'none';
    if (Math.floor(t / 500) !== Math.floor((t - 16) / 500)) {
        measureUI();
        S.refreshDaily(g, now());
        zoneBar();
        if (sheetKind)
            refreshSheet(true);
    }
}
let lastZb = '';
function setZb(h) { if (h !== lastZb) {
    lastZb = h;
    $('#zbar').innerHTML = h;
} }
function zoneBar() {
    if (!g.cafe) {
        const short = CAFE_BUILD - g.money;
        setZb(`<div class="th"><span class="emo">☕</span></div><div class="mid"><b>คาเฟ่เจ้าของ</b>สร้างแล้วได้ <em>+${rate(S.itemIncome(S.item('brew'), 1))}/นาที</em></div><button class="btn" data-act="build" ${short > 0 ? 'disabled' : ''}>${short > 0 ? `ขาด<small>${fmt(short)}</small>` : `สร้าง<small>${fmt(CAFE_BUILD)}</small>`}</button>`);
        return;
    }
    // suggest the cheapest next step: an item or the park expansion
    const cands = ITEMS.filter(i => { const e = S.canUpgrade(g, i.key); return !e || e.startsWith('เงินไม่พอ'); }).map(i => ({ k: i.key, c: S.itemCost(i, g.lv[i.key]), i }));
    const exp = g.park < PARK_MAX ? S.parkCost(g) : Infinity;
    const best = cands.sort((a, b) => a.c - b.c)[0];
    if (exp <= (best?.c ?? Infinity) * 1.6 || !best) {
        if (exp === Infinity) {
            setZb(`<div class="th"><span class="emo">🌳</span></div><div class="mid"><b>สนาม Lv.${g.park} · ใหญ่สุดแล้ว</b>รายได้ <em>+${rate(S.totalRate(g))}/นาที</em></div><button class="btn g" data-act="zone:park">ดูของ</button>`);
            return;
        }
        const ok = g.money >= exp;
        setZb(`<div class="th"><span class="emo">🌳</span></div><div class="mid"><b>ขยายสนามเป็น Lv.${g.park + 1}</b>${PARK_UNLOCK[g.park + 1].split(' · ').slice(0, 2).join(' · ')}</div><button class="btn" data-act="expand" ${ok ? '' : 'data-dim="1"'}>ขยาย<small>${fmt(exp)}</small></button>`);
        return;
    }
    const ok = g.money >= best.c;
    const z = best.i.zone;
    setZb(`<div class="th" data-act="zone:${z}"><span class="emo">${best.i.icon}</span></div><div class="mid" data-act="zone:${z}"><b>${best.i.name} ${g.lv[best.k] ? `Lv.${g.lv[best.k] + 1}` : 'ใหม่'}</b>+${rate(S.itemIncome(best.i, g.lv[best.k] + 1) - S.itemIncome(best.i, g.lv[best.k]))}/นาที · ${ZONES[z].name}</div><button class="btn" data-act="up:${best.k}" ${ok ? '' : 'data-dim="1"'}>${g.lv[best.k] ? 'อัป' : 'ซื้อ'}<small>${fmt(best.c)}</small></button>`);
}
// ---------- sheets
let sheetKind = null;
function openSheet(kind) { sheetKind = kind; refreshSheet(); $('#sheet').classList.add('on'); $('#scrim').classList.add('on'); }
function closeSheet() { sheetKind = null; $('#sheet').classList.remove('on'); $('#scrim').classList.remove('on'); }
let lastHtml = '';
function refreshSheet(soft = false) {
    if (!sheetKind)
        return;
    let h = '';
    if (sheetKind.startsWith('zone:'))
        h = zoneSheet(sheetKind.slice(5));
    else if (sheetKind.startsWith('area:'))
        h = areaSheet(sheetKind.slice(5));
    else if (sheetKind === 'zones')
        h = zonesSheet();
    else if (sheetKind === 'todo')
        h = todoSheet();
    else if (sheetKind === 'newbie')
        h = S.nbActive(g) ? newbieSheet() : todoSheet();
    else if (sheetKind === 'dogs')
        h = dogsSheet();
    else if (sheetKind === 'expand')
        h = expandSheet();
    if (soft && h === lastHtml)
        return;
    lastHtml = h;
    $('#sheet-body').innerHTML = h;
}
function lvBar(L, max) { return `<span class="lv">${Array.from({ length: max }, (_, i) => `<i class="${i < L ? 'f' : ''}"></i>`).join('')}</span>`; }
function expandCard() {
    if (g.park >= PARK_MAX)
        return `<div class="it"><div class="ic">🌳</div><div class="t"><b>สนาม Lv.${g.park} · ใหญ่สุดแล้ว</b>ปลดล็อกครบทุกลานแล้ว</div></div>`;
    const c = S.parkCost(g);
    const ok = g.money >= c;
    return `<div class="it hi"><div class="ic">🌳</div><div class="t"><b>ขยายสนาม Lv.${g.park} → Lv.${g.park + 1}</b>${PARK_UNLOCK[g.park + 1]}<br><span class="muted">รายได้สนาม +฿10/นาที · รับหมาได้ ${Math.min(10, S.capacity(g) + 1)} ตัว</span></div><button class="btn ${ok ? 'p' : 'dim'}" data-act="expand">${fmt(c)}</button></div>`;
}
function itemRow(it) {
    const L = g.lv[it.key];
    const err = S.canUpgrade(g, it.key);
    const c = L < it.max ? S.itemCost(it, L) : 0;
    const gain = L < it.max ? S.itemIncome(it, L + 1) - S.itemIncome(it, L) : 0;
    const satGain = L < it.max ? it.sat[L] ?? 0 : 0;
    const locked = !!err && err.startsWith('ปลดล็อก');
    const desc = locked ? err : L >= it.max ? 'เลเวลสูงสุดแล้ว' : `${L ? `Lv.${L} → Lv.${L + 1}` : 'ยังไม่มี'} · <em>+${rate(gain)}/นาที</em>${satGain ? ` · ความพอใจ +${satGain}` : ''}`;
    const btn = locked ? `<button class="btn g" disabled>🔒</button>` : L >= it.max ? `<button class="btn g" disabled>MAX</button>` : `<button class="btn ${err ? 'dim' : 'p'}" data-act="up:${it.key}">${fmt(c)}</button>`;
    return `<div class="it ${locked ? 'lock' : ''}" id="row-${it.key}"><div class="ic">${it.icon}</div><div class="t"><b>${it.name}</b>${desc}${it.note && !locked ? `<br><span class="muted">${it.note}</span>` : ''}<br>${lvBar(L, it.max)}</div>${btn}</div>`;
}
function zoneSheet(z) {
    if (z === 'cafe' && !g.cafe) {
        const short = CAFE_BUILD - g.money;
        return `<h3>คาเฟ่เจ้าของ</h3><div class="sub">เจ้าของแวะซื้อกาแฟระหว่างพาหมาเดินเล่น</div><div class="tot"><span>สร้างแล้วได้</span><b>+${rate(S.itemIncome(S.item('brew'), 1))}/นาที</b></div><button class="btn p wide" data-act="build" ${short > 0 ? 'disabled' : ''}>${short > 0 ? `ขาดอีก ${fmt(short)}` : `สร้างคาเฟ่ ${fmt(CAFE_BUILD)}`}</button>`;
    }
    const items = S.zoneItems(z).filter(i => !i.area).sort((a, b) => (a.needPark ?? 1) - (b.needPark ?? 1));
    const open = items.filter(i => (i.needPark ?? 1) <= g.park), later = items.filter(i => (i.needPark ?? 1) > g.park);
    return `<h3>${ZONES[z].name}${z === 'park' ? ` · Lv.${g.park}` : ` · Lv.${S.zoneLevel(g, z)}`}</h3><div class="sub">${z === 'park' ? `รับหมาได้ ${S.capacity(g)} ตัว · ` : ''}รายได้ต่อนาทีเพิ่มทันทีที่ซื้อ</div><div class="tot"><span>รายได้โซนนี้ตอนนี้</span><b>+${rate(S.zoneRate(g, z))}/นาที</b></div>${z === 'park' ? expandCard() : ''}${open.map(itemRow).join('')}${later.length ? `<div class="sub" style="margin-top:12px">เปิดเมื่อขยายสนาม</div>${later.map(itemRow).join('')}` : ''}`;
}
function areaSheet(k) {
    const a = AREAS.find(q => q.key === k);
    const its = areaItems(k);
    const inc = its.reduce((t, i) => t + S.itemIncome(i, g.lv[i.key]), 0);
    if (g.park < a.lv)
        return `<h3>${a.name}</h3><div class="sub">เปิดเมื่อสนาม Lv.${a.lv}</div>${its.map(itemRow).join('')}`;
    return `<h3>${a.name}</h3><div class="sub">ซื้อทีละชิ้น ของแต่ละชิ้นเพิ่มรายได้และอัปได้ถึง Lv.3 · มีแล้ว ${its.filter(i => g.lv[i.key]).length}/${its.length}</div><div class="tot"><span>รายได้จากลานนี้</span><b>+${rate(inc)}/นาที</b></div>${its.map(itemRow).join('')}`;
}
function expandSheet() { return `<h3>ขยายสนาม</h3><div class="sub">แต่ละเลเวลเปิดลานใหม่ ของเล่นใหม่ และหมาใหม่มาเที่ยว</div>${expandCard()}${Array.from({ length: PARK_MAX - 1 }, (_, i) => i + 2).filter(l => l > g.park + 1).map(l => `<div class="it lock"><div class="ic">🔒</div><div class="t"><b>สนาม Lv.${l}</b>${PARK_UNLOCK[l]}</div></div>`).join('')}`; }
function zonesSheet() {
    const row = (z) => `<div class="it tap" data-act="zone:${z}"><div class="ic">${ZONES[z].icon}</div><div class="t"><b>${ZONES[z].name}${z === 'cafe' && !g.cafe ? '' : ` · Lv.${z === 'park' ? g.park : S.zoneLevel(g, z)}`}</b>${z === 'cafe' && !g.cafe ? `สร้าง ${fmt(CAFE_BUILD)}` : `<em>+${rate(S.zoneRate(g, z))}/นาที</em>`}</div><span class="chev">›</span></div>`;
    const bld = ITEMS.filter(i => i.building).map(i => `<div class="it ${g.lv[i.key] ? 'tap' : 'lock'}" data-act="zone:park"><div class="ic">${i.icon}</div><div class="t"><b>${i.name}${g.lv[i.key] ? ` · Lv.${g.lv[i.key]}` : ''}</b>${g.lv[i.key] ? `<em>+${rate(S.itemIncome(i, g.lv[i.key]))}/นาที</em>` : (i.needPark ?? 1) > g.park ? `เปิดเมื่อสนาม Lv.${i.needPark}` : `สร้างได้แล้ว · ${fmt(S.itemCost(i, 0))}`}</div><span class="chev">${g.lv[i.key] ? '›' : (i.needPark ?? 1) > g.park ? '🔒' : '›'}</span></div>`).join('');
    const ar = AREAS.map(a => {
        const its = areaItems(a.key);
        const open = g.park >= a.lv;
        const n = its.filter(i => g.lv[i.key]).length;
        const inc = its.reduce((t, i) => t + S.itemIncome(i, g.lv[i.key]), 0);
        return `<div class="it ${open ? 'tap' : 'lock'}" data-act="area:${a.key}"><div class="ic">${its[0]?.icon ?? '🌳'}</div><div class="t"><b>${a.name}${open ? ` · ${n}/${its.length} ชิ้น` : ''}</b>${open ? (n ? `<em>+${rate(inc)}/นาที</em>` : 'ยังไม่ได้สร้าง · แตะเพื่อดูรายการ') : `เปิดเมื่อสนาม Lv.${a.lv}`}</div><span class="chev">${open ? '›' : '🔒'}</span></div>`;
    }).join('');
    return `<h3>โซนในสวน</h3><div class="sub">รายได้รวม +${rate(S.totalRate(g))}/นาที · โบนัสความพอใจ +${S.bonusPct(g)}%</div>${row('park')}${row('cafe')}${bld}<div class="sub" style="margin-top:12px">ลานรอบสวน</div>${ar}`;
}
function todoSheet() {
    const daily = g.daily.ids.map(id => {
        const d = DAILY.find(x => x.id === id);
        const pr = Math.min(d.goal, S.dailyProgress(g, id));
        const got = g.daily.claimed.includes(id);
        const done = S.dailyDone(g, id);
        return `<div class="it"><div class="ic">${d.icon}</div><div class="t"><b>${d.text}</b>${pr}/${d.goal} · รางวัล ${fmt(S.dailyReward(g, d.mins))}</div>${got ? `<button class="btn g" disabled>✓</button>` : done ? `<button class="btn ok" data-act="daily:${id}">รับ</button>` : `<button class="btn g" disabled>${Math.round(pr / d.goal * 100)}%</button>`}</div>`;
    }).join('');
    const allGot = g.daily.ids.every(id => g.daily.claimed.includes(id));
    const bonus = `<div class="it"><div class="ic">🎁</div><div class="t"><b>ครบ 3 ข้อวันนี้</b>รางวัล ${fmt(S.dailyReward(g, 30))} · ความพอใจ +2</div>${g.daily.bonus ? `<button class="btn g" disabled>✓</button>` : `<button class="btn ${allGot ? 'ok' : 'g'}" data-act="dbonus" ${allGot ? '' : 'disabled'}>รับ</button>`}</div>`;
    const td = S.openTodos(g).map(t => {
        const done = S.todoDoneNow(g, t.id);
        const pr = S.todoProgress(g, t.id);
        return `<div class="it"><div class="ic">${t.icon}</div><div class="t"><b>${t.text}</b>${pr ? `${pr} · ` : ''}รางวัล ${fmt(t.reward)}</div>${done ? `<button class="btn ok" data-act="claim:${t.id}">รับ</button>` : `<button class="btn g" data-act="go:${t.id}">ไปเลย</button>`}</div>`;
    }).join('') || `<div class="empty">ทำ To-do ครบแล้ว</div>`;
    const sat = S.satisfaction(g);
    const rv = S.reviews(g).map(r => `<div class="rv ${r.fix ? 'tap' : ''}" ${r.fix ? `data-act="fix:${r.fix}"` : ''}><span class="f">${r.good ? '😊' : '😕'}</span><div><b>${DOGS[r.who].owner} · เจ้าของ ${DOGS[r.who].name}</b>${r.text}${r.fix ? ` · <span class="link">แตะเพื่อแก้</span>` : ''}</div></div>`).join('');
    return `<h3>ภารกิจวันนี้</h3><div class="sub">เปลี่ยนใหม่ทุกวันตอนเที่ยงคืน</div>${daily}${bonus}
    <h3 style="margin-top:14px">To-do</h3><div class="sub">ทำครบได้เงินรางวัล · ${g.todoDone.length}/${TODOS.length}</div>${td}
    <h3 style="margin-top:14px">ความพอใจของสวน</h3><div class="gauge"><i style="width:${sat}%"></i></div><div class="sub">${sat}/100 · ${S.bonusPct(g) ? `ได้โบนัสรายได้ +${S.bonusPct(g)}%` : 'เกิน 56 จะเริ่มได้โบนัสรายได้'}</div>${rv}`;
}
function dogsSheet() {
    const av = S.dogsAvailable(g);
    const mine = g.my ? `<div class="it mine"><div class="ic dogic"><img src="${frameURL(g.my.k, g.my.tint)}"></div><div class="t"><b>${esc(g.my.name)} <span class="muted">· หมาของฉัน</span></b>${DOGS[g.my.k].breed} · ${TINTS[g.my.tint].n} · ผู้ช่วย Lv.${g.my.lv}</div><button class="btn g" data-act="my-edit">แก้ไข</button></div>` : '';
    return `<h3>หมาในสวน</h3><div class="sub">มาแล้ว ${av.length}/${DOG_ORDER.length} ตัว · ขยายสนามแล้วหมาใหม่จะมาเที่ยว</div>` + mine + Object.keys(DOGS).map(k => {
        const d = DOGS[k];
        const open = av.includes(k);
        const here = dogs.has(k);
        return `<div class="it ${open ? '' : 'lock'}"><div class="ic dogic"><img src="${thumb(k)}" style="${open ? '' : 'filter:brightness(0) opacity(.35)'}"></div><div class="t"><b>${open ? d.name : '???'} <span class="muted">· ${d.breed}</span></b>${open ? `ชอบ${d.likes} · เจ้าของ ${d.owner} · มาแล้ว ${g.visits[k] ?? 0} ครั้ง${g.wins?.[k] ? ` · 🏆 ${g.wins[k]}` : ''}${here ? ' · <em>อยู่ในสวน</em>' : ''}` : `มาเที่ยวเมื่อสนาม Lv.${d.minPark}`}</div></div>`;
    }).join('');
}
function openStory() {
    const s = S.currentStory(g);
    if (!s) {
        toast('อ่านเรื่องราวครบทุกเรื่องแล้ว');
        return;
    }
    if (!S.storyReady(g, now())) {
        if (g.park < s.minPark)
            toast(`เรื่องต่อไปมาเมื่อสนาม Lv.${s.minPark}`);
        else
            toast(`ตอนต่อไปมาในอีก ${Math.max(1, Math.ceil((g.story.readyAt - now()) / 60000))} นาที`);
        return;
    }
    const ep = s.eps[g.story.ep];
    const last = g.story.ep === s.eps.length - 1;
    $('#story').innerHTML = `<div class="pic"><span class="tag">${s.title} · ตอนที่ ${g.story.ep + 1}/${s.eps.length}</span><img src="${thumb(s.dog, last ? 'run' : 'sniff')}"></div><p>${ep.text}</p>${ep.choices.map((c, i) => { const err = c.needItem && !g.cafe ? 'ต้องมีคาเฟ่ก่อน' : null; return `<button class="ch ${err ? 'lock' : ''}" data-act="choose:${i}" ${err ? 'disabled' : ''}>${c.icon} ${c.text}<small>${c.buy && g.lv[c.buy] < 1 ? `ใช้ ${fmt(S.itemCost(S.item(c.buy), 0))} · ` : ''}${c.note}</small></button>`; }).join('')}${last ? '' : `<div class="sub" style="text-align:center;margin:6px 0 0">จบเรื่องได้ ${fmt(s.reward)}</div>`}<button class="x" data-act="story-close">×</button>`;
    $('#storywrap').classList.add('on');
}
// ---------- actions
function act(a) {
    if (a === 'my-edit') {
        closeSheet();
        openMyDog();
        return;
    }
    let err = null;
    const t = now();
    if (a === 'build') {
        err = S.buildCafe(g, t);
        if (!err) {
            sfxUpgrade();
            toast('สร้างรถเข็นคาเฟ่แล้ว · เจ้าของแวะซื้อกาแฟ');
            const m = META.layers.cart;
            dust(m.wx, m.wy);
        }
    }
    else if (a === 'expand') {
        if (sheetKind !== 'expand' && sheetKind !== 'zone:park' && S.canExpand(g))
            return openSheet('expand');
        err = S.expand(g, t);
        if (!err) {
            sfxUpgrade();
            toast(`สนาม Lv.${g.park} · ${PARK_UNLOCK[g.park].split(' · ')[0]} เปิดแล้ว`);
            const s = SECTORS.find(q => q.lv === g.park);
            if (s) {
                let a1 = s.a1;
                if (a1 <= s.a0)
                    a1 += 360;
                const am = (s.a0 + a1) / 2 * Math.PI / 180;
                focusWorld(Math.cos(am) * 12, .56 + Math.sin(am) * 12);
                dust(Math.cos(am) * 12, .56 + Math.sin(am) * 12);
            }
            const ar = AREAS.find(q => q.lv === g.park);
            if (ar) {
                focusWorld(ar.c[0], ar.c[1]);
                dust(ar.c[0], ar.c[1]);
                toast(`${ar.name} เปิดแล้ว · หมาเดินไปเที่ยวได้`);
            }
        }
    }
    else if (a.startsWith('zone:')) {
        zoneSel = a.slice(5);
        return openSheet(a);
    }
    else if (a.startsWith('area:')) {
        const ar = AREAS.find(q => q.key === a.slice(5));
        if (ar && g.park >= ar.lv && sheetKind === 'zones')
            focusWorld(ar.c[0], ar.c[1]);
        return openSheet(a);
    }
    else if (a.startsWith('up:')) {
        const k = a.slice(3);
        err = S.upgrade(g, k, t);
        if (!err) {
            sfxUpgrade();
            const it = S.item(k);
            toast(`${it.name} Lv.${g.lv[k]} · รายได้ +${rate(S.totalRate(g))}/นาที`);
            const p = placed().find(q => q.key === k);
            if (p) {
                const m = META.layers[p.layer];
                dust(m.wx, m.wy);
            }
            if (it.area && it.piece) {
                const [x, y] = pieceAt(it.area, it.piece);
                if (g.lv[k] === 1)
                    focusWorld(x, y);
                dust(x, y);
            }
        }
    }
    else if (a.startsWith('nb:')) {
        const id = a.slice(3);
        err = S.nbClaim(g, id);
        if (!err) {
            sfxCoin();
            toast(`รับรางวัล ${fmt(NEWBIE.find(x => x.id === id).reward)}`);
        }
    }
    else if (a === 'nbbonus') {
        err = S.nbBonus(g);
        if (!err) {
            sfxCoin();
            toast(`🎉 จบภารกิจมือใหม่! รับ ${fmt(NEWBIE_BONUS)}`);
            closeSheet();
        }
    }
    else if (a.startsWith('claim:')) {
        const id = a.slice(6);
        err = S.claimTodo(g, id);
        if (!err) {
            sfxCoin();
            toast(`รับรางวัล ${fmt(TODOS.find(x => x.id === id).reward)}`);
        }
    }
    else if (a.startsWith('daily:')) {
        const id = a.slice(6);
        const before = g.money;
        err = S.claimDaily(g, id, t);
        if (!err) {
            sfxCoin();
            toast(`รับรางวัล ${fmt(g.money - before)}`);
        }
    }
    else if (a === 'dbonus') {
        const before = g.money;
        err = S.claimDailyBonus(g);
        if (!err) {
            sfxUpgrade();
            toast(`ครบภารกิจวันนี้ · ได้ ${fmt(g.money - before)}`);
        }
    }
    else if (a.startsWith('go:')) {
        const id = a.slice(3);
        if (id === 'collect') {
            closeSheet();
            toast('แตะเหรียญที่ลอยอยู่เหนือสนาม');
            return;
        }
        if (id.startsWith('park'))
            return openSheet('expand');
        if (['cafe', 'brew2', 'cafe4'].includes(id))
            return openSheet('zone:cafe');
        return openSheet('zone:park');
    }
    else if (a.startsWith('fix:')) {
        const k = a.slice(4);
        if (k === 'cafe') {
            closeSheet();
            const m = META.layers.cart;
            focusWorld(m.wx, m.wy);
            return openSheet('zone:cafe');
        }
        closeSheet();
        const m = META.layers[PLOT_LAYER[k] ?? 'water'];
        if (m)
            focusWorld(m.wx, m.wy);
        openSheet('zone:park');
        setTimeout(() => document.getElementById('row-' + k)?.scrollIntoView({ block: 'center' }), 60);
        return;
    }
    else if (a.startsWith('choose:')) {
        const s = S.currentStory(g);
        const lastEp = g.story.ep === s.eps.length - 1;
        err = S.choose(g, +a.slice(7), t);
        if (!err) {
            $('#storywrap').classList.remove('on');
            toast(lastEp ? `จบ${s.title} · ได้ ${fmt(s.reward)}` : 'ตอนต่อไปจะมาเร็วๆ นี้');
        }
    }
    else if (a === 'story-close') {
        $('#storywrap').classList.remove('on');
        return;
    }
    if (err)
        toast(err);
    save();
    zoneBar();
    refreshSheet();
}
function dust(x, y) { const [X, Y] = W2S(x, y); for (let i = 0; i < 12; i++) {
    const d = el('<i class="dust"></i>');
    d.style.left = X + (Math.random() - .5) * 110 + 'px';
    d.style.top = Y - Math.random() * 70 + 'px';
    $('#stage').appendChild(d);
    setTimeout(() => d.remove(), 900);
} }
// ---------- input
const ptrs = new Map();
let moved = 0, pinch0 = 0, s0 = 1;
cv.addEventListener('pointerdown', e => { cv.setPointerCapture(e.pointerId); ptrs.set(e.pointerId, { x: e.offsetX, y: e.offsetY }); if (ptrs.size === 1) {
    moved = 0;
    const h = [...hits].reverse().find(h => h.kind === 'lost' && e.offsetX >= h.x && e.offsetX <= h.x + h.w && e.offsetY >= h.y && e.offsetY <= h.y + h.h);
    dragEv = h ? +h.id : null;
} if (ptrs.size === 2) {
    const [a, b] = [...ptrs.values()];
    pinch0 = Math.hypot(a.x - b.x, a.y - b.y);
    s0 = cam.s;
} });
cv.addEventListener('pointermove', e => {
    const p = ptrs.get(e.pointerId);
    if (!p)
        return;
    const dx = e.offsetX - p.x, dy = e.offsetY - p.y;
    p.x = e.offsetX;
    p.y = e.offsetY;
    if (ptrs.size === 1 && dragEv !== null) {
        moved += Math.abs(dx) + Math.abs(dy);
        dragMove(e.offsetX, e.offsetY);
    }
    else if (ptrs.size === 1) {
        moved += Math.abs(dx) + Math.abs(dy);
        cam.x -= dx / cam.s;
        cam.y -= dy / cam.s;
        clampCam();
    }
    else if (ptrs.size === 2) {
        const [a, b] = [...ptrs.values()];
        cam.s = s0 * Math.hypot(a.x - b.x, a.y - b.y) / pinch0;
        moved = 99;
        clampCam();
    }
});
cv.addEventListener('pointerup', e => { const was = ptrs.size; ptrs.delete(e.pointerId); if (dragEv !== null) {
    if (moved >= 8) {
        dragEnd();
        return;
    }
    dragEv = null;
} if (was === 1 && moved < 8)
    tap(e.offsetX, e.offsetY); });
cv.addEventListener('pointercancel', e => { ptrs.delete(e.pointerId); if (dragEv !== null)
    dragEnd(); });
cv.addEventListener('wheel', e => { e.preventDefault(); const f = e.deltaY > 0 ? .9 : 1.11; const bx = cam.x + (e.offsetX - VW / 2) / cam.s, by = cam.y + (e.offsetY - VH / 2) / cam.s; cam.s *= f; cam.x = bx - (e.offsetX - VW / 2) / cam.s; cam.y = by - (e.offsetY - VH / 2) / cam.s; clampCam(); }, { passive: false });
let tipDog = null;
function tap(x, y) {
    $('#tip').classList.remove('on');
    tipDog = null;
    const hit = [...hits].reverse().find(h => x >= h.x && x <= h.x + h.w && y >= h.y && y <= h.y + h.h);
    if (!hit)
        return;
    if (hit.kind === 'evgo') {
        const ev = evs.find(e => e.id === +hit.id);
        if (ev)
            goToEv(ev);
        return;
    }
    if (hit.kind === 'ev') {
        evTap(+hit.id);
        return;
    }
    if (hit.kind === 'lost') {
        toast('ลากน้องไปหาเจ้าของที่มี ❓ เหนือหัว');
        return;
    }
    if (hit.kind === 'me' && g.my) {
        openMyDog();
        return;
    }
    if (hit.kind === 'dog') {
        const d = dogs.get(hit.id);
        const p = DOGS[d.k];
        const act = d.mode === 'run' ? '🏃 วิ่งเล่น' : d.pose === 'sleep' ? '💤 พักผ่อน' : d.pose === 'sniff' ? '👃 ดมกลิ่น' : d.mode === 'leave' ? '👋 กำลังกลับบ้าน' : '🐾 เดินเล่น';
        $('#tip').innerHTML = `<b>${p.name}</b> · ${p.breed}<br>${act}<br><span class="need">ชอบ${p.likes} · มาแล้ว ${g.visits[d.k] ?? 0} ครั้ง</span>`;
        $('#tip').classList.add('on');
        tipDog = d.k;
        S.track(g, 'd_play');
    }
    else if (hit.kind === 'owner') {
        const k = hit.id;
        const r = S.reviews(g).find(r => r.who === k);
        const o = owners.get(k);
        const say = r ? r.text + (r.good ? ' 😊' : ' 😕') : o.mode === 'sit' ? 'นั่งพักสบายๆ ดูหมาเล่น 😊' : o.act === 'cafe' ? 'ขอกาแฟเย็นแก้วนึง ☕' : `${DOGS[k].name} สนุกมากเลย 😊`;
        reviewShow = { k, text: say, until: performance.now() + 5000 };
    }
    else if (hit.kind === 'zone') {
        zoneSel = hit.id;
        openSheet('zone:' + hit.id);
    }
    else if (hit.kind === 'area')
        openSheet('area:' + hit.id);
    else if (hit.kind === 'item') {
        openSheet('zone:park');
        setTimeout(() => document.getElementById('row-' + hit.id)?.scrollIntoView({ block: 'center' }), 60);
    }
    else if (hit.kind === 'expand')
        openSheet('expand');
}
function collectCoin(z) { S.accrue(g, now()); const c = S.collect(g, z); if (c) {
    sfxCoin();
    const r = $(`#coin-${z}`).getBoundingClientRect(), s = $('#stage').getBoundingClientRect();
    floatAt('+' + fmt(c), r.left - s.left + r.width / 2, r.top - s.top);
    save();
} }
// ---------- icons (soft 3D, drawn once)
const ICONS = {};
function icon(kind) {
    if (ICONS[kind])
        return ICONS[kind];
    const c = document.createElement('canvas');
    c.width = c.height = 128;
    const x = c.getContext('2d');
    const blob = (X, Y, rx, ry, c1, c2) => { const gr = x.createRadialGradient(X - rx * .35, Y - ry * .45, 2, X, Y, Math.max(rx, ry) * 1.1); gr.addColorStop(0, c1); gr.addColorStop(1, c2); x.fillStyle = gr; x.beginPath(); x.ellipse(X, Y, rx, ry, 0, 0, 6.283); x.fill(); };
    const hl = (X, Y, rx, ry) => { x.save(); x.globalAlpha = .55; x.fillStyle = '#fff'; x.beginPath(); x.ellipse(X, Y, rx, ry, -.5, 0, 6.283); x.fill(); x.restore(); };
    if (kind === 'coin') {
        blob(64, 64, 46, 46, '#FFE9A6', '#D99A2B');
        blob(64, 64, 34, 34, '#F3C45A', '#E8AE3E');
        x.fillStyle = '#C9862A';
        x.font = 'bold 46px sans-serif';
        x.textAlign = 'center';
        x.textBaseline = 'middle';
        x.fillText('฿', 64, 66);
        hl(48, 42, 12, 7);
    }
    if (kind === 'home') {
        blob(64, 64, 46, 46, '#FFFFFF', '#E3E1EC');
        x.strokeStyle = '#7A80D2';
        x.lineWidth = 9;
        x.lineCap = 'round';
        x.lineJoin = 'round';
        x.beginPath();
        x.moveTo(40, 66);
        x.lineTo(64, 44);
        x.lineTo(88, 66);
        x.moveTo(48, 60);
        x.lineTo(48, 84);
        x.lineTo(80, 84);
        x.lineTo(80, 60);
        x.stroke();
    }
    return (ICONS[kind] = c.toDataURL());
}
function hydrateIcons(root) { root.querySelectorAll('img[data-ic]').forEach(i => { i.src = icon(i.dataset.ic); }); }
// ---------- wire up
document.addEventListener('click', e => { const t = e.target.closest('[data-act]'); if (t && !t.disabled)
    act(t.dataset.act); });
$('#coin-park').onclick = () => collectCoin('park');
$('#coin-cafe').onclick = () => collectCoin('cafe');
$('#b-zone').onclick = () => openSheet('zones');
$('#b-dogs').onclick = () => openSheet('dogs');
$('#b-todo').onclick = () => openSheet('todo');
$('#b-deco').onclick = () => { zoneSel = 'park'; openSheet('zone:park'); };
$('#s-todo').onclick = () => openSheet('todo');
$('#nb').onclick = (e) => { e.stopPropagation(); openSheet('newbie'); };
$('#s-story').onclick = () => openStory();
$('#s-review').onclick = () => openSheet('todo');
const LAND = () => VW > VH;
const parkFit = () => Math.max(VW / 2736, VH / 3816) * 1.02;
const homeS = () => DESK() ? parkFit() * 1.05 : LAND() ? Math.max(parkFit(), Math.min(.42, VH / 1400)) : .42;
$('#b-home').onclick = () => { if (cam.s > sMin() * 1.3)
    cam.s = sMin();
else
    cam.s = homeS(); focusWorld(0, -1); };
$('#scrim').onclick = closeSheet;
$('#sheet-close').onclick = closeSheet;
// any change of window size (rotate, fold/unfold, Split View): resize and redraw in the same tick so the canvas never shows blank
// iPhone Duo keeps a system column (clock, battery) beside the app: the screen is wider than the window by ~84 pt
function sideColumn() {
    const sw = Math.max(screen.width, screen.height), sh = Math.min(screen.width, screen.height);
    const full = window.innerWidth > window.innerHeight ? sw : sh;
    document.body.classList.toggle('sidecol', full - window.innerWidth > 40 && full - window.innerWidth < 140);
}
let rsTimer = 0, wasLand = null, UIL = 84, UIR = 9999, UIT = 120, UIB = 9999;
// free horizontal band for canvas labels, between the left buttons (sound, or the rail in landscape) and the right column
function measureUI() {
    const r = (q) => document.querySelector(q).getBoundingClientRect();
    const bar = r('#bar'), snd = r('#b-sound'), side = r('.side'), td = r('#tod');
    UIL = Math.max(snd.right, td.right, bar.height > bar.width ? bar.right : 0);
    UIR = side.width ? side.left : VW;
    UIT = r('#hud .cap').bottom;
    UIB = Math.min(r('#zbar').top, bar.height > bar.width ? VH : bar.top);
}
function onResize() {
    const w = cv.clientWidth, h = cv.clientHeight;
    if (!w || !h || (w === VW && h === VH && Math.min(2, window.devicePixelRatio || 1) === DPR))
        return;
    document.body.classList.add('rs');
    clearTimeout(rsTimer);
    rsTimer = window.setTimeout(() => document.body.classList.remove('rs'), 350);
    sideColumn();
    resize();
    const land = LAND();
    if (wasLand !== null && land !== wasLand && META)
        cam.s = homeS();
    wasLand = land;
    clampCam();
    measureUI();
    if (META) {
        draw(performance.now());
        placeOverlays();
    }
}
window.addEventListener('resize', onResize);
window.addEventListener('orientationchange', onResize);
// iOS can leave the page scrolled (after the keyboard for the dog's name, or pulling down the system panels): snap back
const unscroll = () => { if ((window.scrollX || window.scrollY) && document.activeElement?.tagName !== 'INPUT')
    window.scrollTo(0, 0); };
window.addEventListener('scroll', unscroll, { passive: true });
// the stage itself must never scroll either: a closed sheet sits just below the screen, and iOS may scroll the stage to show it
// (that is what pushed the whole game up and left a green band at the bottom)
function unscrollStage() { const st = document.getElementById('stage'); if (st && (st.scrollTop || st.scrollLeft)) {
    st.scrollTop = 0;
    st.scrollLeft = 0;
} }
document.addEventListener('scroll', unscrollStage, { capture: true, passive: true });
window.visualViewport?.addEventListener('scroll', unscroll);
document.addEventListener('focusout', () => setTimeout(() => { window.scrollTo(0, 0); onResize(); }, 60));
document.addEventListener('visibilitychange', () => { if (!document.hidden) {
    window.scrollTo(0, 0);
    onResize();
} });
window.visualViewport?.addEventListener('resize', onResize);
if ('ResizeObserver' in window)
    new ResizeObserver(onResize).observe(cv);
document.addEventListener('keydown', e => {
    if (e.key === 'Escape') {
        closeSheet();
        $('#storywrap').classList.remove('on');
        return;
    }
    if (e.target.tagName === 'INPUT')
        return;
    const step = 60 / cam.s;
    if (e.key === 'ArrowLeft' || e.key === 'a')
        cam.x -= step;
    else if (e.key === 'ArrowRight' || e.key === 'd')
        cam.x += step;
    else if (e.key === 'ArrowUp' || e.key === 'w')
        cam.y -= step;
    else if (e.key === 'ArrowDown' || e.key === 's')
        cam.y += step;
    else if (e.key === '+' || e.key === '=')
        cam.s *= 1.12;
    else if (e.key === '-')
        cam.s /= 1.12;
    else if (e.key === '1')
        openSheet('zones');
    else if (e.key === '2')
        openSheet('dogs');
    else if (e.key === '3')
        openSheet('todo');
    else if (e.key === '4')
        openSheet('zone:park');
    else if (e.key === ' ') {
        collectCoin('park');
        collectCoin('cafe');
        e.preventDefault();
    }
    else
        return;
    clampCam();
});
document.addEventListener('visibilitychange', () => { S.accrue(g, now()); save(); });
setInterval(save, 5000);
resize();
hydrateIcons(document);
loadAll().then(() => {
    cam.s = homeS();
    focusWorld(0, -1);
    wasLand = LAND();
    measureUI();
    sideColumn();
    document.body.classList.add('ready');
    zoneBar();
    if (awayAdded >= 1)
        toast(`ระหว่างที่ไม่อยู่ เหรียญสะสม ${fmt(awayAdded)} รอให้เก็บ`);
    buildNav();
    for (let i = 0; i < Math.min(3, S.capacity(g)); i++) {
        const k = S.nextVisitor(g, [...dogs.keys()]);
        if (k)
            arrive(k, false, true);
    }
    bindAdopt();
    bindMyDog();
    requestAnimationFrame(t => { lastT = t; frame(t); });
});
// test hook: run the walkers for a while without drawing, and report anyone inside an object or a locked area, or stuck in place
function simCheck(sec) {
    buildNav();
    let t = performance.now();
    const inObj = new Map(), still = new Map();
    let maxIn = 0, whereIn = '', maxStill = 0, worst = '', locked = 0;
    for (let i = 0; i < sec * 30; i++) {
        t += 33.3;
        manageVisitors(t);
        raceTick(t);
        trialTick(t);
        evTick(t);
        moveAll(1 / 30, t);
        myStep(t, 1 / 30);
        for (const a of [...dogs.values(), ...owners.values()]) {
            const id = (a.pose ? 'dog:' : 'own:') + a.k;
            const c = cellOf(a.x, a.y);
            if (c >= 0 && navCell[c] === -1 && !(Math.abs(a.x) < 1.1 && a.y < 0))
                locked++;
            const wrong = c >= 0 && navCell[c] > 0 && navLayers[navCell[c]] !== a.pass && !a.hidden && a.mode !== 'sit';
            if (wrong) {
                const s0 = inObj.get(id) ?? t;
                inObj.set(id, s0);
                if (t - s0 > maxIn) {
                    maxIn = t - s0;
                    whereIn = `${id} ${a.act ?? a.mode} in ${navLayers[navCell[c]]}`;
                }
            }
            else
                inObj.delete(id);
            const trying = (a.mode === 'walk' || a.mode === 'run' || a.mode === 'leave') && !(a.wait > 0) && Math.hypot(a.tx - a.x, a.ty - a.y) > .3;
            const s0 = still.get(id);
            if (!trying || !s0 || Math.hypot(a.x - s0[0], a.y - s0[1]) > .2)
                still.set(id, [a.x, a.y, t]);
            else if (t - s0[2] > maxStill) {
                maxStill = t - s0[2];
                worst = `${id} ${a.act ?? a.mode} @${a.x.toFixed(1)},${a.y.toFixed(1)} → ${a.tx.toFixed(1)},${a.ty.toFixed(1)} wp${(a.wp ?? []).length} pass ${a.pass} cell ${navCell[cellOf(a.x, a.y)]} mode ${a.mode} until ${((a.until ?? 0) - t) | 0} dog ${(() => { const d = dogs.get(a.k); return d ? d.mode + '/' + d.act + '@' + d.x.toFixed(2) + ',' + d.y.toFixed(2) + '→' + d.tx.toFixed(1) + ',' + d.ty.toFixed(1) + ' wp' + (d.wp ?? []).length + ' w' + d.wait.toFixed(1) + ' p' + d.pass + ' h' + d.hidden : '-'; })()} seat ${a.seat?.taken}`;
            }
        }
    }
    return { lockedSamples: locked, maxInObjectSec: +(maxIn / 1000).toFixed(1), whereIn, maxStuckSec: +(maxStill / 1000).toFixed(1), worst, agents: dogs.size + owners.size };
}
window.__game = { set noGrade(v) { noGrade = v; }, get noGrade() { return noGrade; }, set noDecor(v) { noDecor = v; }, get noDecor() { return noDecor; }, prof: (n) => { const t0 = performance.now(); for (let i = 0; i < n; i++)
        draw(performance.now()); return (performance.now() - t0) / n; }, startComp, get trial() { return trial; }, set mdTab(v) { mdTab = v; }, mdRender, focus: focusWorld, openSheet, refreshCourse, get COURSE() { return COURSE; }, frameURL, hitsNow: () => hits, w2s: (x, y) => W2S(x, y), evTick, evs, get myDog() { return myDog; }, evTap, set nextEv(v) { nextEv = v; }, dragTest: (k, x, y) => { const ev = evs.find(e => e.a === k); if (!ev)
        return; dragEv = ev.id; const d = dogs.get(ev.a); d.x = x; d.y = y; dragEnd(); }, raceTick, SEATS, get race() { return race; }, set nextRace(v) { nextRace = v; }, walkable, simCheck, manageVisitors, moveAll, arrive, findPath, buildNav, cellOf, get navCell() { return navCell; }, get g() { return g; }, S, act, collectCoin, get dogs() { return dogs; }, get owners() { return owners; }, get cam() { return cam; }, get LBL() { return LBL; }, beach: (n) => { let i = 0; for (const d of dogs.values()) {
        if (i >= n || d.ev)
            continue;
        d.x = -30 + (i % 3);
        d.y = -5 - (i % 2);
        d.wp = [];
        d.act = i === 0 && !boatBy ? 'boat' : 'sea';
        if (d.act === 'boat')
            boatBy = d.k;
        d.ph = 0;
        goTo(d, ...edgeNear(SEA, d.x, d.y, 1.25));
        d.mode = 'walk';
        const o = owners.get(d.k);
        if (o) {
            o.x = d.x + .6;
            o.y = d.y;
            o.wp = [];
        }
        i++;
    } return i; }, get boatBy() { return boatBy; }, course: () => { const d = [...dogs.values()].find(q => !q.ev && !q.act); if (!d)
        return null; courseBy = d.k; d.act = 'course'; d.ph = 0; d.x = -37.5; d.y = 21.6; d.wp = []; goTo(d, COURSE[0].a[0], COURSE[0].a[1]); d.mode = 'walk'; return d.k; }, get courseBy() { return courseBy; }, courseCheck: () => { const bad = []; COURSE.forEach((sg, i) => { for (let k = 0; k <= 10; k++) {
        const t = k / 10;
        const x = sg.a[0] + (sg.b[0] - sg.a[0]) * t, y = sg.a[1] + (sg.b[1] - sg.a[1]) * t;
        if (!walkable(x, y))
            bad.push(i + ':' + x.toFixed(1) + ',' + y.toFixed(1));
    } }); return bad; }, ballStep, get balls() { return balls; }, pit: (n) => { let i = 0; for (const d of dogs.values()) {
        if (i >= n || d.ev)
            continue;
        d.x = 3 + i;
        d.y = 32.5;
        d.wp = [];
        d.act = 'pit';
        d.ph = 0;
        goTo(d, ...edgeNear(PIT, d.x, d.y, 1.45));
        d.mode = 'walk';
        const o = owners.get(d.k);
        if (o) {
            o.x = d.x + .6;
            o.y = d.y - .5;
            o.wp = [];
        }
        i++;
    } return i; }, agil: (n) => { let i = 0; for (const d of dogs.values()) {
        if (i >= n || d.ev)
            continue;
        const sp = AG_SPOTS[i % AG_SPOTS.length];
        d.x = sp[0];
        d.y = sp[1] - 1.5;
        d.wp = [];
        d.around = sp;
        d.loops = 5;
        d.mode = 'run';
        goTo(d, sp[0] + 1, sp[1] - 1.5);
        const o = owners.get(d.k);
        if (o) {
            o.x = d.x + .8;
            o.y = d.y - .6;
            o.wp = [];
        }
        i++;
    } return i; }, get audio() { return Object.keys(bufs); } };
if ('serviceWorker' in navigator)
    navigator.serviceWorker.register('sw.js').then(r => r.update()).catch(() => { });
// ---------- sound: only a soft coin, nature ambience, and an occasional quiet bark (all from files)
const SOUND_KEY = 'pawparku.sound';
let soundOn = readLocal(SOUND_KEY) !== 'off';
let actx = null, master = null;
const bufs = {};
async function loadBuf(name) { try {
    const r = await fetch(`audio/${name}.mp3`);
    if (!r.ok)
        return;
    bufs[name] = await actx.decodeAudioData(await r.arrayBuffer());
}
catch { /* file not there yet */ } }
function startAudio() {
    if (actx) {
        if (actx.state === 'suspended' && soundOn)
            actx.resume();
        return;
    }
    const AC = window.AudioContext || window.webkitAudioContext;
    if (!AC)
        return;
    actx = new AC();
    master = actx.createGain();
    master.gain.value = soundOn ? 1 : 0;
    master.connect(actx.destination);
    Promise.all(['forest', 'coin', 'bark'].map(loadBuf)).then(() => { if (bufs.forest)
        playAmbient(); scheduleBark(); });
}
function playAmbient() { const s = actx.createBufferSource(); s.buffer = bufs.forest; s.loop = true; const g = actx.createGain(); g.gain.value = .2; s.connect(g).connect(master); s.start(); }
function playBuf(name, vol, rate = 1) { if (!actx || !master || !soundOn || !bufs[name])
    return; const s = actx.createBufferSource(); s.buffer = bufs[name]; s.playbackRate.value = rate; const g = actx.createGain(); g.gain.value = vol; s.connect(g).connect(master); s.start(); }
function sfxCoin() { playBuf('coin', .3, .95 + Math.random() * .1); }
function sfxUpgrade() { sfxCoin(); }
function scheduleBark() { setTimeout(() => { if (dogs.size && !document.hidden)
    playBuf('bark', .12, .9 + Math.random() * .35); scheduleBark(); }, 35000 + Math.random() * 55000); }
function setSound(on) { soundOn = on; writeLocal(SOUND_KEY, on ? 'on' : 'off'); if (master && actx)
    master.gain.setTargetAtTime(on ? 1 : 0, actx.currentTime, .1); if (on)
    startAudio(); $('#b-sound').textContent = on ? '🔊' : '🔇'; }
window.addEventListener('pointerdown', () => { if (soundOn)
    startAudio(); }, { capture: true });
document.addEventListener('visibilitychange', () => { if (!actx)
    return; if (document.hidden)
    actx.suspend();
else if (soundOn)
    actx.resume(); });
$('#b-sound').onclick = () => setSound(!soundOn);
$('#tod').addEventListener('click', e => {
    let b = e.target.closest('[data-tod]');
    const all = [...document.querySelectorAll('#tod [data-tod]')];
    if (b && all.some(q => getComputedStyle(q).display === 'none'))
        b = all[(all.indexOf(b) + 1) % all.length]; // compact (short landscape): one button that cycles
    if (b) {
        setTod(b.dataset.tod);
        toast(b.getAttribute('aria-label') === 'เช้า' ? '🌤️ แสงยามเช้า' : b.getAttribute('aria-label') === 'เย็น' ? '🌇 แสงยามเย็น' : '🌙 กลางคืน โคมไฟเปิดแล้ว');
    }
});
setTod(tod);
$('#b-sound').textContent = soundOn ? '🔊' : '🔇';
