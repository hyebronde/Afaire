/* Afaire views: each returns HTML for #app */
'use strict';

var ICON = {
  wallet: '<path d="M4 7.5A2.5 2.5 0 0 1 6.5 5H18v3"/><rect x="4" y="7.5" width="16" height="12" rx="2.5"/><path d="M16 13.5h.01"/>',
  swap: '<path d="M7 4 4 7l3 3"/><path d="M4 7h13"/><path d="M17 20l3-3-3-3"/><path d="M20 17H7"/>',
  minus: '<path d="M5 12h14"/>',
  book: '<path d="M5 4.5A1.5 1.5 0 0 1 6.5 3H19v15H6.5A1.5 1.5 0 0 0 5 19.5z"/><path d="M5 19.5A1.5 1.5 0 0 0 6.5 21H19v-3"/><path d="M9 7.5h6"/>',
  sun: '<circle cx="12" cy="12" r="4"/><path d="M12 2.5v2M12 19.5v2M2.5 12h2M19.5 12h2"/>',
  plan: '<circle cx="5.5" cy="7" r="1.5"/><circle cx="5.5" cy="12" r="1.5"/><circle cx="5.5" cy="17" r="1.5"/><path d="M10 7h10M10 12h10M10 17h6"/>',
  plus: '<path d="M12 5v14M5 12h14"/>',
  leaf: '<path d="M5 19c0-8 5-13 14-14-1 9-6 14-14 14z"/><path d="M5 19l7-7"/>',
  me: '<circle cx="12" cy="9" r="3.5"/><path d="M5 19.5c1.5-3.2 4-4.8 7-4.8s5.5 1.6 7 4.8"/>',
  cal: '<rect x="3.5" y="5" width="17" height="15.5" rx="4"/><path d="M3.5 10h17M8 3v3.5M16 3v3.5"/>',
  back: '<path d="M19 12H5M11 6l-6 6 6 6"/>',
  left: '<path d="M15 5l-7 7 7 7"/>', chev: '<path d="M9 5l7 7-7 7"/>',
  check: '<path d="M5 12.5l5 4.5 9-10"/>',
  wind: '<path d="M3 9h11a3 3 0 1 0-3-3"/><path d="M3 14h15a3 3 0 1 1-3 3"/>',
  moon: '<path d="M19 14.5A7.5 7.5 0 0 1 9.5 5a7.5 7.5 0 1 0 9.5 9.5z"/>',
  pill: '<rect x="3" y="8.5" width="18" height="7" rx="3.5" transform="rotate(-35 12 12)"/><path d="M9.7 8.7l4.6 6.6"/>',
  run: '<circle cx="14" cy="4.5" r="1.8"/><path d="M9 21l2.5-5.5L14 17v4M6 12l3-3.5 4 1.5 2.5 3 3 .5M11.5 15.5L13 10"/>',
  spark: '<path d="M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z"/>',
  gear: '<circle cx="12" cy="12" r="3"/><path d="M12 3.5v2M12 18.5v2M3.5 12h2M18.5 12h2M6 6l1.4 1.4M16.6 16.6L18 18M18 6l-1.4 1.4M7.4 16.6L6 18"/>',
  bell: '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20.5a2 2 0 0 0 4 0"/>',
  cards: '<rect x="4" y="6" width="11" height="15" rx="2.5" transform="rotate(-8 9.5 13.5)"/><rect x="9" y="3.5" width="11" height="15" rx="2.5"/>',
  paste: '<rect x="6" y="4.5" width="12" height="16" rx="3"/><rect x="9" y="3" width="6" height="3.5" rx="1.5"/>',
  photo: '<rect x="3.5" y="5" width="17" height="14" rx="4"/><circle cx="9" cy="10" r="1.8"/><path d="M20.5 16L15 11l-8 8"/>',
  mic: '<rect x="9" y="3.5" width="6" height="11" rx="3"/><path d="M5.5 11.5a6.5 6.5 0 0 0 13 0M12 18v2.5"/>',
  play: '<path d="M8 5.5v13l10-6.5z"/>', pause: '<path d="M9 6v12M15 6v12"/>',
  x: '<path d="M6 6l12 12M18 6L6 18"/>', trash: '<path d="M4.5 7h15M9 7V4.5h6V7M6.5 7l1 13h9l1-13"/>',
  heart: '<path d="M12 20s-7.5-4.6-7.5-10.2A4.3 4.3 0 0 1 12 7a4.3 4.3 0 0 1 7.5 2.8C19.5 15.4 12 20 12 20z"/>',
  wave: '<path d="M3 10c3 0 3 3 6 3s3-3 6-3 3 3 6 3M3 15c3 0 3 3 6 3s3-3 6-3 3 3 6 3"/>',
  ext: '<path d="M14 4h6v6M20 4l-9 9M18 14v5a1.5 1.5 0 0 1-1.5 1.5h-11A1.5 1.5 0 0 1 4 19V7.5A1.5 1.5 0 0 1 5.5 6H10"/>',
  dl: '<path d="M12 4v11M7 10l5 5 5-5M5 20h14"/>'
};
function ic(n, size, extra) { return '<svg class="i" viewBox="0 0 24 24" aria-hidden="true" style="width:' + (size || 22) + 'px;height:' + (size || 22) + 'px' + (extra ? ';' + extra : '') + '">' + ICON[n] + '</svg>'; }
function topbar(title, back, right) {
  return '<div class="top">' + (back ? '<a class="circle glass rp" href="#' + back + '" aria-label="Back">' + ic('back', 20) + '</a>' : '') + '<h1>' + title + '</h1>' + (right || '') + '</div>';
}
function ck(on) { return '<span class="ck' + (on ? ' on' : '') + '">' + ic('check') + '</span>'; }
function big(v, u) { return '<span class="big">' + v + (u ? '<small>' + u + '</small>' : '') + '</span>'; }

