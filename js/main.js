// Paw Parku — rendering + UI (idle version)
import { CAFE_BUILD, DOGS, LOCKED_ZONES, OFFLINE_CAP_MIN, RUBY_STORY, SAVE_KEY, STORY_REWARD, TODOS, ZONES } from './data.js';
import * as S from './sim.js';
// ---------- assets
const POSES = ['walk1', 'walk2', 'run', 'sniff', 'sleep'];
const IMG = {};
const names = ['map', 'tree', 'bush', 'bench', 'cart', 'kiosk', 'gateL', 'gateR'];
Object.keys(DOGS).forEach(k => POSES.forEach(p => names.push(`${k}_${p}`)));
const OWNER = { rocky: 3, ruby: 0, mochi: 4, latte: 6, bento: 13, nam: 11 };
Object.values(OWNER).forEach(i => { names.push(`own${i}_a`, `own${i}_b`, `own${i}_s`); });
function loadAll() { return Promise.all(names.map(n => new Promise(res => { const i = new Image(); i.onload = () => res(); i.onerror = () => res(); i.src = `img/${n}.${n === 'map' ? 'jpg' : 'png'}`; IMG[n] = i; }))); }
// ---------- state
const now = () => Date.now();
let g = S.deserialize(localStorage.getItem(SAVE_KEY)) ?? S.newGame(now());
const awayAdded = S.accrue(g, now());
function save() { try {
    localStorage.setItem(SAVE_KEY, S.serialize(g));
}
catch { /* storage blocked */ } }
let zoneSel = 'park';
// ---------- camera / world
const M = 48, DOGK = 1.7, HUMK = 1.1;
const parkM = () => 12 + 2 * (g.lv.lawn || 1); // park width in metres grows with the lawn: Lv1 14 m … Lv5 22 m
const DESK = () => VW >= 900;
const cv = document.getElementById('world');
const ctx = cv.getContext('2d');
let VW = 0, VH = 0, DPR = 1;
const cam = { u: .52, v: .56, zoom: .98 };
const WW = () => parkM() * M * cam.zoom, WH = () => WW() * .86;
const ox = () => VW / 2 - WW() * cam.u, oy = () => VH * .5 - WH() * cam.v;
const P = (u, v) => [ox() + WW() * u, oy() + WH() * v];
const D = (v) => .82 + .18 * Math.max(0, Math.min(1, v));
const px = () => M * cam.zoom;
function resize() { DPR = Math.min(2, window.devicePixelRatio || 1); VW = cv.clientWidth; VH = cv.clientHeight; cv.width = Math.round(VW * DPR); cv.height = Math.round(VH * DPR); cache = null; }
function E(X, Y, rx, ry, c, a = 1, x = ctx) { x.save(); x.globalAlpha = a; x.beginPath(); x.ellipse(X, Y, Math.max(.1, rx), Math.max(.1, ry), 0, 0, 6.283); x.fillStyle = c; x.fill(); x.restore(); }
function R(s) { return () => (s = s * 16807 % 2147483647) / 2147483647; }
// ---------- background: forest floor, path out of the forest, the lawn, and a packed tree ring. Drawn once per zoom.
const U0 = -.6, U1 = 1.6, V0 = -.55, V1 = 1.85;
let cache = null;
function tree(x, X, Y, s, pine, shade) {
    const cols = shade < .33 ? ['#2E5A40', '#3E7050', '#5E9460'] : shade < .66 ? ['#35603F', '#4A7C4C', '#6E9E5C'] : ['#2A5038', '#386446', '#557F52'];
    E(X + s * .25, Y + 1, s * .75, s * .28, '#1E3424', .35, x);
    if (pine) {
        x.fillStyle = '#6B4A32';
        x.fillRect(X - s * .08, Y - s * .5, s * .16, s * .5);
        for (let k = 0; k < 3; k++) {
            const w = s * (1 - k * .22), yb = Y - s * .35 - k * s * .55;
            x.beginPath();
            x.moveTo(X - w, yb);
            x.quadraticCurveTo(X, yb + s * .18, X + w, yb);
            x.lineTo(X, yb - s * .95);
            x.closePath();
            x.fillStyle = cols[0];
            x.fill();
            x.strokeStyle = 'rgba(20,40,28,.45)';
            x.lineWidth = 1.2;
            x.stroke();
            x.beginPath();
            x.moveTo(X - w * .15, yb - s * .1);
            x.lineTo(X, yb - s * .9);
            x.lineTo(X - w * .65, yb - s * .02);
            x.closePath();
            x.fillStyle = cols[2];
            x.globalAlpha = .55;
            x.fill();
            x.globalAlpha = 1;
        }
    }
    else {
        x.fillStyle = '#6B4A32';
        x.fillRect(X - s * .09, Y - s * .6, s * .18, s * .6);
        const bl = [[0, -1.25, .75], [-.55, -1.0, .55], [.55, -1.0, .55], [-.25, -1.65, .55], [.3, -1.6, .5]];
        bl.forEach(b => E(X + b[0] * s, Y + b[1] * s, b[2] * s, b[2] * s * .9, cols[0], 1, x));
        bl.forEach(b => { x.beginPath(); x.ellipse(X + b[0] * s, Y + b[1] * s, b[2] * s, b[2] * s * .9, 0, 0, 6.283); x.strokeStyle = 'rgba(20,40,28,.35)'; x.lineWidth = 1.1; x.stroke(); });
        bl.forEach(b => E(X + (b[0] - .12) * s, Y + (b[1] - .15) * s, b[2] * s * .62, b[2] * s * .48, cols[1], 1, x));
        bl.slice(3).forEach(b => E(X + (b[0] - .18) * s, Y + (b[1] - .25) * s, b[2] * s * .35, b[2] * s * .25, cols[2], .8, x));
    }
}
function buildCache() {
    const pm = parkM(), z = cam.zoom, ww = pm * M * z, wh = ww * .86;
    const W = ww * (U1 - U0), H = wh * (V1 - V0);
    const k = Math.min(DPR, 2600 / Math.max(W, H) * 1.2, 2);
    const c = document.createElement('canvas');
    c.width = Math.round(W * k);
    c.height = Math.round(H * k);
    const x = c.getContext('2d');
    x.scale(k, k);
    const Q = (u, v) => [(u - U0) * ww, (v - V0) * wh];
    const gr = x.createLinearGradient(0, 0, 0, H);
    gr.addColorStop(0, '#4E7044');
    gr.addColorStop(1, '#5C8048');
    x.fillStyle = gr;
    x.fillRect(0, 0, W, H);
    const r = R(11);
    for (let i = 0; i < 700; i++)
        E(r() * W, r() * H, (8 + r() * 24) * z, (4 + r() * 9) * z, r() < .5 ? '#6A8E50' : '#43633C', .35, x);
    const [gx, gy] = Q(.5, .99);
    x.lineCap = 'round';
    x.strokeStyle = '#C9A47A';
    x.lineWidth = 40 * z;
    x.beginPath();
    x.moveTo(gx, gy - 10);
    x.quadraticCurveTo(gx + 20 * z, gy + 120 * z, gx - 40 * z, H);
    x.stroke();
    x.strokeStyle = '#E2C59C';
    x.lineWidth = 32 * z;
    x.stroke();
    const [cx, cy] = Q(.5, .5), rx = ww * .485, ry = wh * .485;
    E(cx, cy + 5, rx + 8, ry + 8, '#36522F', .45, x);
    x.save();
    x.beginPath();
    x.ellipse(cx, cy, rx, ry, 0, 0, 6.283);
    x.clip();
    const m = IMG.map;
    if (m && m.width) {
        const s = .03 * m.width;
        const [mx, my] = Q(0, 0);
        x.drawImage(m, s, s, m.width - 2 * s, m.height - 2 * s, mx, my, ww, wh);
    }
    const lg = x.createLinearGradient(cx - rx, cy - ry, cx + rx, cy + ry);
    lg.addColorStop(0, 'rgba(255,244,200,.22)');
    lg.addColorStop(1, 'rgba(40,70,50,.14)');
    x.fillStyle = lg;
    x.fillRect(cx - rx, cy - ry, rx * 2, ry * 2);
    x.restore();
    const rt = R(77);
    const trees = [];
    const su = .055 * 16 / pm, sv = .05 * 16 / pm;
    for (let v = V0 + .1; v < V1; v += sv)
        for (let u = U0; u < U1; u += su) {
            const uu = u + (rt() - .5) * su * .7, vv = v + (rt() - .5) * sv * .6;
            const pine = rt() < .45, size = (pine ? 20 : 24) + rt() * 12, shade = rt();
            const du = (uu - .5) / (.5 + .5 / pm), dv = (vv - .5) / (.5 + .5 / pm);
            if (du * du + dv * dv < 1)
                continue;
            if (Math.abs(uu - .5 + .05 * (vv - 1)) < 1.2 / pm && vv > .95)
                continue;
            trees.push([uu, vv, size, pine, shade]);
        }
    trees.sort((a, b) => a[1] - b[1]).forEach(t => { const [X, Y] = Q(t[0], t[1]); tree(x, X, Y, t[2] * z * D(Math.min(1, t[1])), t[3], t[4]); });
    cache = { c, zoom: z, pm };
}
let zoomIdle = 0;
let hits = [];
function sprite(n, u, v, heightPx, flip = false, sh = .3, lift = 0, hit) {
    const im = IMG[n];
    if (!im || !im.width)
        return;
    const [X, Y] = P(u, v);
    const h = heightPx, w = h * im.width / im.height;
    if (X + w < -40 || X - w > VW + 40 || Y < -60 || Y - h > VH + 60)
        return;
    E(X, Y - 1, w * .4, Math.max(2, w * .08), '#2E4A28', sh);
    ctx.save();
    ctx.translate(X, Y - lift);
    if (flip)
        ctx.scale(-1, 1);
    ctx.drawImage(im, -w / 2, -h, w, h);
    ctx.restore();
    if (hit)
        hits.push({ ...hit, x: X - w / 2, y: Y - h - lift, w, h: h + 6 });
}
const H = (m, v) => m * px() * D(v);
function dogSprite(k, pose, u, v, flip, lift = 0, id) {
    const ref = IMG[`${k}_walk1`], im = IMG[`${k}_${pose}`];
    if (!ref || !im || !ref.height)
        return;
    sprite(`${k}_${pose}`, u, v, im.height * (DOGS[k].heightM * px() * D(v) * DOGK / ref.height), flip, .3, lift, id ? { kind: 'dog', id } : undefined);
}
const dogs = new Map();
const people = new Map();
const CTR = { u: .5, v: .47 };
let rs = 7;
const rnd = () => (rs = rs * 16807 % 2147483647) / 2147483647;
function inLawn(u, v) { const du = (u - CTR.u) / .4, dv = (v - CTR.v) / .42; return du * du + dv * dv <= 1; }
function pickTarget(a) {
    const st = DOGS[a.k].style;
    if (st === 'ball') {
        a.mode = 'run';
        a.tu = a.tu > .5 ? .36 : .64;
        a.tv = .4 + rnd() * .14;
        return;
    }
    if (st === 'quiet') {
        a.mode = 'walk';
        a.tu = .22 + rnd() * .04;
        a.tv = .3 + rnd() * .04;
        return;
    }
    if (st === 'edge') {
        const ang = rnd() * 6.283;
        a.mode = 'walk';
        a.tu = CTR.u + Math.cos(ang) * .36;
        a.tv = CTR.v + Math.sin(ang) * .38;
        return;
    }
    for (let i = 0; i < 20; i++) {
        const u = .25 + rnd() * .5, v = .3 + rnd() * .45;
        if (inLawn(u, v)) {
            a.tu = u;
            a.tv = v;
            break;
        }
    }
    a.mode = 'walk';
}
function ownerSpot() {
    const spots = [[.3, .86], [.24, .82], [.42, .9], [.6, .9]];
    if (g.cafe)
        spots.push([.62, .82], [.66, .78]);
    if (g.lv.bench)
        spots.push([.79, .6], [.27, .84]);
    const s = spots[Math.floor(rnd() * spots.length)];
    return [s[0] + (rnd() - .5) * .03, s[1] + (rnd() - .5) * .02];
}
function arrive(k, count = true) {
    dogs.set(k, { id: k, k, u: .5, v: 1.02, tu: .5, tv: .88, pose: 'walk1', flip: false, wait: 0, mode: 'walk', gone: false, phase: rnd() * 6, since: performance.now() });
    const [su, sv] = ownerSpot();
    people.set(k, { k, u: .53, v: 1.04, tu: su, tv: sv, flip: false, phase: rnd() * 6, mode: 'walk', gone: false });
    if (count) {
        S.visit(g, k);
        save();
    }
}
function leave(k) { const a = dogs.get(k), p = people.get(k); if (a) {
    a.mode = 'leave';
    a.tu = .5;
    a.tv = 1.08;
    a.wait = 0;
} if (p) {
    p.mode = 'walk';
    p.tu = .53;
    p.tv = 1.1;
} }
let nextChange = performance.now() + 4000;
function manageVisitors(t) {
    const present = [...dogs.values()].filter(a => a.mode !== 'leave').map(a => a.k);
    if (present.length < S.capacity(g) && t > nextChange - 3000) {
        const k = S.nextVisitor(g, [...dogs.keys()]);
        if (k) {
            arrive(k);
            nextChange = t + 6000 + rnd() * 6000;
        }
        return;
    }
    if (t > nextChange && present.length) {
        const old = present.map(k => dogs.get(k)).filter(a => t - a.since > 25000);
        if (old.length)
            leave(old[Math.floor(rnd() * old.length)].k);
        nextChange = t + 20000 + rnd() * 20000;
    }
}
function moveAll(dt) {
    for (const a of dogs.values()) {
        a.phase += dt * 6;
        if (a.wait > 0) {
            a.wait -= dt;
            continue;
        }
        const sp = a.mode === 'run' ? .12 : a.mode === 'leave' ? .07 : .045;
        const du = a.tu - a.u, dv = a.tv - a.v, dist = Math.hypot(du, dv);
        if (dist < .006) {
            if (a.mode === 'leave') {
                a.gone = true;
                continue;
            }
            const st = DOGS[a.k].style;
            if (st === 'quiet') {
                a.pose = 'sleep';
                a.wait = 8 + rnd() * 6;
            }
            else if (st === 'edge') {
                a.pose = 'sniff';
                a.wait = 2 + rnd() * 2;
            }
            else if (st === 'ball')
                a.wait = .2;
            else {
                const r = rnd();
                a.pose = r < .3 ? 'sniff' : r < .45 ? 'sleep' : 'walk1';
                a.wait = r < .45 ? 3 + rnd() * 3 : .5;
            }
            pickTarget(a);
            continue;
        }
        const step = Math.min(dist, sp * dt);
        a.u += du / dist * step;
        a.v += dv / dist * step * 1.15;
        a.flip = du < 0;
        a.pose = a.mode === 'run' ? 'run' : (Math.floor(a.phase) % 2 ? 'walk2' : 'walk1');
    }
    for (const p of people.values()) {
        p.phase += dt * 5;
        const du = p.tu - p.u, dv = p.tv - p.v, dist = Math.hypot(du, dv);
        if (dist < .005) {
            if (p.tv > 1.05)
                p.gone = true;
            p.mode = 'stand';
            const d = dogs.get(p.k);
            if (d)
                p.flip = d.u < p.u;
            continue;
        }
        p.mode = 'walk';
        const step = Math.min(dist, .05 * dt);
        p.u += du / dist * step;
        p.v += dv / dist * step * 1.15;
        p.flip = du < 0;
    }
    for (const [k, a] of dogs)
        if (a.gone)
            dogs.delete(k);
    for (const [k, p] of people)
        if (p.gone && !dogs.has(k))
            people.delete(k);
}
// ---------- draw
let lastT = performance.now(), lastAccrue = 0;
function frame(t) {
    const dt = Math.min(.1, (t - lastT) / 1000);
    lastT = t;
    if (t - lastAccrue > 250) {
        S.accrue(g, now());
        lastAccrue = t;
    }
    manageVisitors(t);
    moveAll(dt);
    draw(t);
    updateHud(t);
    requestAnimationFrame(frame);
}
function draw(t) {
    hits = [];
    ctx.setTransform(DPR, 0, 0, DPR, 0, 0);
    if (!cache || cache.pm !== parkM() || (Math.abs(cache.zoom - cam.zoom) > .02 && !ptrs.size && t - zoomIdle > 150))
        buildCache();
    const c = cache;
    const s = cam.zoom / c.zoom;
    const [bx, by] = P(U0, V0);
    ctx.fillStyle = '#4E7044';
    ctx.fillRect(0, 0, VW, VH);
    ctx.drawImage(c.c, bx, by, (U1 - U0) * c.pm * M * c.zoom * s, (V1 - V0) * c.pm * M * c.zoom * .86 * s);
    const items = [];
    const add = (v, f) => items.push({ v, f });
    add(.99, () => { sprite('gateL', .465, .985, H(1.7, .985)); sprite('gateR', .535, .985, H(1.7, .985)); });
    add(.62, () => sprite('tree', .17, .62, H(4.5, .62), false, .25));
    if (g.lv.bench) {
        add(.84, () => sprite('bench', .27, .84, H(.9, .84)));
        if (g.lv.bench > 1)
            add(.6, () => sprite('bench', .79, .6, H(.9, .6), true));
    }
    if (g.lv.quiet) {
        add(.3, () => sprite('bush', .16, .3, H(1.4, .3)));
        if (g.lv.quiet > 1)
            add(.24, () => sprite('bush', .27, .24, H(1.2, .24), true));
    }
    if (g.lv.water)
        add(.7, () => waterBowl(.36, .7));
    if (g.lv.shade)
        add(.42, () => umbrella(.74, .42));
    if (g.lv.shade > 1)
        add(.66, () => umbrella(.3, .66));
    add(.86, () => {
        if (!g.cafe) {
            plot(.71, .86);
            return;
        }
        const lv = S.zoneLevel(g, 'cafe');
        const big = lv >= 3;
        sprite(big ? 'kiosk' : 'cart', .71, .86, H(big ? 3.6 : 2.2, .86), !big, .35, 0, { kind: 'zone', id: 'cafe' });
        const [X, Y] = P(.69, .86), hh = H(big ? 3.6 : 2.2, .86);
        for (let i = 0; i < 3; i++) {
            const k = ((t / 1400 + i / 3) % 1);
            E(X + Math.sin(k * 6 + i) * 4, Y - hh * .95 - k * 22, 3 + k * 5, 3 + k * 4, '#fff', .7 * (1 - k));
        }
    });
    for (const a of dogs.values())
        add(a.v, () => {
            const lift = a.pose === 'run' ? Math.abs(Math.sin(a.phase * 1.6)) * 5 * cam.zoom : 0;
            dogSprite(a.k, a.pose, a.u, a.v, a.flip, lift, a.id);
            if (DOGS[a.k].style === 'ball' && a.mode === 'run') {
                const bu = a.flip ? a.u - .06 : a.u + .06;
                const [X, Y] = P(bu, a.v);
                E(X, Y, 3 * cam.zoom, 1.2 * cam.zoom, '#2E4A28', .3);
                E(X, Y - (4 + Math.abs(Math.sin(a.phase)) * 7) * cam.zoom, 3.5 * cam.zoom, 3.5 * cam.zoom, '#E9E15C');
            }
        });
    for (const p of people.values())
        add(p.v, () => { const fr = p.mode === 'walk' ? (Math.floor(p.phase) % 2 ? 'b' : 'a') : 's'; sprite(`own${OWNER[p.k]}_${fr}`, p.u, p.v, H(1.6 * HUMK, p.v), p.flip, .25, 0, { kind: 'owner', id: p.k }); });
    items.sort((a, b) => a.v - b.v).forEach(i => i.f());
    // tap anywhere on the lawn selects the park zone
    const [lx, ly] = P(.2, .15);
    hits.unshift({ kind: 'zone', id: 'park', x: lx, y: ly, w: WW() * .6, h: WH() * .7 });
    placeOverlays();
}
function plot(u, v) {
    const [X, Y] = P(u, v), d = D(v);
    ctx.save();
    ctx.fillStyle = 'rgba(160,120,80,.25)';
    ctx.strokeStyle = 'rgba(255,255,255,.95)';
    ctx.lineWidth = 2;
    ctx.setLineDash([7, 6]);
    ctx.beginPath();
    ctx.ellipse(X, Y, 1.2 * px() * d, .55 * px() * d, 0, 0, 6.283);
    ctx.fill();
    ctx.stroke();
    ctx.restore();
    hits.push({ kind: 'zone', id: 'cafe', x: X - 1.3 * px(), y: Y - px() * 1.6, w: 2.6 * px(), h: px() * 2.4 });
}
function waterBowl(u, v) { const [X, Y] = P(u, v), s = cam.zoom; E(X, Y, 11 * s, 4 * s, '#2E4A28', .3); E(X, Y - 3 * s, 11 * s, 5 * s, '#6E8FB8'); E(X, Y - 4 * s, 8 * s, 3.2 * s, '#9CCBE6'); E(X - 3 * s, Y - 5 * s, 3 * s, 1 * s, '#fff', .7); }
function umbrella(u, v) {
    const [X, Y] = P(u, v), s = cam.zoom, h = 2.3 * px() * D(v);
    E(X + 8 * s, Y, 26 * s, 8 * s, '#2E4A28', .28);
    ctx.fillStyle = '#8A6A4A';
    ctx.fillRect(X - 1.5 * s, Y - h, 3 * s, h);
    for (let i = 0; i < 6; i++) {
        ctx.beginPath();
        const a0 = Math.PI + i * Math.PI / 6, a1 = a0 + Math.PI / 6;
        ctx.moveTo(X, Y - h - 10 * s);
        ctx.lineTo(X + Math.cos(a0) * 34 * s, Y - h + 6 * s + Math.sin(a0) * 4 * s);
        ctx.lineTo(X + Math.cos(a1) * 34 * s, Y - h + 6 * s + Math.sin(a1) * 4 * s);
        ctx.closePath();
        ctx.fillStyle = i % 2 ? '#FFF4E2' : '#E48767';
        ctx.fill();
    }
}
// ---------- DOM UI
const $ = (s) => document.querySelector(s);
const fmt = (n) => '฿' + Math.floor(n).toLocaleString('en-US');
const rate = (n) => '฿' + (Math.round(n * 10) / 10).toLocaleString('en-US');
function el(html) { const t = document.createElement('template'); t.innerHTML = html.trim(); return t.content.firstElementChild; }
function toast(msg) { const t = $('#toast'); t.textContent = msg; t.classList.add('on'); clearTimeout(t._h); t._h = setTimeout(() => t.classList.remove('on'), 2600); }
function floatAt(text, X, Y) { const f = el(`<div class="float">${text}</div>`); f.style.left = X + 'px'; f.style.top = (Y - 30) + 'px'; $('#stage').appendChild(f); setTimeout(() => f.remove(), 1200); }
const COIN_UV = { park: [.5, .74], cafe: [.71, .86] };
let reviewShow = null, nextReview = performance.now() + 15000;
function placeOverlays() {
    for (const z of ['park', 'cafe']) {
        const b = $(`#coin-${z}`);
        const p = Math.floor(g.pending[z]);
        if (p < 1 || (z === 'cafe' && !g.cafe)) {
            b.style.display = 'none';
            continue;
        }
        const [u, v] = COIN_UV[z];
        const [X, Y] = P(u, v);
        const hh = z === 'cafe' ? H(S.zoneLevel(g, 'cafe') >= 3 ? 3.6 : 2.2, v) : 0;
        b.style.display = 'flex';
        b.style.left = X + 'px';
        b.style.top = (Y - hh - 6) + 'px';
        const full = g.pending[z] >= S.zoneRate(g, z) * OFFLINE_CAP_MIN * .999;
        b.classList.toggle('full', full);
        b.querySelector('b').textContent = fmt(p);
    }
    const rv = $('#review');
    const t = performance.now();
    if (reviewShow && t < reviewShow.until && people.has(reviewShow.k)) {
        const p = people.get(reviewShow.k);
        const [X, Y] = P(p.u, p.v);
        rv.style.display = 'block';
        rv.style.left = X + 'px';
        rv.style.top = (Y - H(1.6 * HUMK, p.v) - 6) + 'px';
        rv.innerHTML = `เจ้าของ ${DOGS[reviewShow.k].name}: “${reviewShow.text}” 😕`;
    }
    else {
        rv.style.display = 'none';
        if (t > nextReview) {
            const bad = S.reviews(g).filter(r => !r.good && people.has(r.who));
            if (bad.length) {
                const r = bad[Math.floor(rnd() * bad.length)];
                reviewShow = { k: r.who, text: r.text, until: t + 6000 };
            }
            nextReview = t + 22000;
        }
    }
    if (tipDog) {
        const a = dogs.get(tipDog);
        const tp = $('#tip');
        if (!a) {
            tp.classList.remove('on');
            tipDog = null;
        }
        else {
            const [X, Y] = P(a.u, a.v);
            tp.style.left = Math.max(90, Math.min(VW - 90, X)) + 'px';
            tp.style.top = (Y - DOGS[a.k].heightM * px() * DOGK - 8) + 'px';
        }
    }
}
function updateHud(t) {
    $('#money').textContent = fmt(g.money);
    $('#rate').textContent = `+${rate(S.totalRate(g))}/นาที`;
    $('#sat').textContent = String(S.satisfaction(g));
    $('#count').textContent = String([...dogs.values()].filter(a => a.mode !== 'leave').length);
    $('#dot-todo').style.display = S.openTodos(g).some(td => S.todoDoneNow(g, td.id)) ? 'block' : 'none';
    $('#dot-story').style.display = S.storyReady(g, now()) ? 'block' : 'none';
    if (Math.floor(t / 500) !== Math.floor((t - 16) / 500)) {
        zoneBar();
        if (sheetKind)
            refreshSheet(true);
    }
}
function cheapest(z) {
    return S.zoneItems(z).filter(i => !S.canUpgrade(g, i.key) || (S.canUpgrade(g, i.key) || '').startsWith('เงินไม่พอ')).sort((a, b) => S.itemCost(a, g.lv[a.key]) - S.itemCost(b, g.lv[b.key]))[0];
}
let lastZb = '';
function setZb(h) { if (h !== lastZb) {
    lastZb = h;
    $('#zbar').innerHTML = h;
} }
function zoneBar() {
    const z = zoneSel;
    if (z === 'cafe' && !g.cafe) {
        const short = CAFE_BUILD - g.money;
        setZb(`<div class="th"><img src="img/cart.png"></div><div class="mid"><b>คาเฟ่เจ้าของ</b>สร้างแล้วได้ <em>+${rate(S.itemIncome(S.item('brew'), 1))}/นาที</em></div><button class="btn" data-act="build" ${short > 0 ? 'disabled' : ''}>${short > 0 ? `ขาด<small>${fmt(short)}</small>` : `สร้าง<small>${fmt(CAFE_BUILD)}</small>`}</button>`);
        return;
    }
    const it = cheapest(z);
    const lv = S.zoneLevel(g, z);
    const thumb = z === 'cafe' ? `<img src="img/${lv >= 3 ? 'kiosk' : 'cart'}.png">` : `<span class="emo">🌳</span>`;
    const up = it ? (() => { const c = S.itemCost(it, g.lv[it.key]); const ok = g.money >= c; return `<button class="btn" data-act="zone:${z}" ${ok ? '' : 'data-dim="1"'}>${it.icon} อัป<small>${fmt(c)}</small></button>`; })() : `<button class="btn g" data-act="zone:${z}">ดูโซน</button>`;
    setZb(`<div class="th" data-act="zone:${z}">${thumb}</div><div class="mid" data-act="zone:${z}"><b>${ZONES[z].name} · Lv.${lv}</b>ตอนนี้ <em>+${rate(S.zoneRate(g, z))}/นาที</em>${it ? ` · ${it.name} +${rate(S.itemIncome(it, g.lv[it.key] + 1) - S.itemIncome(it, g.lv[it.key]))}` : ''}</div>${up}`);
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
    else if (sheetKind === 'zones')
        h = zonesSheet();
    else if (sheetKind === 'todo')
        h = todoSheet();
    else if (sheetKind === 'dogs')
        h = dogsSheet();
    if (soft && h === lastHtml)
        return;
    lastHtml = h;
    $('#sheet-body').innerHTML = h;
}
function lvBar(L, max) { return `<span class="lv">${Array.from({ length: max }, (_, i) => `<i class="${i < L ? 'f' : ''}"></i>`).join('')}</span>`; }
function zoneSheet(z) {
    if (z === 'cafe' && !g.cafe) {
        const short = CAFE_BUILD - g.money;
        return `<h3>คาเฟ่เจ้าของ</h3><div class="sub">เจ้าของนั่งจิบกาแฟระหว่างรอหมาเล่น</div><div class="tot"><span>สร้างแล้วได้</span><b>+${rate(S.itemIncome(S.item('brew'), 1))}/นาที</b></div><button class="btn p wide" data-act="build" ${short > 0 ? 'disabled' : ''}>${short > 0 ? `ขาดอีก ${fmt(short)}` : `สร้างคาเฟ่ ${fmt(CAFE_BUILD)}`}</button>`;
    }
    const rows = S.zoneItems(z).map(it => {
        const L = g.lv[it.key];
        const err = S.canUpgrade(g, it.key);
        const c = L < it.max ? S.itemCost(it, L) : 0;
        const gain = L < it.max ? S.itemIncome(it, L + 1) - S.itemIncome(it, L) : 0;
        const satGain = L < it.max ? it.sat[L] ?? 0 : 0;
        const locked = err && err.startsWith('ปลดล็อก');
        const desc = locked ? err : L >= it.max ? 'เลเวลสูงสุดแล้ว' : `${L ? `Lv.${L} → Lv.${L + 1}` : 'ยังไม่มี'} · <em>+${rate(gain)}/นาที</em>${satGain ? ` · ความพอใจ +${satGain}` : ''}`;
        const btn = locked ? `<button class="btn g" disabled>🔒</button>` : L >= it.max ? `<button class="btn g" disabled>MAX</button>` : `<button class="btn ${err ? 'dim' : 'p'}" data-act="up:${it.key}">${fmt(c)}</button>`;
        return `<div class="it ${locked ? 'lock' : ''}"><div class="ic">${it.icon}</div><div class="t"><b>${it.name}</b>${desc}${it.key === 'lawn' && L < it.max ? `<br><span class="muted">ขยายสนามเป็น ${12 + 2 * (L + 1)} เมตร · รับหมาได้มากขึ้น</span>` : it.note && !locked ? `<br><span class="muted">${it.note}</span>` : ''}<br>${lvBar(L, it.max)}</div>${btn}</div>`;
    }).join('');
    return `<h3>${ZONES[z].name} · Lv.${S.zoneLevel(g, z)}</h3><div class="sub">${z === 'park' ? `สนามกว้าง ${parkM()} เมตร · รับหมาได้ ${S.capacity(g)} ตัว · ` : ''}อัปของทีละชิ้น รายได้ต่อนาทีเพิ่มทันที</div><div class="tot"><span>รายได้โซนนี้ตอนนี้</span><b>+${rate(S.zoneRate(g, z))}/นาที</b></div>${rows}`;
}
function zonesSheet() {
    const row = (z) => `<div class="it tap" data-act="zone:${z}"><div class="ic">${ZONES[z].icon}</div><div class="t"><b>${ZONES[z].name}${z === 'cafe' && !g.cafe ? '' : ` · Lv.${S.zoneLevel(g, z)}`}</b>${z === 'cafe' && !g.cafe ? `สร้าง ${fmt(CAFE_BUILD)}` : `<em>+${rate(S.zoneRate(g, z))}/นาที</em>`}</div><span class="chev">›</span></div>`;
    return `<h3>โซนในสวน</h3><div class="sub">รายได้รวม +${rate(S.totalRate(g))}/นาที · โบนัสความพอใจ +${S.bonusPct(g)}%</div>${row('park')}${row('cafe')}${LOCKED_ZONES.map(l => `<div class="it lock"><div class="ic">${l.icon}</div><div class="t"><b>${l.name}</b>เปิดในเฟสถัดไป · ${fmt(l.cost)}</div><span class="chev">🔒</span></div>`).join('')}`;
}
function todoSheet() {
    const td = S.openTodos(g).map(t => {
        const done = S.todoDoneNow(g, t.id);
        const pr = S.todoProgress(g, t.id);
        return `<div class="it"><div class="ic">${t.icon}</div><div class="t"><b>${t.text}</b>${pr ? `${pr} · ` : ''}รางวัล ${fmt(t.reward)}</div>${done ? `<button class="btn ok" data-act="claim:${t.id}">รับ</button>` : `<button class="btn g" data-act="go:${t.id}">ไปเลย</button>`}</div>`;
    }).join('') || `<div class="empty">ทำ To-do ครบแล้ว</div>`;
    const sat = S.satisfaction(g);
    const rv = S.reviews(g).map(r => `<div class="rv ${r.fix ? 'tap' : ''}" ${r.fix ? `data-act="fix:${r.fix}"` : ''}><span class="f">${r.good ? '😊' : '😕'}</span><div><b>เจ้าของ ${DOGS[r.who].name}</b>${r.text}${r.fix ? ` · <span class="link">แตะเพื่อแก้</span>` : ''}</div></div>`).join('');
    return `<h3>To-do</h3><div class="sub">ทำครบได้เงินรางวัล · ${g.todoDone.length}/${TODOS.length}</div>${td}
    <h3 style="margin-top:14px">ความพอใจของสวน</h3><div class="gauge"><i style="width:${sat}%"></i></div><div class="sub">${sat}/100 · ${S.bonusPct(g) ? `ได้โบนัสรายได้ +${S.bonusPct(g)}%` : 'เกิน 56 จะเริ่มได้โบนัสรายได้'}</div>${rv}`;
}
function dogsSheet() {
    return `<h3>หมาประจำ</h3><div class="sub">หมาที่มาเที่ยวบ่อยและสิ่งที่ชอบ</div>` + Object.keys(DOGS).map(k => {
        const d = DOGS[k];
        const here = dogs.has(k);
        return `<div class="it"><div class="ic dogic"><img src="img/${k}_walk1.png"></div><div class="t"><b>${d.name} <span class="muted">· ${d.breed}</span></b>ชอบ${d.likes} · มาแล้ว ${g.visits[k] ?? 0} ครั้ง${here ? ' · <em>อยู่ในสวน</em>' : ''}</div></div>`;
    }).join('');
}
function openStory() {
    if (!S.storyReady(g, now())) {
        const mins = Math.ceil((g.story.readyAt - now()) / 60000);
        toast(g.story.done ? 'จบเรื่องของ Ruby แล้ว' : `ตอนต่อไปของ Ruby มาในอีก ${mins} นาที`);
        return;
    }
    const ep = RUBY_STORY[g.story.ep];
    $('#story').innerHTML = `<div class="pic"><span class="tag">เรื่องของ Ruby · ตอนที่ ${g.story.ep + 1}/${RUBY_STORY.length}</span><img src="img/ruby_${g.story.ep === 2 ? 'run' : 'sniff'}.png"></div><p>${ep.text}</p>${ep.choices.map((c, i) => { const err = c.needItem && !g.cafe ? 'ต้องมีคาเฟ่ก่อน' : null; return `<button class="ch ${err ? 'lock' : ''}" data-act="choose:${i}" ${err ? 'disabled' : ''}>${c.icon} ${c.text}<small>${c.buy && g.lv[c.buy] < 1 ? `ใช้ ${fmt(S.itemCost(S.item(c.buy), 0))} · ` : ''}${c.note}</small></button>`; }).join('')}<div class="sub" style="text-align:center;margin:6px 0 0">จบเรื่องได้ ${fmt(STORY_REWARD)} และความพอใจ +5</div><button class="x" data-act="story-close">×</button>`;
    $('#storywrap').classList.add('on');
}
// ---------- actions
function act(a) {
    let err = null;
    const t = now();
    if (a === 'build') {
        err = S.buildCafe(g, t);
        if (!err) {
            sfxUpgrade();
            toast('สร้างคาเฟ่แล้ว · เจ้าของเริ่มสั่งกาแฟ');
            zoneSel = 'cafe';
            dust(.71, .86);
        }
    }
    else if (a.startsWith('zone:')) {
        zoneSel = a.slice(5);
        return openSheet(a);
    }
    else if (a.startsWith('up:')) {
        const k = a.slice(3);
        err = S.upgrade(g, k, t);
        if (!err) {
            sfxUpgrade();
            const it = S.item(k);
            toast(k === 'lawn' ? `สนามขยายเป็น ${parkM()} เมตร · รับหมาได้ ${S.capacity(g)} ตัว` : `${it.name} Lv.${g.lv[k]} · รายได้ +${rate(S.totalRate(g))}/นาที`);
            dust(...(it.zone === 'cafe' ? [.71, .86] : [.5, .6]));
        }
    }
    else if (a.startsWith('claim:')) {
        const id = a.slice(6);
        err = S.claimTodo(g, id);
        if (!err)
            sfxCoin();
        if (!err)
            toast(`รับรางวัล ${fmt(TODOS.find(x => x.id === id).reward)}`);
    }
    else if (a.startsWith('go:')) {
        const id = a.slice(3);
        const map = { collect: 'coin', cafe: 'zone:cafe', brew2: 'zone:cafe', water: 'zone:park', shade: 'zone:park', cafe4: 'zone:cafe', rate60: 'zones', story: 'story', ruby3: 'dogs', sat70: 'zone:park' };
        const go = map[id];
        if (go === 'coin') {
            closeSheet();
            toast('แตะเหรียญที่ลอยอยู่เหนือสนาม');
            return;
        }
        if (go === 'story') {
            closeSheet();
            return openStory();
        }
        return openSheet(go);
    }
    else if (a.startsWith('fix:')) {
        const k = a.slice(4);
        if (k === 'cafe') {
            zoneSel = 'cafe';
            closeSheet();
            focus(.71, .86);
            return openSheet('zone:cafe');
        }
        zoneSel = 'park';
        closeSheet();
        const spot = { shade: [.74, .42], water: [.36, .7], quiet: [.2, .3], bench: [.27, .84] };
        focus(...(spot[k] ?? [.5, .5]));
        return openSheet('zone:park');
    }
    else if (a.startsWith('choose:')) {
        err = S.choose(g, +a.slice(7), t);
        if (!err) {
            $('#storywrap').classList.remove('on');
            toast(g.story.done ? `จบเรื่องของ Ruby · ได้ ${fmt(STORY_REWARD)}` : 'Ruby จะกลับมาเล่าต่อเร็วๆ นี้');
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
function dust(u, v) { const [X, Y] = P(u, v); for (let i = 0; i < 10; i++) {
    const d = el('<i class="dust"></i>');
    d.style.left = X + (Math.random() - .5) * 90 + 'px';
    d.style.top = Y - Math.random() * 60 + 'px';
    $('#stage').appendChild(d);
    setTimeout(() => d.remove(), 900);
} }
function focus(u, v) { cam.u = u; cam.v = v; clampCam(); }
// ---------- input
const ptrs = new Map();
let moved = 0, pinch0 = 0, zoom0 = 1;
const fit = () => Math.min(VW / (parkM() * M) * .95, VH / (parkM() * M * .86) * .9);
cv.addEventListener('pointerdown', e => { cv.setPointerCapture(e.pointerId); ptrs.set(e.pointerId, { x: e.offsetX, y: e.offsetY }); if (ptrs.size === 1)
    moved = 0; if (ptrs.size === 2) {
    const [a, b] = [...ptrs.values()];
    pinch0 = Math.hypot(a.x - b.x, a.y - b.y);
    zoom0 = cam.zoom;
} });
cv.addEventListener('pointermove', e => {
    const p = ptrs.get(e.pointerId);
    if (!p)
        return;
    const dx = e.offsetX - p.x, dy = e.offsetY - p.y;
    p.x = e.offsetX;
    p.y = e.offsetY;
    if (ptrs.size === 1) {
        moved += Math.abs(dx) + Math.abs(dy);
        cam.u -= dx / WW();
        cam.v -= dy / WH();
        clampCam();
    }
    else if (ptrs.size === 2) {
        const [a, b] = [...ptrs.values()];
        cam.zoom = Math.max(fit() * .8, Math.min(2.2, zoom0 * Math.hypot(a.x - b.x, a.y - b.y) / pinch0));
        moved = 99;
        zoomIdle = performance.now();
        clampCam();
    }
});
cv.addEventListener('pointerup', e => { const was = ptrs.size; ptrs.delete(e.pointerId); zoomIdle = performance.now(); if (was === 1 && moved < 8)
    tap(e.offsetX, e.offsetY); });
cv.addEventListener('pointercancel', e => ptrs.delete(e.pointerId));
cv.addEventListener('wheel', e => { e.preventDefault(); cam.zoom = Math.max(fit() * .8, Math.min(2.2, cam.zoom * (e.deltaY > 0 ? .92 : 1.08))); zoomIdle = performance.now(); clampCam(); }, { passive: false });
function clampCam() { const hu = VW / 2 / WW(), hv = VH / 2 / WH(); cam.u = Math.max(U0 + hu, Math.min(U1 - hu, cam.u)); cam.v = Math.max(V0 + hv + .05, Math.min(V1 - hv - .05, cam.v)); }
let tipDog = null;
function tap(x, y) {
    $('#tip').classList.remove('on');
    tipDog = null;
    const hit = [...hits].reverse().find(h => x >= h.x && x <= h.x + h.w && y >= h.y && y <= h.y + h.h);
    if (!hit)
        return;
    if (hit.kind === 'dog') {
        const a = dogs.get(hit.id);
        const d = DOGS[a.k];
        const act = a.mode === 'run' ? '🎾 วิ่งไล่ลูกบอล' : a.pose === 'sleep' ? '💤 พักผ่อน' : a.pose === 'sniff' ? '👃 ดมกลิ่น' : a.mode === 'leave' ? '👋 กำลังกลับบ้าน' : '🐾 เดินเล่น';
        $('#tip').innerHTML = `<b>${d.name}</b> · ${d.breed}<br>${act}<br><span class="need">ชอบ${d.likes} · มาแล้ว ${g.visits[a.k] ?? 0} ครั้ง</span>`;
        $('#tip').classList.add('on');
        tipDog = a.k;
    }
    else if (hit.kind === 'owner') {
        const k = hit.id;
        const r = S.reviews(g).find(r => r.who === k);
        if (r) {
            reviewShow = { k, text: r.text, until: performance.now() + 5000 };
        }
    }
    else if (hit.kind === 'zone') {
        zoneSel = hit.id;
        zoneBar();
        if (hit.id === 'cafe')
            openSheet('zone:cafe');
    }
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
$('#s-story').onclick = () => openStory();
$('#s-review').onclick = () => openSheet('todo');
$('#b-home').onclick = () => { if (cam.zoom > fit() * 1.15) {
    cam.zoom = fit();
    cam.u = .5;
    cam.v = .52;
}
else {
    cam.zoom = .98;
    cam.u = .52;
    cam.v = .56;
} clampCam(); };
$('#scrim').onclick = closeSheet;
$('#sheet-close').onclick = closeSheet;
window.addEventListener('resize', () => { resize(); clampCam(); });
document.addEventListener('keydown', e => {
    if (e.key === 'Escape') {
        closeSheet();
        $('#storywrap').classList.remove('on');
        return;
    }
    if (e.target.tagName === 'INPUT')
        return;
    const step = .04;
    if (e.key === 'ArrowLeft' || e.key === 'a')
        cam.u -= step;
    else if (e.key === 'ArrowRight' || e.key === 'd')
        cam.u += step;
    else if (e.key === 'ArrowUp' || e.key === 'w')
        cam.v -= step;
    else if (e.key === 'ArrowDown' || e.key === 's')
        cam.v += step;
    else if (e.key === '+' || e.key === '=') {
        cam.zoom = Math.min(2.2, cam.zoom * 1.1);
        zoomIdle = performance.now();
    }
    else if (e.key === '-') {
        cam.zoom = Math.max(fit() * .8, cam.zoom / 1.1);
        zoomIdle = performance.now();
    }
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
if (DESK()) {
    cam.zoom = fit();
    cam.u = .5;
    cam.v = .52;
}
clampCam();
hydrateIcons(document);
loadAll().then(() => {
    buildCache();
    document.body.classList.add('ready');
    zoneBar();
    if (awayAdded >= 1)
        toast(`ระหว่างที่ไม่อยู่ เหรียญสะสม ${fmt(awayAdded)} รอให้เก็บ`);
    for (let i = 0; i < Math.min(3, S.capacity(g)); i++) {
        const k = S.nextVisitor(g, [...dogs.keys()]);
        if (k) {
            arrive(k, false);
            const a = dogs.get(k);
            a.u = .35 + rnd() * .3;
            a.v = .4 + rnd() * .3;
            pickTarget(a);
            const p = people.get(k);
            [p.u, p.v] = [p.tu, p.tv];
        }
    }
    requestAnimationFrame(t => { lastT = t; frame(t); });
});
window.__game = { get g() { return g; }, S, act, collectCoin, get audio() { return Object.keys(bufs); } };
if ('serviceWorker' in navigator)
    navigator.serviceWorker.register('sw.js').then(r => r.update()).catch(() => { });
// ---------- sound: calm music (piano and music box take turns), forest ambience, soft effects
const SOUND_KEY = 'pawparku.sound';
let soundOn = localStorage.getItem(SOUND_KEY) !== 'off';
let actx = null, master = null, sfxGain = null;
const bufs = {};
async function loadBuf(name) { const r = await fetch(`audio/${name}.mp3`); bufs[name] = await actx.decodeAudioData(await r.arrayBuffer()); }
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
    sfxGain = actx.createGain();
    sfxGain.gain.value = .5;
    sfxGain.connect(master);
    Promise.all(['piano', 'box', 'forest'].map(loadBuf)).then(() => { playAmbient(); playTrack(0); }).catch(() => { });
}
function playAmbient() {
    const s = actx.createBufferSource();
    s.buffer = bufs.forest;
    s.loop = true;
    const g = actx.createGain();
    g.gain.value = .22;
    s.connect(g).connect(master);
    s.start();
}
const TRACKS = ['piano', 'box'];
function playTrack(i, at = actx.currentTime + .1) {
    const b = bufs[TRACKS[i % 2]];
    const s = actx.createBufferSource();
    s.buffer = b;
    const g = actx.createGain();
    g.gain.setValueAtTime(0, at);
    g.gain.linearRampToValueAtTime(.38, at + 2);
    g.gain.setValueAtTime(.38, at + b.duration - 3);
    g.gain.linearRampToValueAtTime(0, at + b.duration);
    s.connect(g).connect(master);
    s.start(at);
    const next = at + b.duration - 3;
    setTimeout(() => playTrack(i + 1, Math.max(next, actx.currentTime + .05)), Math.max(0, (next - actx.currentTime - 1) * 1000));
}
function tone(f, t0, dur, vol, type = 'sine') {
    if (!actx || !sfxGain || !soundOn)
        return;
    const o = actx.createOscillator(), g = actx.createGain();
    o.type = type;
    o.frequency.value = f;
    const t = actx.currentTime + t0;
    g.gain.setValueAtTime(0, t);
    g.gain.linearRampToValueAtTime(vol, t + .01);
    g.gain.exponentialRampToValueAtTime(.001, t + dur);
    o.connect(g).connect(sfxGain);
    o.start(t);
    o.stop(t + dur + .05);
}
function sfxCoin() { tone(1318, 0, .18, .5); tone(1760, .07, .3, .45); }
function sfxUpgrade() { [523, 659, 784, 1046].forEach((f, i) => tone(f, i * .07, .5, .35, 'triangle')); tone(2093, .3, .8, .15); }
function setSound(on) { soundOn = on; localStorage.setItem(SOUND_KEY, on ? 'on' : 'off'); if (master && actx)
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
$('#b-sound').textContent = soundOn ? '🔊' : '🔇';
