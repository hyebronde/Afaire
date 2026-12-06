/* Afaire main: routing, events, sheets */
'use strict';

var app = document.getElementById('app'), navEl = document.getElementById('nav');
var route = 'today';

function render() {
  var r = ROUTES[route] || ROUTES.today, cls = r[1];
  if (route === 'breathe' && !V.br) startBreath(currentSession());
  var y = window.scrollY;
  app.innerHTML = r[0]();
  var bodyCls = cls === 'c' ? 'c m-' + (route === 'mood' ? (V.moodPick || (S.moods[today()] || {}).mood || timeOfDayMood()) : 'stressed') : cls;
  document.body.className = bodyCls;
  navEl.innerHTML = r[2] ? navHTML(r[2]) : '';
  navEl.style.display = r[2] ? '' : 'none';
  if (V.spin || V.toneFrom) spinWheel(V.spin, V.toneFrom);
  V.spin = 0; V.toneFrom = null;
  if (render.keep) window.scrollTo(0, y);
  render.keep = false;
}
function daysBetween(a, b) { return Math.round((parseYmd(b) - parseYmd(a)) / 864e5); }
function spinWheel(s, from) {
  var wh = app.querySelector('.wh');
  if (wh && from) { var to = wh.getAttribute('style'); wh.style.transition = 'none'; wh.setAttribute('style', toneStyle(from)); void wh.offsetWidth; wh.style.transition = ''; wh.setAttribute('style', to); }
  var bs = app.querySelectorAll('.wh .days button'), ring = app.querySelector('.wh .ring'), days = app.querySelector('.wh .days');
  if (!bs.length || !s || matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  var T = Math.min(1100, 620 + Math.abs(s) * 55), t0 = performance.now(), last = s;
  function ease(p) { var c = 1.25; return 1 + (c + 1) * Math.pow(p - 1, 3) + c * Math.pow(p - 1, 2); }
  function put(cur) {
    bs.forEach(function (b) { var st = b.getAttribute('style').replace(/transform:[^;]*;opacity:[^;]*(;filter:[^;]*)?/, wheelPos(+b.dataset.off + cur)); b.setAttribute('style', st); });
    if (ring) ring.style.transform = 'rotate(' + (cur * WH_STEP) + 'deg)';
  }
  bs.forEach(function (b) { b.style.transition = 'none'; });
  put(s);
  (function tick(now) {
    var p = Math.min(1, (now - t0) / T), cur = s * (1 - ease(p)), v = Math.abs(cur - last); last = cur;
    put(cur);
    if (days) days.style.filter = v > .02 ? 'blur(' + Math.min(2.2, v * 9).toFixed(2) + 'px)' : '';
    if (p < 1) requestAnimationFrame(tick); else { if (days) days.style.filter = ''; bs.forEach(function (b) { b.style.transition = ''; }); }
  })(t0);
}
function go() {
  var h = (location.hash || '#today').slice(1);
  if (!ROUTES[h]) h = 'today';
  if (route === 'breathe' && h !== 'breathe') stopBreath();
  if (h !== 'new' && route === 'new') { /* keep draft */ }
  if (h === 'mood') V.moodPick = null;
  route = h; V.wipe = false; render(); window.scrollTo(0, 0);
}
function rerender() { render.keep = true; render(); }
window.addEventListener('hashchange', go);

/* ---------------- breathe ---------------- */
var brTimer = null;
function startBreath(session) {
  var s = SESSIONS.filter(function (x) { return x[0] === session; })[0];
  V.br = { session: session, tech: s[2], playing: false, total: 300, left: 300, t0: 0 };
}
function stopBreath() { clearInterval(brTimer); brTimer = null; if (V.br) V.br.playing = false; V.br = null; }
function tickBreath() {
  var b = V.br; if (!b || !b.playing) return;
  var t = BREATH[b.tech], el = (Date.now() - b.t0) / 1000;
  b.left = Math.max(0, Math.round(b.startLeft - el));
  var ph = (el % t.dur) / t.dur, label = t.ph.filter(function (p) { return ph >= p[1] && ph < p[2]; })[0];
  var pe = document.getElementById('phase'), le = document.getElementById('left');
  if (pe && label && pe.textContent !== label[0]) pe.textContent = label[0];
  if (le) le.textContent = Math.floor(b.left / 60) + ':' + pad(b.left % 60);
  if (b.left <= 0) { b.playing = false; clearInterval(brTimer); markBreath(b.session, true); toast('Session done. Nice work.'); rerender(); }
}
function markBreath(session, val) { var d = today(); S.breath[d] = S.breath[d] || {}; S.breath[d][session] = val; save(); }

/* ---------------- sheet ---------------- */
var sheetEl, scrimEl, sheetSubmit = null;
function openSheet(title, body, onSubmit) {
  closeSheet(true);
  scrimEl = document.createElement('div'); scrimEl.className = 'scrim';
  sheetEl = document.createElement('div'); sheetEl.className = 'sheet'; sheetEl.setAttribute('role', 'dialog'); sheetEl.setAttribute('aria-modal', 'true'); sheetEl.setAttribute('aria-label', title);
  sheetEl.innerHTML = '<div class="grab"></div><div class="sh"><h3>' + title + '</h3><button class="circle glass rp" style="width:40px;height:40px" data-a="close" aria-label="Close">' + ic('x', 18) + '</button></div><form class="sb" data-f="sheet">' + body + '</form>';
  document.body.appendChild(scrimEl); document.body.appendChild(sheetEl);
  sheetSubmit = onSubmit;
  scrimEl.addEventListener('click', function () { closeSheet(); });
  requestAnimationFrame(function () { scrimEl.classList.add('on'); sheetEl.classList.add('on'); });
}
function closeSheet(now) {
  if (!sheetEl) return;
  var s = sheetEl, c = scrimEl; sheetEl = scrimEl = null; sheetSubmit = null;
  if (now) { s.remove(); c.remove(); return; }
  s.classList.remove('on'); c.classList.remove('on');
  setTimeout(function () { s.remove(); c.remove(); }, 320);
}
function fld(label, input) { return '<label class="field"><span>' + label + '</span>' + input + '</label>'; }
function sel(name, opts, val) { return '<select class="inp" name="' + name + '">' + opts.map(function (o) { return '<option value="' + o[0] + '"' + (String(o[0]) === String(val) ? ' selected' : '') + '>' + o[1] + '</option>'; }).join('') + '</select>'; }
var REMIND = [['', 'Default'], [-1, 'No reminder'], [0, 'At the time'], [5, '5 min before'], [15, '15 min before'], [30, '30 min before'], [60, '1 hour before'], [120, '2 hours before'], [1440, '1 day before']];

function itemSheet(it, onSave, onDelete) {
  var isNew = !it.id && onDelete == null;
  var type = it.type || 'event';
  var b = '<div class="seg glass" style="margin-bottom:12px">' + [['event', 'Event'], ['task', 'To-do']].map(function (o) { return '<button type="button" class="rp' + (type === o[0] ? ' on' : '') + '" data-a="itype" data-v="' + o[0] + '">' + o[1] + '</button>'; }).join('') + '</div><input type="hidden" name="type" value="' + type + '">';
  b += fld('Title', '<input class="inp" name="title" required value="' + esc(it.title || '') + '" placeholder="What is it?">');
  b += '<div class="two">' + fld('Date', '<input class="inp" type="date" name="date" value="' + (it.date || '') + '">') + fld('Time', '<input class="inp" type="time" name="time" value="' + (it.time || '') + '">') + '</div>';
  b += '<div data-show="event"' + (type === 'event' ? '' : ' class="hide"') + '><div class="two">' + fld('Ends', '<input class="inp" type="time" name="endTime" value="' + (it.endTime || '') + '">') + fld('Place', '<input class="inp" name="location" value="' + esc(it.location || '') + '">') + '</div></div>';
  b += '<div data-show="task"' + (type === 'task' ? '' : ' class="hide"') + '>' + fld('List', sel('period', [['day', 'Day'], ['week', 'This week'], ['month', 'This month'], ['year', 'This year']], it.period || 'day')) + '</div>';
  b += fld('Reminder', sel('remind', REMIND, it.remind == null ? '' : it.remind));
  b += fld('Note', '<textarea class="inp" name="note" placeholder="Optional">' + esc(it.note || '') + '</textarea>');
  var lk = String((it.note || '') + ' ' + (it.location || '')).match(/https?:\/\/[^\s<>"']+/);
  if (lk) b += '<a class="chip rp" href="' + esc(lk[0]) + '" target="_blank" rel="noopener" style="margin:2px 0 10px;height:34px;padding:0 14px">' + ic('chev', 14, 'stroke-width:2.2') + 'Open link</a>';
  b += '<button class="pill dark rp">' + ic('check', 18, 'stroke-width:2.2') + 'Save</button>';
  if (onDelete) b += '<button type="button" class="pill rp mt" style="color:#B3413B" data-a="sheetDel">' + ic('trash', 18) + 'Delete</button>';
  openSheet(isNew ? (type === 'task' ? 'New to-do' : 'New event') : (type === 'task' ? 'Edit to-do' : 'Edit event'), b, function (f) {
    var out = { type: f.type, title: f.title.trim(), date: f.date, time: f.time, endTime: f.type === 'event' ? f.endTime : '', location: f.type === 'event' ? f.location.trim() : '', note: f.note.trim(), remind: f.remind === '' ? null : +f.remind };
    if (f.type === 'task') { out.period = f.period; out.key = f.period === 'day' ? '' : periodKey(f.period, f.date || today()); } else { out.period = null; }
    if (!out.title) return false;
    onSave(out);
  });
  sheetEl._onDelete = onDelete;
}
function saveItem(id, data) {
  if (id) { var it = S.items.filter(function (x) { return x.id === id; })[0]; Object.assign(it, data); }
  else S.items.push(Object.assign({ id: uid(), done: false, created: Date.now() }, data));
  save(); rerender();
}

function pillSheet(p) {
  p = p || {};
  var b = fld('Name', '<input class="inp" name="name" required value="' + esc(p.name || '') + '" placeholder="e.g. Vitamin D">') +
    '<div class="two">' + fld('Dose', '<input class="inp" name="dose" value="' + esc(p.dose || '1 tablet') + '">') + fld('Time', '<input class="inp" type="time" name="time" value="' + (p.time || '08:00') + '" required>') + '</div>' +
    fld('How to take it', '<input class="inp" name="how" value="' + esc(p.how || '') + '" placeholder="e.g. After a meal">') +
    '<div class="sub" style="margin:0 6px 12px">It goes under Morning, Noon, Evening or Bedtime by its time. You’ll get a reminder at that time.</div>' +
    '<button class="pill dark rp">' + ic('check', 18, 'stroke-width:2.2') + 'Save</button>' + (p.id ? '<button type="button" class="pill rp mt" style="color:#B3413B" data-a="sheetDel">' + ic('trash', 18) + 'Delete</button>' : '');
  openSheet(p.id ? 'Edit pill' : 'Add a pill', b, function (f) {
    var h = +f.time.split(':')[0], slot = h < 11 ? 'morning' : h < 16 ? 'noon' : h < 21 ? 'evening' : 'bedtime';
    var d = { name: f.name.trim(), dose: f.dose.trim(), time: f.time, how: f.how.trim(), slot: slot };
    if (!d.name) return false;
    if (p.id) Object.assign(p, d); else S.pills.push(Object.assign({ id: uid(), color: S.pills.length }, d));
    save(); rerender();
  });
  if (p.id) sheetEl._onDelete = function () { S.pills = S.pills.filter(function (x) { return x.id !== p.id; }); save(); rerender(); };
}
function workSheet(w) {
  w = w || {};
  var b = fld('Type', sel('type', WTYPES.map(function (t) { return [t, t]; }), w.type || 'Walk')) +
    '<div class="two">' + fld('Minutes', '<input class="inp" type="number" inputmode="numeric" min="1" max="600" name="minutes" required value="' + (w.minutes || 30) + '">') + fld('Date', '<input class="inp" type="date" name="date" value="' + (w.date || today()) + '">') + '</div>' +
    '<button class="pill dark rp">' + ic('check', 18, 'stroke-width:2.2') + 'Save</button>' + (w.id ? '<button type="button" class="pill rp mt" style="color:#B3413B" data-a="sheetDel">' + ic('trash', 18) + 'Delete</button>' : '');
  openSheet(w.id ? 'Edit workout' : 'Log a workout', b, function (f) {
    var d = { type: f.type, minutes: Math.max(1, +f.minutes || 0), date: f.date || today() };
    if (w.id) Object.assign(w, d); else S.workouts.push(Object.assign({ id: uid() }, d));
    save(); rerender();
  });
  if (w.id) sheetEl._onDelete = function () { S.workouts = S.workouts.filter(function (x) { return x.id !== w.id; }); save(); rerender(); };
}
function catSel(name, val, withUn) {
  var o = S.money.cats.map(function (c) { return [c.id, c.name]; }); if (withUn && moneyBal()._un) o.unshift(['_un', 'Unsorted']);
  return sel(name, o, val);
}
function moneyAmt(f) { return Math.round(Math.max(0, parseFloat(String(f.amt || '').replace(/,/g, '')) || 0) * 100) / 100; }
function catSheet(c) {
  c = c || {};
  var others = S.money.cats.filter(function (x) { return x.id !== c.id; }).reduce(function (s, x) { return s + (+x.pct || 0); }, 0);
  var b = fld('Name', '<input class="inp" name="name" required maxlength="30" value="' + esc(c.name || '') + '" placeholder="e.g. Bills, Savings, Fun">') +
    '<div class="two">' + fld('Share of income (%)', '<input class="inp" type="number" inputmode="decimal" min="0" max="' + (100 - others) + '" step="1" name="pct" value="' + (c.pct != null ? c.pct : Math.max(0, 100 - others)) + '">') + fld('Goal (฿, optional)', '<input class="inp" type="number" inputmode="decimal" min="0" name="goal" value="' + (c.goal || '') + '">') + '</div>' +
    '<p class="sub" style="margin:-4px 2px 14px">' + (others ? 'Other categories already take ' + others + '%. ' : '') + 'You have ' + Math.max(0, 100 - others) + '% left to give.</p>';
  if (c.id) {
    var bal = moneyBal()[c.id] || 0, txs = S.money.tx.filter(function (t) { return t.cat === c.id || t.from === c.id || t.to === c.id || (t.split && t.split[c.id]); }).slice(-6).reverse();
    b += '<div class="label"><span>Balance</span><span>' + baht(bal) + '</span></div>';
    if (txs.length) b += '<div class="glass list" style="margin-bottom:14px">' + txs.map(function (t) { var v = t.type === 'in' ? t.split[c.id] : t.type === 'out' ? -t.amt : (t.to === c.id ? t.amt : -t.amt); return '<div class="row" style="min-height:44px"><span class="b"><span class="t1" style="font-size:14px">' + esc(t.note || (t.type === 'in' ? 'Income' : t.type === 'out' ? 'Spent' : 'Moved')) + '</span><span class="t2">' + fmtShort(t.date) + '</span></span><span class="mamt ' + (v < 0 ? 'out' : 'in') + '">' + (v < 0 ? '−' : '+') + baht(Math.abs(v)) + '</span></div>'; }).join('') + '</div>';
  }
  b += '<button class="pill dark rp">' + ic('check', 18, 'stroke-width:2.2') + 'Save</button>' + (c.id ? '<button type="button" class="pill rp mt" style="color:#FF8A7A" data-a="sheetDel">' + ic('trash', 18) + 'Delete category</button>' : '');
  openSheet(c.id ? 'Edit category' : 'New category', b, function (f) {
    var d = { name: f.name.trim(), pct: Math.max(0, Math.min(100 - others, Math.round(+f.pct || 0))), goal: Math.max(0, +f.goal || 0) };
    if (!d.name) return false;
    if (c.id) Object.assign(c, d); else S.money.cats.push(Object.assign({ id: uid(), color: MONEY_COLORS[S.money.cats.length % MONEY_COLORS.length] }, d));
    save(); rerender();
  });
  if (c.id) sheetEl._onDelete = function () {
    var left = moneyBal()[c.id] || 0;
    if (left && !confirmDel(c)) return false;
    if (left) S.money.tx.push({ id: uid(), type: 'move', amt: Math.abs(left), from: left > 0 ? c.id : '_un', to: left > 0 ? '_un' : c.id, note: 'Moved out of ' + c.name, date: today(), at: Date.now() });
    S.money.cats = S.money.cats.filter(function (x) { return x.id !== c.id; }); save(); rerender();
  };
}
function confirmDel(c) { return true; }
function incomeSheet() {
  if (!S.money.cats.length) return catSheet();
  var pcts = S.money.cats.map(function (c) { return '<div class="row" style="min-height:40px" data-pc="' + c.id + '"><i class="mdot" style="background:' + c.color + '"></i><span class="b"><span class="t1" style="font-size:14px">' + esc(c.name) + ' · ' + (+c.pct || 0) + '%</span></span><span class="mamt in" data-pv>฿0</span></div>'; }).join('');
  var b = '<div class="two">' + fld('Amount (฿)', '<input class="inp" type="number" inputmode="decimal" min="0" step="0.01" name="amt" required data-split placeholder="0">') + fld('Date', '<input class="inp" type="date" name="date" value="' + today() + '">') + '</div>' +
    fld('From', '<input class="inp" name="note" placeholder="Salary, freelance job…">') + '<div class="label"><span>How it splits</span></div><div class="glass list" style="margin-bottom:14px">' + pcts + '<div class="row hide" style="min-height:40px" data-pc="_un"><i class="mdot" style="background:#9A918A"></i><span class="b"><span class="t1" style="font-size:14px">Unsorted</span></span><span class="mamt" data-pv>฿0</span></div></div>' +
    '<button class="pill dark rp">' + ic('check', 18, 'stroke-width:2.2') + 'Add income</button>';
  openSheet('Add income', b, function (f) {
    var amt = moneyAmt(f); if (!amt) return false;
    S.money.tx.push({ id: uid(), type: 'in', amt: amt, split: splitIncome(amt), note: f.note.trim(), date: f.date || today(), at: Date.now() });
    save(); rerender(); toast('Added ' + baht(amt));
  });
}
function spendSheet(cat) {
  if (!S.money.cats.length) return catSheet();
  var b = '<div class="two">' + fld('Amount (฿)', '<input class="inp" type="number" inputmode="decimal" min="0" step="0.01" name="amt" required placeholder="0">') + fld('Date', '<input class="inp" type="date" name="date" value="' + today() + '">') + '</div>' +
    fld('From category', catSel('cat', cat || S.money.cats[0].id, true)) + fld('What for', '<input class="inp" name="note" placeholder="Groceries, rent…">') +
    '<button class="pill dark rp">' + ic('check', 18, 'stroke-width:2.2') + 'Save</button>';
  openSheet('Spend', b, function (f) {
    var amt = moneyAmt(f); if (!amt) return false;
    S.money.tx.push({ id: uid(), type: 'out', amt: amt, cat: f.cat, note: f.note.trim(), date: f.date || today(), at: Date.now() });
    save(); rerender();
    var left = moneyBal()[f.cat] || 0; if (left < 0) toast(catName(f.cat) + ' is ' + baht(-left) + ' over');
  });
}
function moveSheet() {
  if (S.money.cats.length + (moneyBal()._un ? 1 : 0) < 2) return toast('Add at least two categories first');
  var ids = S.money.cats.map(function (c) { return c.id; });
  var b = fld('Amount (฿)', '<input class="inp" type="number" inputmode="decimal" min="0" step="0.01" name="amt" required placeholder="0">') +
    '<div class="two">' + fld('From', catSel('from', moneyBal()._un ? '_un' : ids[0], true)) + fld('To', catSel('to', moneyBal()._un ? ids[0] : ids[1], false)) + '</div>' +
    '<button class="pill dark rp">' + ic('swap', 18) + 'Move money</button>';
  openSheet('Move between categories', b, function (f) {
    var amt = moneyAmt(f); if (!amt || f.from === f.to) return false;
    S.money.tx.push({ id: uid(), type: 'move', amt: amt, from: f.from, to: f.to, date: today(), at: Date.now() });
    save(); rerender();
  });
}
function txSheet(t) {
  var desc = t.type === 'in' ? Object.keys(t.split).map(function (k) { return '<div class="row" style="min-height:40px"><i class="mdot" style="background:' + catColor(k) + '"></i><span class="b"><span class="t1" style="font-size:14px">' + esc(catName(k)) + '</span></span><span class="mamt in">+' + baht(t.split[k]) + '</span></div>'; }).join('') : '';
  var b = '<div class="label"><span>' + fmtLong(t.date) + '</span><span class="mamt ' + t.type + '">' + (t.type === 'in' ? '+' : t.type === 'out' ? '−' : '') + baht(t.amt) + '</span></div>' +
    '<p style="margin:0 2px 12px;font-size:17px">' + esc(t.note || (t.type === 'in' ? 'Income' : t.type === 'out' ? 'Spent from ' + catName(t.cat) : catName(t.from) + ' → ' + catName(t.to))) + '</p>' +
    (desc ? '<div class="glass list" style="margin-bottom:14px">' + desc + '</div>' : '') +
    '<button type="button" class="pill rp" style="color:#FF8A7A" data-a="sheetDel">' + ic('trash', 18) + 'Delete</button>';
  openSheet(t.type === 'in' ? 'Income' : t.type === 'out' ? 'Spending' : 'Move', b, function () {});
  sheetEl._onDelete = function () { S.money.tx = S.money.tx.filter(function (x) { return x.id !== t.id; }); save(); rerender(); };
}
function byId(list, id) { return list.filter(function (x) { return x.id === id; })[0]; }
function formData(f) { var o = {}; Array.prototype.forEach.call(f.elements, function (el) { if (!el.name) return; o[el.name] = el.type === 'checkbox' ? el.checked : el.value; }); return o; }

/* ---------------- actions ---------------- */
var A = {
  mIncome: function () { incomeSheet(); },
  mPer: function () { V.mPer = (V.mPer || 'week') === 'week' ? 'month' : 'week'; V.mOff = 0; rerender(); },
  mOff: function (el) { var n = (V.mOff || 0) + +el.dataset.v; if (n > 0) return; V.mOff = n; rerender(); },
  mSpend: function () { spendSheet(); },
  mMove: function () { moveSheet(); },
  mCat: function (el) { var c = el.dataset.id && S.money.cats.filter(function (x) { return x.id === el.dataset.id; })[0]; catSheet(c); },
  mTx: function (el) { var t = S.money.tx.filter(function (x) { return x.id === el.dataset.id; })[0]; if (t) txSheet(t); },
  jbook: function (el) {
    if (el.classList.contains('opening')) return;
    var calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (calm) { V.jOpen = true; V.jDay = today(); rerender(); return; }
    el.classList.add('opening');
    var r0 = el.querySelector('.under').getBoundingClientRect();
    setTimeout(function () {
      V.jOpen = true; V.jDay = today(); rerender(); window.scrollTo(0, 0);
      var pg = app.querySelector('.dpage'); if (!pg) return;
      var r1 = pg.getBoundingClientRect();
      pg.style.transformOrigin = '0 0'; pg.style.transition = 'none';
      pg.style.transform = 'translate(' + (r0.left - r1.left) + 'px,' + (r0.top - r1.top) + 'px) scale(' + (r0.width / r1.width) + ',' + (r0.height / r1.height) + ')';
      pg.classList.add('morph');
      void pg.offsetWidth;
      pg.style.transition = 'transform .8s cubic-bezier(.5,0,.15,1), border-radius .8s';
      pg.style.transform = 'none';
      setTimeout(function () { pg.classList.remove('morph'); pg.style.transition = ''; pg.style.transform = ''; }, 850);
    }, 1100);
  },
  jclose: function () {
    var pg = app.querySelector('.dpage'), calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
    function show() {
      V.jOpen = false; V.jClosing = !calm; rerender(); window.scrollTo(0, 0); V.jClosing = false;
      var lid = app.querySelector('.book .lid'); if (!lid) return;
      void lid.offsetWidth; requestAnimationFrame(function () { lid.classList.remove('opened'); });
    }
    if (!pg || calm) return show();
    pg.classList.add('leave'); setTimeout(show, 380);
  },
  addPick: function (el) {
    var d = el.dataset.v || today();
    openSheet('Add', '<div class="pick"><button type="button" class="pk ev rp" data-a="addOn" data-t="event" data-v="' + d + '">' + ic('cal', 26) + '<b>Event</b><span>Something at a set time, like a meeting or an appointment</span></button>' +
      '<button type="button" class="pk td rp" data-a="addOn" data-t="task" data-v="' + d + '">' + ic('check', 26) + '<b>To-do</b><span>Something you need to get done</span></button></div>', function () {});
  },
  jday: function (el) { var d = addDays(V.jDay || today(), +el.dataset.v); if (d > today()) return; V.jDay = d; rerender(); },
  jopen: function (el) { V.jDay = el.dataset.v; rerender(); window.scrollTo(0, 0); },
  jprompt: function () { var d = V.jDay || today(), e = S.journal[d] || {}, cur = PROMPTS.indexOf(promptFor(d)); S.journal[d] = Object.assign({}, e, { prompt: (cur + 1 + Math.floor(Math.random() * (PROMPTS.length - 1))) % PROMPTS.length }); save(); rerender(); },
  close: function () { closeSheet(); },
  flip: function () { V.flip = !V.flip; var el = document.querySelector('.flip'); if (el) el.classList.toggle('on', V.flip); },
  keep: function () { var i = cardOfDay(); var k = S.kept.indexOf(i); if (k >= 0) S.kept.splice(k, 1); else S.kept.push(i); save(); toast(k >= 0 ? 'Removed from your cards' : 'Kept in Me › Cards'); rerender(); },
  unkeep: function (el) { S.kept = S.kept.filter(function (x) { return x !== +el.dataset.v; }); save(); rerender(); },
  tab: function (el) { V.planTab = el.dataset.v; rerender(); },
  toggle: function (el) { var it = byId(S.items, el.dataset.id); it.done = !it.done; save(); rerender(); },
  edit: function (el) { var it = byId(S.items, el.dataset.id); itemSheet(it, function (d) { saveItem(it.id, d); }, function () { S.items = S.items.filter(function (x) { return x.id !== it.id; }); save(); rerender(); }); },
  addOn: function (el) { itemSheet({ type: el.dataset.t || 'event', date: el.dataset.v || '' }, function (d) { saveItem(null, d); toast('Added'); }); },
  mon: function (el) { var y = +V.calMonth.slice(0, 4), m = +V.calMonth.slice(5, 7) - 1 + +el.dataset.v; var d = new Date(y, m, 1); V.calMonth = d.getFullYear() + '-' + pad(d.getMonth() + 1); rerender(); },
  day: function (el) { V.toneFrom = dayTone(V.calSel); V.spin = daysBetween(V.calSel, el.dataset.v); V.calSel = el.dataset.v; V.calMonth = V.calSel.slice(0, 7); rerender(); },
  wmode: function (el) { V.wmode = el.dataset.v; V.calMonth = V.calSel.slice(0, 7); rerender(); },
  shift: function (el) {
    var n = +el.dataset.v;
    V.toneFrom = dayTone(V.calSel); if ((V.wmode || 'w') === 'w') { V.spin = 7 * n; V.calSel = addDays(V.calSel, 7 * n); V.calMonth = V.calSel.slice(0, 7); }
    else { var y = +V.calMonth.slice(0, 4), mo = +V.calMonth.slice(5, 7) - 1 + n, d = new Date(y, mo, 1); V.calMonth = d.getFullYear() + '-' + pad(d.getMonth() + 1); var dm = Math.min(+V.calSel.slice(8, 10), new Date(d.getFullYear(), d.getMonth() + 1, 0).getDate()); V.calSel = V.calMonth + '-' + pad(dm); }
    rerender();
  },
  toToday: function () { V.toneFrom = dayTone(V.calSel); V.spin = daysBetween(V.calSel, today()); V.calSel = today(); V.calMonth = today().slice(0, 7); rerender(); },
  itype: function (el) {
    var f = el.closest('form'); f.elements.type.value = el.dataset.v;
    f.querySelectorAll('[data-a="itype"]').forEach(function (b) { b.classList.toggle('on', b === el); });
    f.querySelectorAll('[data-show]').forEach(function (d) { d.classList.toggle('hide', d.dataset.show !== el.dataset.v); });
    var h3 = sheetEl && sheetEl.querySelector('.sh h3'); if (h3 && /^New /.test(h3.textContent)) h3.textContent = el.dataset.v === 'task' ? 'New to-do' : 'New event';
  },
  sheetDel: function () { var fn = sheetEl && sheetEl._onDelete; closeSheet(); if (fn) fn(); },
  paste: function () {
    if (!navigator.clipboard || !navigator.clipboard.readText) { document.getElementById('paste').focus(); toast('Long-press the box and tap Paste'); return; }
    navigator.clipboard.readText().then(function (t) { V.newText = (V.newText ? V.newText + '\n' : '') + t; rerender(); }).catch(function () { document.getElementById('paste').focus(); toast('Long-press the box and tap Paste'); });
  },
  dictate: function () {
    var R = window.SpeechRecognition || window.webkitSpeechRecognition, ta = document.getElementById('paste');
    if (!R) { ta.focus(); toast('Tap the mic on your keyboard to talk'); return; }
    try {
      var r = new R(); r.lang = navigator.language || 'en-US'; r.interimResults = false;
      r.onresult = function (e) { V.newText = (V.newText ? V.newText + '\n' : '') + e.results[0][0].transcript; rerender(); };
      r.onerror = function () { ta.focus(); toast('Tap the mic on your keyboard to talk'); };
      r.start(); toast('Listening…');
    } catch (e) { ta.focus(); toast('Tap the mic on your keyboard to talk'); }
  },
  noImg: function () { V.newImage = null; rerender(); },
  find: function () {
    var ta = document.getElementById('paste'); V.newText = ta ? ta.value : V.newText;
    if (!V.newText.trim() && !V.newImage) { toast('Paste or type something first'); return; }
    V.busy = true; rerender();
    parseText(V.newText.trim(), V.newImage).then(function (r) {
      V.found = r.items.map(function (x) { return Object.assign({ type: 'task', title: '', date: '', time: '', endTime: '', location: '', note: '' }, x); });
      if (r.err) toast('AI is unavailable, used the simple reader');
    }).catch(function (e) { toast(e.message); }).then(function () { V.busy = false; rerender(); });
  },
  editFound: function (el) { var i = +el.dataset.v, x = V.found[i]; itemSheet(x, function (d) { V.found[i] = d; rerender(); }, function () { V.found.splice(i, 1); rerender(); }); },
  dropFound: function (el) { V.found.splice(+el.dataset.v, 1); rerender(); },
  saveFound: function () {
    V.found.forEach(function (x) {
      var d = Object.assign({}, x, { remind: null });
      if (d.type === 'task') { d.period = 'day'; d.key = ''; }
      S.items.push(Object.assign({ id: uid(), done: false, created: Date.now() }, d));
    });
    var n = V.found.length; V.found = null; V.newText = ''; V.newImage = null; save();
    toast('Saved ' + n + (n === 1 ? ' item' : ' items')); location.hash = '#today';
  },
  sess: function (el) { clearInterval(brTimer); startBreath(el.dataset.v); rerender(); },
  tech: function (el) { clearInterval(brTimer); V.br.tech = el.dataset.v; V.br.playing = false; V.br.left = V.br.total; rerender(); },
  play: function () {
    var b = V.br;
    if (b.playing) { b.playing = false; clearInterval(brTimer); }
    else { if (b.left <= 0) b.left = b.total; b.playing = true; b.t0 = Date.now(); b.startLeft = b.left; clearInterval(brTimer); brTimer = setInterval(tickBreath, 250); }
    rerender();
  },
  brDone: function () { var b = V.br, d = S.breath[today()] || {}; markBreath(b.session, !d[b.session]); b.playing = false; clearInterval(brTimer); if (!d[b.session]) toast('Marked as done'); rerender(); },
  pickMood: function (el) { V.moodPick = el.dataset.v; rerender(); },
  saveMood: function () {
    var m = V.moodPick || (S.moods[today()] || {}).mood; if (!m) return;
    S.moods[today()] = { mood: m, note: (document.getElementById('mnote') || {}).value || '', at: Date.now() }; save();
    toast('Checked in'); location.hash = m === 'stressed' ? '#breathe' : '#wellness';
  },
  addPill: function () { pillSheet(); },
  editPill: function (el) { pillSheet(byId(S.pills, el.dataset.id)); },
  takePill: function (el) { var d = today(); S.pillLog[d] = S.pillLog[d] || {}; S.pillLog[d][el.dataset.id] = !S.pillLog[d][el.dataset.id]; V.popped = el.dataset.id; save(); rerender(); setTimeout(function () { V.popped = null; }, 500); },
  addWork: function () { workSheet(); },
  editWork: function (el) { workSheet(byId(S.workouts, el.dataset.id)); },
  addWish: function () { wishSheet(); },
  editWish: function (el) { wishSheet(byId(S.wishes, el.dataset.id)); },
  push: function () {
    if (S.settings.push) { S.settings.push = false; save(); toast('Reminders turned off'); rerender(); return; }
    enablePush().then(function () { toast('Reminders are on'); rerender(); }).catch(function (e) { toast(e.message); });
  },
  testPush: function () { api('/test', { sub: S.settings.sub }).then(function (r) { toast(r.ok ? 'Sent. Check your notifications.' : 'Could not send (' + r.status + ')'); }).catch(function (e) { toast(e.message); }); },
  testServer: function () {
    var f = document.querySelector('[data-f="server"]'); S.settings.workerUrl = f.elements.workerUrl.value.trim(); S.settings.token = f.elements.token.value.trim(); save();
    api('/health').then(function (r) { toast(!r.authed ? 'Wrong app password' : 'Connected'); }).catch(function (e) { toast('Can’t reach the server: ' + e.message); });
  },
  'export': function () {
    var blob = new Blob([JSON.stringify(S, null, 2)], { type: 'application/json' }), a = document.createElement('a');
    a.href = URL.createObjectURL(blob); a.download = 'afaire-backup-' + today() + '.json'; document.body.appendChild(a); a.click(); a.remove();
  },
  wipe: function () { if (!V.wipe) { V.wipe = true; rerender(); return; } localStorage.removeItem(KEY); S = load(); V.wipe = false; toast('All data deleted'); location.hash = '#today'; render(); }
};

/* drag the wheel to pick a day */
var wDrag = null, wNoClick = false;
document.addEventListener('pointerdown', function (e) {
  var whl = e.target.closest && e.target.closest('.wh .whl');
  if (!whl) return;
  var days = whl.querySelector('.days');
  if (!days || days.clientWidth < 70) return;
  wDrag = { x0: e.clientX, y0: e.clientY, x: e.clientX, t: performance.now(), v: 0, off: 0, moved: false, cw: days.clientWidth / 7, bs: days.querySelectorAll('button'), ring: whl.querySelector('.ring'), id: e.pointerId, el: whl };
});
document.addEventListener('pointermove', function (e) {
  var d = wDrag;
  if (!d || e.pointerId !== d.id) return;
  var dx = e.clientX - d.x0;
  if (!d.moved) {
    if (Math.abs(e.clientY - d.y0) > 10 && Math.abs(e.clientY - d.y0) > Math.abs(dx)) { wDrag = null; return; }
    if (Math.abs(dx) < 6) return;
    d.moved = true; try { d.el.setPointerCapture(e.pointerId); } catch (x) {}
  }
  var now = performance.now(), dt = Math.max(1, now - d.t);
  d.v = 0.7 * d.v + 0.3 * ((e.clientX - d.x) / dt); d.x = e.clientX; d.t = now;
  d.off = Math.max(-7, Math.min(7, dx / d.cw));
  d.bs.forEach(function (b) { b.style.transition = 'none'; var st = b.getAttribute('style').replace(/transform:[^;]*;opacity:[^;]*(;filter:[^;]*)?/, wheelPos(+b.dataset.off + d.off)); b.setAttribute('style', st); });
  if (d.ring) d.ring.style.transform = 'rotate(' + (d.off * WH_STEP) + 'deg)';
  e.preventDefault();
});
function wEnd(e) {
  var d = wDrag; wDrag = null;
  if (!d || !d.moved) return;
  if (e.type === 'pointercancel') d.v = 0;
  wNoClick = true; setTimeout(function () { wNoClick = false; }, 60);
  if (performance.now() - d.t > 80) d.v = 0;
  var proj = d.off + Math.max(-1.5, Math.min(1.5, d.v * 60 / d.cw)), n = -Math.max(-7, Math.min(7, Math.round(proj)));
  V.toneFrom = dayTone(V.calSel);
  V.calSel = addDays(V.calSel, n); V.calMonth = V.calSel.slice(0, 7);
  V.spin = d.off + n;
  if (!V.spin) V.spin = 0.0001;
  rerender();
}
document.addEventListener('pointerup', wEnd);
document.addEventListener('pointercancel', wEnd);
document.addEventListener('click', function (e) { if (wNoClick) { e.stopPropagation(); e.preventDefault(); } }, true);
document.addEventListener('click', function (e) {
  var el = e.target.closest('[data-a]');
  if (!el || el.tagName === 'INPUT') return;
  var fn = A[el.dataset.a];
  if (fn) { e.preventDefault(); fn(el, e); }
});
document.addEventListener('change', function (e) {
  var el = e.target;
  if (el.dataset.a === 'img' && el.files && el.files[0]) {
    resizeImage(el.files[0], 1400).then(function (url) { V.newImage = url; rerender(); }).catch(function () { toast('Could not read that picture'); });
  }
  if (el.dataset.a === 'import' && el.files && el.files[0]) {
    el.files[0].text().then(function (t) {
      var d = JSON.parse(t); if (!d || !d.items) throw new Error();
      localStorage.setItem(KEY, JSON.stringify(d)); S = load(); save(); toast('Restored'); render();
    }).catch(function () { toast('That file isn’t an Afaire backup'); });
  }
});
var lastW = innerWidth > 760 ? 2 : 1;
window.addEventListener('resize', function () { var w = innerWidth > 760 ? 2 : 1; if (w !== lastW) { lastW = w; render.keep = true; render(); } });
var jTimer = null;
document.addEventListener('input', function (e) {
  if (e.target.hasAttribute && e.target.hasAttribute('data-split')) {
    var sp = splitIncome(Math.max(0, +e.target.value || 0));
    document.querySelectorAll('[data-pc]').forEach(function (r) { var v = sp[r.dataset.pc] || 0; r.querySelector('[data-pv]').textContent = baht(v); if (r.dataset.pc === '_un') r.classList.toggle('hide', !v); });
    return;
  }
  var d = e.target.dataset.j;
  if (!d) return;
  var t = e.target.value, el = document.getElementById('jsaved');
  if (el) el.textContent = '…';
  clearTimeout(jTimer);
  jTimer = setTimeout(function () {
    S.journal[d] = Object.assign({}, S.journal[d] || {}, { text: t, at: Date.now() });
    if (!t.trim() && S.journal[d].prompt == null) delete S.journal[d];
    try { localStorage.setItem(KEY, JSON.stringify(S)); } catch (x) {}
    if (el) el.textContent = t.trim() ? 'Saved' : '';
  }, 500);
});
document.addEventListener('submit', function (e) {
  var f = e.target, kind = f.dataset.f; if (!kind) return;
  e.preventDefault();
  var d = formData(f);
  if (kind === 'sheet') { if (sheetSubmit && sheetSubmit(d) === false) { toast('Please check the details'); return; } closeSheet(); return; }
  if (kind === 'quick') {
    var title = (d.t || '').trim(); if (!title) return;
    var p = V.planTab, parsed = parseLine(title);
    S.items.push({ id: uid(), type: 'task', title: parsed.title || title, date: p === 'day' ? (parsed.date || today()) : parsed.date, time: parsed.time, period: p, key: p === 'day' ? '' : periodKey(p), note: '', done: false, remind: null, created: Date.now() });
    save(); rerender(); var q = document.getElementById('qt'); if (q) q.focus();
    if (p === 'day' && parsed.date && parsed.date !== today()) toast('Added for ' + relDay(parsed.date));
  }
  if (kind === 'sleep') { S.sleep[today()] = { bed: d.bed, wake: d.wake }; save(); toast('Saved'); rerender(); }
  if (kind === 'prefs') {
    S.settings.eventRemind = +d.eventRemind; S.settings.breathRemind = !!d.breathRemind;
    SESSIONS.forEach(function (s) { if (d['bt_' + s[0]]) S.settings.breathTimes[s[0]] = d['bt_' + s[0]]; });
    save(); toast('Saved'); rerender();
  }
  if (kind === 'server') { S.settings.workerUrl = d.workerUrl.trim().replace(/\/+$/, ''); S.settings.token = d.token.trim(); save(); toast('Saved'); rerender(); }
});

function resizeImage(file, max) {
  return new Promise(function (res, rej) {
    var img = new Image(), url = URL.createObjectURL(file);
    img.onload = function () {
      var k = Math.min(1, max / Math.max(img.width, img.height)), c = document.createElement('canvas');
      c.width = Math.round(img.width * k); c.height = Math.round(img.height * k);
      c.getContext('2d').drawImage(img, 0, 0, c.width, c.height); URL.revokeObjectURL(url);
      res(c.toDataURL('image/jpeg', .82));
    };
    img.onerror = rej; img.src = url;
  });
}

/* ---------------- start ---------------- */
var APP_VERSION = '3.8';
if ('serviceWorker' in navigator) {
  var swReg = null, reloaded = false;
  navigator.serviceWorker.register('sw.js').then(function (r) { swReg = r; r.update(); }).catch(function () {});
  navigator.serviceWorker.addEventListener('controllerchange', function () { if (reloaded) return; reloaded = true; location.reload(); });
  document.addEventListener('visibilitychange', function () { if (!document.hidden && swReg) swReg.update(); });
}
document.addEventListener('visibilitychange', function () { if (!document.hidden) { syncReminders(); if (route !== 'breathe') rerender(); } });
go();
syncReminders();