var V = { planTab: 'day', calMonth: today().slice(0, 7), calSel: today(), flip: false, newText: '', newImage: null, found: null, br: null, moodPick: null, busy: false, wmode: 'w' };
var MOODS = [['calm', 'Calm'], ['happy', 'Happy'], ['excited', 'Excited'], ['stressed', 'Stressed']];
var MOOD_DOT = { calm: 'a-sky', happy: 'a-gold', excited: 'a-coral', stressed: 'a-violet' };
var MOOD_TINT = { calm: '#BFDDEB', happy: '#FFD9A0', excited: '#FFB5A8', stressed: '#D4C9F5' };

/* ---------------- Today (planner first) ---------------- */
function monthGrid(small) {
  var mk = V.calMonth, y = +mk.slice(0, 4), m = +mk.slice(5, 7) - 1, first = new Date(y, m, 1), t = today();
  var start = (first.getDay() + 6) % 7, days = new Date(y, m + 1, 0).getDate();
  var h = '<div class="cal' + (small ? ' sm' : '') + '">' + ['M', 'T', 'W', 'T', 'F', 'S', 'S'].map(function (d) { return '<span class="dw">' + d + '</span>'; }).join('');
  for (var i = 0; i < start; i++) h += '<span></span>';
  for (var d = 1; d <= days; d++) {
    var s = y + '-' + pad(m + 1) + '-' + pad(d), its = itemsOn(s), cls = s === t ? 'today' : its.some(function (x) { return x.type === 'task' && !x.done; }) ? 'tk' : its.length ? 'ev' : '';
    h += '<button class="rp ' + cls + (s === V.calSel ? ' sel' : '') + '" data-a="day" data-v="' + s + '" aria-label="' + MONTHS[m] + ' ' + d + (its.length ? ', ' + its.length + ' items' : '') + '">' + d + '<small>' + (small ? (its.length ? '•' : '') : (its.length || '')) + '</small></button>';
  }
  return h + '</div>';
}
function agendaRows(s) {
  var list = itemsOn(s), h = '';
  if (!list.length) return '<div class="empty">Nothing planned</div>';
  list.forEach(function (x) {
    var bar = x.type === 'task' ? '' : '<i class="evbar' + (x.time && x.time >= '18:00' ? ' eve' : '') + '"></i>';
    h += '<div class="row' + (x.done ? ' done' : '') + '" style="min-height:52px">' + (x.type === 'task' ? '<button class="rp" data-a="toggle" data-id="' + x.id + '" aria-pressed="' + !!x.done + '" aria-label="Done">' + ck(x.done) + '</button>' : bar) +
      '<span style="width:44px;font-size:14px;font-weight:300">' + (x.time || (x.type === 'task' ? 'Task' : 'All day')) + '</span><button class="b" data-a="edit" data-id="' + x.id + '" style="text-align:left"><span class="t1" style="font-size:15px">' + esc(x.title) + '</span>' + (x.location ? '<span class="t2">' + esc(x.location) + '</span>' : '') + '</button></div>';
  });
  return h;
}
function evRows(evs) {
  return evs.map(function (x) {
    return '<button class="row rp" data-a="edit" data-id="' + x.id + '" style="min-height:52px"><i class="evbar' + (x.time && x.time >= '18:00' ? ' eve' : '') + '"></i><span style="width:52px;font-size:14px;font-weight:300">' + (x.time || 'All day') + '</span><span class="b"><span class="t1" style="font-size:15px">' + esc(x.title) + '</span>' + (x.location ? '<span class="t2">' + esc(x.location) + '</span>' : '') + '</span></button>';
  }).join('');
}
function taskRows(tasks) {
  return tasks.map(function (x) {
    return '<div class="row' + (x.done ? ' done' : '') + '" style="min-height:52px"><button class="rp" data-a="toggle" data-id="' + x.id + '" aria-pressed="' + !!x.done + '" aria-label="Done">' + ck(x.done) + '</button><button class="b" data-a="edit" data-id="' + x.id + '" style="text-align:left;display:flex;align-items:center;gap:8px"><span class="t1" style="flex:1;min-width:0">' + esc(x.title) + '</span>' + (x.time || x.note ? '<span class="t2" style="flex:none;max-width:40%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">' + esc(x.time || x.note) + '</span>' : '') + '</button></div>';
  }).join('');
}
function viewToday() {
  var t = today(), sel = V.calSel, sd = parseYmd(sel), mode = 'w', dn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  var has = function (d) { return itemsOn(d).length > 0; };
  var h = '<div class="duo"><div class="pa"><section class="wh" aria-label="Calendar" style="' + toneStyle(dayTone(sel)) + '">';
  h += '<div class="hd"><span class="rl">' + (sel === t ? 'Today' : relDay(sel)) + ' · ' + sd.getFullYear() + '</span>' + (sel !== t ? '<button class="tb rp" data-a="toToday">Back to today</button>' : '') + '<button class="ib rp" data-a="toToday" aria-label="Go to today">' + ic('cal', 20) + '</button></div>';
  if (mode === 'w') {
    h += '<div class="big"><span>' + MONTHS[sd.getMonth()] + '</span><span>' + sd.getDate() + '</span></div>';
    var wd = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    h += '<div class="whl"><div class="arc" style="top:50px;height:66px;border-top:1px solid rgba(255,255,255,.3)"></div><div class="ring"></div><div class="days">';
    for (var i = -5; i <= 5; i++) {
      var d = addDays(sel, i), dd = parseYmd(d);
      h += '<button class="rp' + (d === sel ? ' on' : '') + (d === t ? ' td' : '') + '" data-a="day" data-v="' + d + '" data-off="' + i + '" aria-label="' + fmtLong(d) + '"' + (Math.abs(i) > 3 ? ' tabindex="-1" aria-hidden="true"' : '') + ' style="' + wheelPos(i) + '"><span class="l">' + wd[dd.getDay()] + '</span><span class="n">' + dd.getDate() + '</span><i class="dot' + (has(d) ? ' y' : '') + '"></i></button>';
    }
    h += '</div></div>';
  } else {
    var y = +V.calMonth.slice(0, 4), m = +V.calMonth.slice(5, 7) - 1, first = new Date(y, m, 1), st = (first.getDay() + 6) % 7, days = new Date(y, m + 1, 0).getDate();
    h += '<div class="big s"><span>' + MONTHS[m] + '</span><span>' + (V.calMonth === sel.slice(0, 7) ? sd.getDate() : y) + '</span></div>';
    h += '<div class="mg dn">' + dn.map(function (x) { return '<span>' + x + '</span>'; }).join('') + '</div><div class="mg">';
    for (var k = 0; k < st; k++) h += '<span></span>';
    for (var n = 1; n <= days; n++) {
      var s2 = y + '-' + pad(m + 1) + '-' + pad(n);
      h += '<button class="rp' + (s2 === sel ? ' on' : '') + (s2 === t ? ' td' : '') + '" data-a="day" data-v="' + s2 + '" aria-label="' + fmtLong(s2) + '"><span>' + n + '</span><i class="' + (has(s2) ? 'y' : '') + '"></i></button>';
    }
    h += '</div>';
  }
  h += '<div class="ft"><div class="nv"><button class="rp" data-a="shift" data-v="-1" aria-label="' + (mode === 'w' ? 'Previous week' : 'Previous month') + '">' + ic('left', 18) + '</button><button class="rp" data-a="shift" data-v="1" aria-label="' + (mode === 'w' ? 'Next week' : 'Next month') + '">' + ic('chev', 18) + '</button></div>' +
    '<button class="ne rp" data-a="addOn" data-v="' + sel + '">' + ic('plus', 18, 'stroke-width:2') + 'New event</button></div></section>'
  h += '</div><div class="pb">';
  var list = itemsOn(sel), tasks = list.filter(function (x) { return x.type === 'task'; }), evs = list.filter(function (x) { return x.type !== 'task'; });
  var left = tasks.filter(function (x) { return !x.done; }).length;
  h += '<div class="tl sch"><div class="th"><span class="hh">' + ic('cal', 17) + 'Events</span><span class="tr"><small>' + (evs.length ? evs.length + (evs.length === 1 ? ' event' : ' events') : '') + '</small><button class="pl rp" data-a="addOn" data-t="event" data-v="' + sel + '" aria-label="Add event">' + ic('plus', 16, 'stroke-width:2.2') + '</button></span></div>' + (evs.length ? evRows(evs) : '<div class="row empty" style="min-height:0">No events</div>') + '</div>';
  h += '<div class="tl todo"><div class="th"><span class="hh">' + ic('check', 17) + 'To-do</span><span class="tr"><small>' + (tasks.length ? left + ' left' : '') + '</small><button class="pl rp" data-a="addOn" data-t="task" data-v="' + sel + '" aria-label="Add to-do">' + ic('plus', 16, 'stroke-width:2.2') + '</button></span></div>' + (tasks.length ? taskRows(tasks) : '<div class="row empty" style="min-height:0">Nothing to do</div>') + '</div>';
  return h + '</div></div>';
}
var WH_STEP = 5.6, WH_R = 520;
function wheelPos(o) {
  var a = Math.abs(o);
  var op = a > 3.6 ? 0 : (1 - Math.min(a, 3) * .13) * (a > 3 ? 1 - (a - 3) / .6 : 1);
  return 'transform:rotate(' + (o * WH_STEP).toFixed(3) + 'deg);opacity:' + op.toFixed(3) + ';filter:blur(' + Math.min(3.5, a * a * .22 + a * .35).toFixed(2) + 'px)';
}
function dayTone(d) {
  var n = Math.round((parseYmd(d) - new Date(2026, 0, 1)) / 864e5);
  return { h: Math.round(16 * Math.sin(n * .45) + 7 * Math.sin(n * 1.3)), s: +(1 + .28 * Math.sin(n * .7 + 1)).toFixed(2), b: +(1 + .07 * Math.sin(n * .9)).toFixed(2) };
}
function toneStyle(t) { return '--h:' + t.h + 'deg;--s:' + t.s + ';--b:' + t.b; }
function viewPlan() {
  var p = V.planTab, key = periodKey(p), list = tasksFor(p, key), t = today();
  var titles = { day: fmtLong(t), week: fmtMD(mondayOf(t)) + ' – ' + fmtMD(addDays(mondayOf(t), 6)), month: MONTHS[+t.slice(5, 7) - 1], year: t.slice(0, 4) };
  var ph = { day: 'Add a task for today', week: 'Add a task for this week', month: 'Add a task for this month', year: 'Add a goal for this year' };
  var h = '<div class="duo"><div class="pa">';
  h += planMonth();
  h += '</div><div class="pb">';
  h += '<div class="label mt16 pbt" style="font-size:17px;color:var(--ink)"><span class="hh">' + ic('check', 17) + 'To-do list</span></div>';
  h += '<div class="seg glass">' + ['day', 'week', 'month', 'year'].map(function (k) { return '<button class="rp' + (k === p ? ' on' : '') + '" data-a="tab" data-v="' + k + '" aria-pressed="' + (k === p) + '">' + k.charAt(0).toUpperCase() + k.slice(1) + '</button>'; }).join('') + '</div>';
  h += '<form class="quick glass mt" data-f="quick"><label class="sr" for="qt">New task</label><input id="qt" name="t" placeholder="' + ph[p] + '" autocomplete="off" enterkeyhint="done"><button class="circle dark rp" style="width:44px;height:44px" aria-label="Add task">' + ic('plus', 20, 'stroke-width:2') + '</button></form>';
  var left = list.filter(function (x) { return !x.done; }).length;
  h += '<div class="label"><span>' + titles[p] + '</span><span>' + left + ' left</span></div>';
  h += '<div class="glass list">';
  if (!list.length) h += '<div class="empty">Nothing here yet. Add something above.</div>';
  list.forEach(function (x) {
    var sub = [x.time, x.date && x.date < t && !x.done ? 'From ' + relDay(x.date) : '', x.note].filter(Boolean).join(' · ');
    h += '<div class="row' + (x.done ? ' done' : '') + '"><button class="rp" data-a="toggle" data-id="' + x.id + '" aria-pressed="' + !!x.done + '" aria-label="Done">' + ck(x.done) + '</button><button class="b" data-a="edit" data-id="' + x.id + '"><span class="t1">' + esc(x.title) + '</span>' + (sub ? '<span class="t2">' + esc(sub) + '</span>' : '') + '</button></div>';
  });
  return h + '</div></div></div>';
}

var MONTH_TONES = [['#1E2F6B', '#2A2050', '#7FA0E0', '#A7C0EA'], ['#6B2440', '#4A1A35', '#E08AA8', '#D9A0C0'], ['#23432F', '#1A3326', '#9CC3AE', '#C2D9A8'], ['#7A3A3A', '#5A2B3A', '#F0A890', '#F2C2C8'],
  ['#6E3A20', '#5A281E', '#E0965A', '#D68C50'], ['#134A50', '#1A3A48', '#6FC0C0', '#A0D8C8'], ['#4A1A5A', '#351848', '#C77AD0', '#9A80E0'], ['#6A4A10', '#5A3A18', '#E8C060', '#D8A040'],
  ['#3E4220', '#2E3218', '#B8B878', '#C8A868'], ['#6A2A12', '#4A2010', '#E07A40', '#C8603A'], ['#4A2A40', '#382030', '#C08AA8', '#A890C8'], ['#1E3A2A', '#4A1A20', '#8FB39D', '#D07070']];
function planMonth() {
  var mk = V.calMonth, y = +mk.slice(0, 4), m = +mk.slice(5, 7) - 1, first = new Date(y, m, 1), t = today(), sel = V.calSel;
  var st = first.getDay(), days = new Date(y, m + 1, 0).getDate();
  var h = '<section class="pm" aria-label="Month">';
  h += '<div class="pmh"><div><div class="py">' + y + '</div><h1 class="pmo">' + MONTHS[m] + '</h1></div><div class="pmr"><div class="pn">' + (m + 1) + '</div><div class="pnv"><button class="rp" data-a="mon" data-v="-1" aria-label="Previous month">' + ic('left', 16) + '</button><button class="rp" data-a="mon" data-v="1" aria-label="Next month">' + ic('chev', 16) + '</button></div></div></div>';
  h += '<div class="pmb"><i class="blob" style="--c1:' + MONTH_TONES[m][0] + ';--c2:' + MONTH_TONES[m][1] + ';--c3:' + MONTH_TONES[m][2] + ';--c4:' + MONTH_TONES[m][3] + '"></i><div class="pg">' + ['Sun', 'Mon', 'Tues', 'Wed', 'Thur', 'Fri', 'Sat'].map(function (x) { return '<span class="pd">' + x + '</span>'; }).join('');
  for (var k = 0; k < st; k++) h += '<span></span>';
  for (var n = 1; n <= days; n++) {
    var s = y + '-' + pad(m + 1) + '-' + pad(n), its = itemsOn(s), lab = its.length ? its[0].title : '';
    h += '<button class="rp' + (its.length ? ' has' : '') + (s === t ? ' td' : '') + (s === sel ? ' on' : '') + '" data-a="day" data-v="' + s + '" aria-label="' + fmtLong(s) + (its.length ? ', ' + its.length + ' planned' : '') + '"><b>' + n + '</b><small>' + esc(lab) + '</small></button>';
  }
  h += '</div></div></section>';
  var list = itemsOn(sel);
  var evs = list.filter(function (x) { return x.type !== 'task'; }), tks = list.filter(function (x) { return x.type === 'task'; });
  h += '<div class="label mt16"><span>' + (sel === t ? 'Today · ' : '') + fmtLong(sel) + '</span></div>';
  h += '<div class="tl sch"><div class="th"><span class="hh">' + ic('cal', 17) + 'Events</span><button class="chip rp" data-a="addOn" data-t="event" data-v="' + sel + '">' + ic('plus', 14, 'stroke-width:2.2') + 'Event</button></div>' + (evs.length ? evRows(evs) : '<div class="row empty" style="min-height:0">No events</div>') + '</div>';
  return h;
}

/* ---------------- Calendar ---------------- */
function viewCalendar() {
  var mk = V.calMonth, y = +mk.slice(0, 4), m = +mk.slice(5, 7) - 1, first = new Date(y, m, 1), t = today();
  var start = (first.getDay() + 6) % 7, days = new Date(y, m + 1, 0).getDate();
  var h = topbar(MONTHS[m] + ' <small>' + y + '</small>', 'plan', '<div style="display:flex;gap:6px"><button class="circle glass rp" style="width:44px;height:44px" data-a="mon" data-v="-1" aria-label="Previous month">' + ic('left', 18) + '</button><button class="circle glass rp" style="width:44px;height:44px" data-a="mon" data-v="1" aria-label="Next month">' + ic('chev', 18) + '</button></div>');
  h = h.replace('<h1>', '<h1 style="font-size:28px">');
  h += '<div class="glass mt16" style="padding:14px 10px 12px">' + monthGrid(false).replace(/<\/div>$/, '');
  h += '</div><div class="legend"><span><i style="background:rgba(143,179,157,.8)"></i>Events</span><span><i style="background:rgba(200,110,120,.8)"></i>Task due</span><span><i style="background:var(--lime)"></i>Today</span></div></div>';
  var sel = itemsOn(V.calSel);
  h += '<div class="glass list mt"><div class="label" style="margin:6px 10px 4px"><span>' + (V.calSel === t ? 'Today · ' : '') + fmtLong(V.calSel) + '</span><button class="chip rp" data-a="addOn" data-v="' + V.calSel + '">' + ic('plus', 14, 'stroke-width:2.2') + 'Add</button></div>';
  if (!sel.length) h += '<div class="empty">Nothing planned</div>';
  sel.forEach(function (x) {
    h += '<button class="row rp' + (x.done ? ' done' : '') + '" data-a="edit" data-id="' + x.id + '"><span style="width:48px;font-weight:300">' + (x.time || (x.type === 'task' ? 'Task' : 'All day')) + '</span><span class="b"><span class="t1" style="font-size:15px">' + esc(x.title) + '</span>' + (x.location ? '<span class="t2">' + esc(x.location) + '</span>' : '') + '</span></button>';
  });
  return h + '</div>';
}

/* ---------------- New ---------------- */
function viewMe() {
  var h = topbar('Me', null, '<a class="circle glass rp" href="#settings" aria-label="Settings">' + ic('gear', 20) + '</a>');
  var wk = addDays(today(), -6), done = S.items.filter(function (x) { return x.type === 'task' && x.done; }).length, open = S.items.filter(function (x) { return x.type === 'task' && !x.done; }).length;
  var jn = Object.keys(S.journal || {}).filter(function (k) { return (S.journal[k].text || '').trim(); }).length;
  h += '<div class="duo"><div class="pa"><div class="stats"><div class="glass st"><b>' + open + '</b><span>Tasks to do</span></div><div class="glass st"><b>' + done + '</b><span>Tasks done</span></div><div class="glass st"><b>' + jn + '</b><span>Journal days</span></div></div></div><div class="pb">';
  function mrow(href, icon, label, val) { return '<a class="row rp" href="#' + href + '" style="min-height:52px">' + ic(icon, 20) + '<span class="b" style="font-size:15.5px">' + label + '</span><span class="sub" style="margin:0">' + val + '</span>' + ic('chev', 16) + '</a>'; }
  h += '<div class="glass list mt16">' + mrow('journal', 'book', 'Journal', jn ? jn + (jn === 1 ? ' day' : ' days') : '') + mrow('settings', 'bell', 'Reminders', S.settings.push ? 'On' : 'Off') + mrow('settings', 'gear', 'Settings', '') + '</div></div></div>';
  return h;
}

/* ---------------- Journal ---------------- */
var PROMPTS = ['What made you smile today?', 'What are you grateful for right now?', 'What went well today?', 'What drained your energy today, and what gave it back?', 'Who did you enjoy talking to today?', 'What did you learn today?', 'What is one thing you’d like to remember about today?',
  'How did your body feel today?', 'What would make tomorrow a good day?', 'What are you proud of this week?', 'What’s on your mind that you haven’t said out loud?', 'Where did you feel most like yourself today?', 'What small thing did you do for yourself today?', 'What surprised you today?',
  'What is something you’re looking forward to?', 'What did you let go of today?', 'What would you tell yourself from this morning?', 'Which moment today felt calm?', 'What do you need more of this week?', 'What did you do today that future you will thank you for?', 'What made today different from yesterday?',
  'What are you worried about, and what can you actually control?', 'Who or what made your day easier?', 'What’s one kind thing you noticed today?', 'Describe today in three words.', 'What would you do again tomorrow?', 'What would you do differently?', 'What did you eat that you really enjoyed?',
  'What song, show or book stayed with you today?', 'What felt hard today, and how did you handle it?'];
function promptFor(d) { var e = (S.journal || {})[d]; if (e && e.prompt != null) return PROMPTS[e.prompt % PROMPTS.length]; var n = Math.round((parseYmd(d) - new Date(2026, 0, 1)) / 864e5); return PROMPTS[((n * 7) % PROMPTS.length + PROMPTS.length) % PROMPTS.length]; }
function viewJournal() {
  var d = V.jDay || today(), t = today(), e = (S.journal || {})[d] || {}, h = topbar('Journal');
  var n = Object.keys(S.journal || {}).filter(function (k) { return (S.journal[k].text || '').trim(); }).length;
  if (!V.jOpen) {
    var dd = parseYmd(t);
    h += '<div class="bookwrap"><button class="book rp" data-a="jbook" aria-label="Open your diary">' +
      '<i class="pp p3"></i><i class="pp p2"></i><i class="tab"></i><i class="under"></i>' +
      '<span class="lid' + (V.jClosing ? ' opened' : '') + '"><span class="cin"></span><span class="cv"><i class="spine"></i>' +
      '<svg class="clip" viewBox="0 0 24 70" aria-hidden="true"><path d="M8 66V12a5 5 0 0 1 10 0v46a8 8 0 0 1-16 0V18" fill="none" stroke="#C9CED2" stroke-width="2.2" stroke-linecap="round"/></svg>' +
      '<svg class="binder" viewBox="0 0 64 44" aria-hidden="true"><rect x="34" y="6" width="28" height="32" rx="3" fill="#15181A"/><rect x="34" y="6" width="28" height="5" rx="2" fill="#2A2F33"/><path d="M36 12C24 10 8 12 4 20s8 12 32 10" fill="none" stroke="#C9CED2" stroke-width="2.2"/><path d="M36 34C22 34 8 30 6 24" fill="none" stroke="#9AA1A6" stroke-width="2"/></svg>' +
      '<span class="ct"><b>DIARY ' + String(dd.getFullYear()).slice(2) + '</b><small>DAILY JOURNAL</small><small>' + MONTHS[dd.getMonth()].toUpperCase() + ' · ' + dd.getFullYear() + '</small></span>' +
      '<span class="cb"><small>' + (n ? n + (n === 1 ? ' PAGE WRITTEN' : ' PAGES WRITTEN') : 'WRITE IT DOWN') + '</small><em>afaire</em></span></span></span></button>' +
      '<p class="bh">Tap to open</p></div>';
    return h;
  }
  h += '<div class="duo rev"><div class="pa"><section class="dpage"><div class="jh"><button class="rp" data-a="jday" data-v="-1" aria-label="Previous day">' + ic('left', 16) + '</button><span>' + (d === t ? 'Today · ' : '') + fmtLong(d) + '</span><button class="rp" data-a="jday" data-v="1" aria-label="Next day"' + (d >= t ? ' disabled' : '') + '>' + ic('chev', 16) + '</button></div>';
  h += '<textarea class="jt" data-j="' + d + '" placeholder="Dear diary…" aria-label="Diary entry">' + esc(e.text || '') + '</textarea><div class="js" id="jsaved">' + (e.text ? 'Saved' : '') + '</div></section>';
  h += '</div><div class="pb"><button class="jclose glass rp" data-a="jclose">' + ic('book', 18) + 'Close diary</button>';
  var past = Object.keys(S.journal || {}).filter(function (k) { return k !== d && (S.journal[k].text || '').trim(); }).sort().reverse();
  if (past.length) {
    h += '<div class="label mt16"><span>Past pages</span><span>' + past.length + '</span></div><div class="glass list">';
    past.slice(0, 60).forEach(function (k) { var x = S.journal[k].text.trim(); h += '<button class="row rp" data-a="jopen" data-v="' + k + '" style="min-height:58px"><span class="b"><span class="t1">' + fmtLong(k) + '</span><span class="t2" style="white-space:nowrap;overflow:hidden;text-overflow:ellipsis;display:block">' + esc(x.split('\n')[0]) + '</span></span>' + ic('chev', 16) + '</button>'; });
    h += '</div>';
  }
  return h + '</div></div>';
}

/* ---------------- Money ---------------- */
function viewMoney() {
  var M = S.money, bal = moneyBal(), t = today(), mk = t.slice(0, 7);
  var total = Object.keys(bal).reduce(function (s, k) { return s + bal[k]; }, 0);
  var inM = 0, outM = 0;
  M.tx.forEach(function (x) { if (x.date.slice(0, 7) !== mk) return; if (x.type === 'in') inM += x.amt; if (x.type === 'out') outM += x.amt; });
  var h = topbar('Money', null, '<a class="circle glass rp" href="#settings" aria-label="Settings">' + ic('gear', 20) + '</a>');
  h += '<div class="duo"><div class="pa"><section class="mtot"><small>Total balance</small><b>' + baht(total) + '</b><div class="mio"><span>' + ic('plus', 13, 'stroke-width:2.4') + 'In this month <em>' + baht(inM) + '</em></span><span>' + ic('minus', 13, 'stroke-width:2.4') + 'Out this month <em>' + baht(outM) + '</em></span></div>' +
    '<div class="mact"><button class="rp" data-a="mIncome">' + ic('plus', 18, 'stroke-width:2.2') + 'Income</button><button class="rp" data-a="mSpend">' + ic('minus', 18, 'stroke-width:2.2') + 'Spend</button><button class="rp" data-a="mMove">' + ic('swap', 18) + 'Move</button></div></section>';
  h += weekSpend();
  var pct = M.cats.reduce(function (s, c) { return s + (+c.pct || 0); }, 0);
  h += '<div class="label mt16"><span>Categories</span><span>' + (M.cats.length ? pct + '% of income split' : '') + '</span></div>';
  if (!M.cats.length) h += '<div class="glass" style="padding:22px 20px;text-align:center"><p style="margin:0 0 6px;font-size:17px">Set up your categories</p><p class="sub" style="margin:0 0 14px">Make a pot for each thing you save or spend on, like Bills, Savings or Fun, and choose how much of each income goes in.</p><button class="pill dark rp" data-a="mCat">' + ic('plus', 18, 'stroke-width:2.2') + 'Add a category</button></div>';
  M.cats.forEach(function (c) {
    var b = bal[c.id] || 0, g = +c.goal || 0, p = g ? Math.max(0, Math.min(100, b / g * 100)) : 0;
    h += '<button class="mcat rp" data-a="mCat" data-id="' + c.id + '" style="--g:' + c.color + '"><span class="mct"><span>' + esc(c.name) + '</span><span class="mpc">' + (+c.pct || 0) + '%</span></span><b class="' + (b < 0 ? 'neg' : '') + '">' + baht(b) + '</b>' +
      (g ? '<span class="bar"><i style="width:' + p + '%"></i></span><span class="mgl">' + Math.round(p) + '% of ' + baht(g) + ' goal</span>' : '') + '</button>';
  });
  if (bal._un) h += '<div class="mcat un" style="--g:#9A918A"><span class="mct"><span>Unsorted</span><span class="mpc">rest</span></span><b>' + baht(bal._un) + '</b><span class="mgl">Income left after your % split. Use Move to put it in a category.</span></div>';
  if (M.cats.length) h += '<button class="pill glass rp mt" data-a="mCat">' + ic('plus', 18) + 'Add category</button>';
  h += '</div><div class="pb">';
  var rec = M.tx.slice().sort(function (a, b) { return (b.date + b.at) > (a.date + a.at) ? 1 : -1; }).slice(0, 40);
  h += '<div class="label mt16 pbt"><span>Activity</span><span>' + (rec.length ? rec.length : '') + '</span></div><div class="glass list">';
  if (!rec.length) h += '<div class="empty">Nothing yet. Add your income to get started.</div>';
  rec.forEach(function (x) {
    var title = x.type === 'in' ? (x.note || 'Income') : x.type === 'out' ? (x.note || 'Spent') : 'Moved', sub = x.type === 'in' ? 'Split into ' + Object.keys(x.split || {}).length + ' categories' : x.type === 'out' ? catName(x.cat) : catName(x.from) + ' → ' + catName(x.to);
    h += '<button class="row rp" data-a="mTx" data-id="' + x.id + '" style="min-height:56px"><i class="mdot" style="background:' + (x.type === 'out' ? catColor(x.cat) : x.type === 'in' ? '#C8F27A' : '#9A918A') + '"></i><span class="b"><span class="t1">' + esc(title) + '</span><span class="t2">' + fmtShort(x.date) + ' · ' + esc(sub) + '</span></span><span class="mamt ' + x.type + '">' + (x.type === 'in' ? '+' : x.type === 'out' ? '−' : '') + baht(x.amt) + '</span></button>';
  });
  return h + '</div></div></div>';
}

function weekSpend() {
  var per = V.mPer || 'week', t = today(), off = V.mOff || 0, start, end, label;
  if (per === 'week') { start = addDays(mondayOf(t), off * 7); end = addDays(start, 6); label = off === 0 ? 'This week' : off === -1 ? 'Last week' : fmtMD(start) + ' – ' + fmtMD(end); }
  else { var d = new Date(+t.slice(0, 4), +t.slice(5, 7) - 1 + off, 1); start = ymd(d); end = ymd(new Date(d.getFullYear(), d.getMonth() + 1, 0)); label = off === 0 ? 'This month' : MONTHS[d.getMonth()] + ' ' + d.getFullYear(); }
  var outs = S.money.tx.filter(function (x) { return x.type === 'out' && x.date >= start && x.date <= end; }).sort(function (a, b) { return a.date === b.date ? a.at - b.at : a.date > b.date ? 1 : -1; });
  var ins = S.money.tx.filter(function (x) { return x.type === 'in' && x.date >= start && x.date <= end; }).reduce(function (s, x) { return s + x.amt; }, 0);
  var tot = outs.reduce(function (s, x) { return s + x.amt; }, 0), byCat = {};
  outs.forEach(function (x) { byCat[x.cat] = (byCat[x.cat] || 0) + x.amt; });
  var h = '<section class="wsp mt16"><div class="wsh"><div><small>Expenses</small><button class="wst rp" data-a="mPer">' + (per === 'week' ? 'Week' : 'Month') + '<span>' + ic('chev', 16, 'transform:rotate(90deg)') + '</span></button></div>' +
    '<div class="wsn"><button class="rp" data-a="mOff" data-v="-1" aria-label="Previous">' + ic('left', 16) + '</button><button class="rp" data-a="mOff" data-v="1" aria-label="Next"' + (off >= 0 ? ' disabled' : '') + '>' + ic('chev', 16) + '</button></div></div>';
  h += '<div class="wss"><span>' + label + '</span><b>−' + baht(tot) + '</b></div>';
  if (tot) h += '<div class="wbar">' + Object.keys(byCat).map(function (k) { return '<i style="flex:' + byCat[k] + ';background:' + catColor(k) + '" title="' + esc(catName(k)) + '"></i>'; }).join('') + '</div>' +
    '<div class="wleg">' + Object.keys(byCat).sort(function (a, b) { return byCat[b] - byCat[a]; }).map(function (k) { return '<span><i style="background:' + catColor(k) + '"></i>' + esc(catName(k)) + ' ' + Math.round(byCat[k] / tot * 100) + '%</span>'; }).join('') + '</div>';
  if (ins) h += '<div class="wsi">In ' + baht(ins) + ' · Left ' + baht(ins - tot) + '</div>';
  if (!outs.length) h += '<div class="wse">No spending ' + (per === 'week' ? 'this week' : 'this month') + '</div>';
  else {
    h += '<div class="stack">';
    outs.forEach(function (x, i) {
      var d = parseYmd(x.date);
      h += '<button class="sc rp" data-a="mTx" data-id="' + x.id + '" style="--c:' + catColor(x.cat) + ';z-index:' + (i + 1) + '"><span class="sct"><span>' + esc(catName(x.cat)) + '</span><span>' + (per === 'week' ? ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'][d.getDay()] : fmtShort(x.date)) + '</span></span><span class="scb"><span>' + esc(x.note || 'Spent') + '</span><span>−' + baht(x.amt) + '</span></span></button>';
    });
    h += '</div>';
  }
  return h + '</section>';
}

/* ---------------- Settings ---------------- */
function viewSettings() {
  var st = S.settings, perm = ('Notification' in window) ? Notification.permission : 'unsupported';
  var h = topbar('Settings', 'money');
  h += '<div class="label"><span>Reminders</span><span>' + (st.push ? 'On' : 'Off') + '</span></div><div class="glass" style="padding:16px 18px">';
  if (!isStandalone()) h += '<div class="sub" style="margin:0 0 10px">To get reminders on iPhone, open Afaire in Safari, tap Share, then Add to Home Screen, and open it from there.</div>';
  h += '<div style="display:flex;gap:8px;flex-wrap:wrap"><button class="pill dark rp" style="flex:1;height:50px" data-a="push">' + ic('bell', 18) + (st.push ? 'Reminders are on' : 'Turn on reminders') + '</button>' + (st.push ? '<button class="pill glass rp" style="flex:0 0 auto;width:auto;padding:0 18px;height:50px" data-a="testPush">Test</button>' : '') + '</div>';
  h += '<div class="sub" style="margin:8px 4px 0">Notifications: ' + perm + '</div>';
  h += '<form data-f="prefs" style="margin-top:14px"><label class="field"><span>Remind me before events</span><select class="inp" name="eventRemind">' + [[-1, 'Off'], [0, 'At the time'], [10, '10 min before'], [15, '15 min before'], [30, '30 min before'], [60, '1 hour before'], [120, '2 hours before']].map(function (o) { return '<option value="' + o[0] + '"' + (+st.eventRemind === o[0] ? ' selected' : '') + '>' + o[1] + '</option>'; }).join('') + '</select></label>' +
    '<button class="pill glass rp" style="height:50px">Save</button></form></div>';
  h += '<div class="label"><span>Reminder server</span><span>' + (st.workerUrl ? 'Connected' : 'Not set up') + '</span></div><form class="glass" data-f="server" style="padding:16px 18px">' +
    '<label class="field"><span>Server address</span><input class="inp" name="workerUrl" type="url" inputmode="url" autocapitalize="off" placeholder="https://afaire.your-name.workers.dev" value="' + esc(st.workerUrl) + '"></label>' +
    '<label class="field"><span>App password (if you set one)</span><input class="inp" name="token" type="password" autocomplete="off" autocapitalize="off" autocorrect="off" spellcheck="false" value="' + esc(st.token) + '"></label>' +
    '<div style="display:flex;gap:8px"><button class="pill dark rp" style="flex:1;height:50px">Save</button><button type="button" class="pill glass rp" style="flex:1;height:50px" data-a="testServer">Check</button></div>' +
    '<div class="sub" style="margin:10px 4px 0">The setup guide is in the README on GitHub.</div></form>';
  h += '<div class="label"><span>Your data</span><span>Stays on this phone</span></div><div class="glass" style="padding:14px 18px;display:flex;gap:8px;flex-wrap:wrap">' +
    '<button class="pill glass rp" style="flex:1;height:50px" data-a="export">' + ic('dl', 18) + 'Back up</button><label class="pill glass rp" style="flex:1;height:50px;cursor:pointer">Restore<input type="file" accept="application/json" class="sr" data-a="import"></label>' +
    '<div class="sub" style="flex-basis:100%;text-align:center;margin:2px 0 0">Afaire version ' + APP_VERSION + '</div><button class="pill rp" style="flex-basis:100%;height:46px;color:#B3413B;font-size:14px" data-a="wipe">' + (V.wipe ? 'Tap again to delete everything' : 'Delete all data') + '</button></div>';
  return h;
}

var ROUTES = {
  today: [viewToday, 'f', 'Today'], plan: [viewPlan, 'b', 'Plan'], calendar: [viewCalendar, 'b', 'Plan'],
  journal: [viewJournal, '', 'Journal'], money: [viewMoney, '', 'Money'], me: [viewMe, '', 'Money'], settings: [viewSettings, 'b', 'Money']
};
var TABS = [['Today', 'sun', 'today'], ['Plan', 'plan', 'plan'], ['Add', 'plus', 'new'], ['Journal', 'book', 'journal'], ['Money', 'wallet', 'money']];
function navHTML(active) {
  return TABS.map(function (t) {
    if (t[1] === 'plus') return '<button class="add dark rp" data-a="addPick" data-v="' + (active === 'Plan' || active === 'Today' ? V.calSel : today()) + '" aria-label="Add a task or event">' + ic('plus', 24, 'stroke-width:2') + '</button>';
    var on = t[0] === active;
    return '<a class="rp ' + (on ? 'on' : 'glass') + '" href="#' + t[2] + '" aria-label="' + t[0] + '"' + (on ? ' aria-current="page"' : '') + '>' + ic(t[1]) + '</a>';
  }).join('');
}
