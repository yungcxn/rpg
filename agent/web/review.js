// compare page for the user's visual choices (playbooks/review.txt). The user answers in
// chat ("2 right", "4.2 b"), the page has no form. zig build page (agent/tool/page.zig)
// writes the page, which sets `title`, `chapters` (none on a page of plain steps) and
// `questions`, the steps:
// { id, chapter, title, look, why, cell, frames, names, ms, hold, tabs: [{ name, cell, panes:
// [{ label, src, text }] }] }. Every step is numbered (id); one step on screen, its panes
// playing in sync: two are left | right, more are the options of one slot side by side,
// lettered a, b, c (the user 2026-12-04: all options of a slot on one page); the flip
// cycles through them in one spot. A pane is a strip of `frames` cells
// (`cell` px square, 1x; a tab's cell wins). ms: a frame's time at game speed, hold: the
// last frame's extra ms (350). cell may be [w, h]; a tab may set frames, ms, hold, cols
// (frames per strip row; strips wrap into rows) and zoom (the biggest zoom wanted). An art px
// is a whole number of device px, so it stays square and sharp at any browser zoom; panes
// stay side by side at the biggest zoom that fits (fit below). A sound pane is { label,
// audio: a wav, text } (text: its lufs): the step's clips start together and loop, one heard at
// a time, the flip swaps them at one instant; tabs swap the clips. A sound pane may set typing:
// a json file (zig build listen writes voice_<name>.typing.json): its text types under the clip,
// in time with it. The url's #2.3.14 opens step 2 on its third tab, stopped at frame 14.
// A picture pane with audio beside its src plays that clip with its strip, one pane heard at a
// time, after a click on it. A chapter { name, what, notes, sets: [{ name, rule }], rows:
// [{ slot, cells }] } heads its steps, numbered 4.1, 4.2 (the hash then 4.2.1.60): its sets
// are the panes' a b c, a table under the strips. The overview (#overview) lists the chapters,
// a set's picture the first step's still, moving under the mouse.
const speeds = [['normal', 170], ['game speed', 100], ['slow', 400]];
const hold_ms = 350, flip_ms = 600;
const max_zoom = 8, pane_gap = 20;
// css px: main's padding, with the stage's padding and border; main's width for the words; the
// words over a pane and the controls under it, so a step is seen whole
const around_main = 64, around_stage = 114, words_w = 1120, around_pane = 460;
// the table's column of slot names; an overview row's words beside its three sets a line
const slot_w = 104, words_min_w = 240, about_w = 380, sets_a_line = 3, max_overview_zoom = 3;

// panes a row and their zoom in device px an art px: the biggest whole zoom at which all stand
// side by side; two wrap only when even 1x is too wide, three once they are under
// three_clear_zoom, more under clear_zoom or the zoom asked for. width, height: css px free
const clear_zoom = 3, three_clear_zoom = 2;
function fit({ count, cell, width, height, dpr, zoom }) {
  const wanted = zoom ? Math.max(1, Math.round(zoom * dpr)) :
    Math.max(1, Math.min(Math.floor(max_zoom * dpr), Math.floor(height * dpr / cell[1])));
  const clear = count < 3 ? 1 :
    count > 2 && zoom ? wanted :
    Math.min(wanted, Math.ceil((count > 3 ? clear_zoom : three_clear_zoom) * dpr));
  for (let row = count; ; row--) {
    // three or more and one below reads as a leftover
    if (row > 2 && count === row + 1) continue;
    const widest = Math.floor((width - pane_gap * (row - 1)) * dpr / (row * cell[0]));
    if (widest < clear && row > 1) continue;
    const lines = Math.ceil(count / row);
    const tall = Math.max(clear, Math.floor(height * dpr / (lines * cell[1])));
    const most = lines > 1 ? Math.min(widest, tall) : widest;
    return { row, zoom: Math.max(1, Math.min(wanted, most)) };
  }
}

// centered between device px the canvas would be resampled: moved onto them
function snap(canvas, dpr) {
  const at = canvas.getBoundingClientRect();
  canvas.style.left = (Math.round(at.left * dpr) / dpr - at.left) + 'px';
  canvas.style.top = (Math.round(at.top * dpr) / dpr - at.top) + 'px';
}

// the strip's frame after so many ms, the last one held; before its start the first
function frame_at(ms, { frames, frame_ms, hold }) {
  const into_loop = Math.max(0, ms) % (frames * frame_ms + hold);
  return Math.min(frames - 1, Math.floor(into_loop / frame_ms));
}

// what a hash opens: null the overview. ids: every step's, 4.2 on a page with chapters
function place_of(hash, ids) {
  const parts = hash.split('.');
  const chaptered = ids[0].includes('.');
  const step = ids.indexOf(chaptered ? `${parts[0]}.${parts[1] ?? 1}` : parts[0]);
  if (step < 0) return chaptered ? null : { step: 0 };
  const [tab, frame] = parts.slice(chaptered ? 2 : 1).map(n => parseInt(n, 10) - 1);
  return { step, tab: tab >= 0 ? tab : undefined, frame: frame >= 0 ? frame : undefined };
}

// the tab of that name, the first without one
const tab_named = (tabs, name) => Math.max(0, tabs.findIndex(t => t.name === name));

function pick_of(label) {
  const name = label.replace(/\s*\(my pick\)$/, '');
  return { name, pick: name !== label };
}

// a table row of what is on screen: the step's slot, that slot held, the tab's level
function is_shown_row(slot, step_title, tab_name) {
  const [row, step, tab] = [slot, step_title, tab_name].map(s => s.toLowerCase());
  return row === step || row === step + ' held' || row === tab;
}

const el = (tag, cls, text) => {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text !== undefined) e.textContent = text;
  return e;
};
const images = {};
const load = (src) => images[src] ??= new Promise(ok => {
  const i = new Image();
  i.onload = () => ok(i);
  i.src = src;
});

// clips decode ahead (an AudioContext may start suspended: a click on a side resumes it)
let ctx = null, stop_sound = () => {};
const clips = {};
const clip = (src) => clips[src] ??= fetch(src).then(r => r.arrayBuffer())
  .then(b => (ctx ??= new AudioContext()).decodeAudioData(b));

// a clip padded or cut to a strip's loop: the audio clock alone keeps both in step
function loop_clip(buffer, seconds) {
  const rate = buffer.sampleRate;
  const whole = ctx.createBuffer(buffer.numberOfChannels, Math.round(seconds * rate), rate);
  for (let i = 0; i < buffer.numberOfChannels; i++)
    whole.copyToChannel(buffer.getChannelData(i).subarray(0, whole.length), i);
  const source = ctx.createBufferSource(), gain = ctx.createGain();
  source.buffer = whole;
  source.loop = true;
  source.connect(gain).connect(ctx.destination);
  const at = ctx.currentTime + 0.05;
  source.start(at);
  return {
    elapsed: () => (ctx.currentTime - at - (ctx.outputLatency || 0)) * 1000,
    // a 3 ms glide: no click
    stop: () => {
      gain.gain.setTargetAtTime(0, ctx.currentTime, 0.003);
      source.stop(ctx.currentTime + 0.03);
    },
  };
}

// sound panes: every clip through its own gain, started at the same time, looping at the
// shortest clip's length; a click on a side plays it (both start if stopped, the gains move
// at one instant with a 3 ms glide: no click); a click on the side playing stops
function listen(panes, stage, controls) {
  const st = { side: 0, sources: null, busy: false, gone: false, at: 0, end: 0, raf: 0 };
  const choice = panes.length >= 2;
  const gains = [];
  const typers = [];
  const boxes = panes.map((p, i) => {
    const b = el('button', 'ctl');
    b.style.minWidth = '300px';
    const tag = el('div', 'tag' + (i % 2 ? ' b' : ''));
    tag.append(el('b', null, choice ? side_name(i, panes.length) : 'clip'),
      el('span', null, p.label));
    const text = el('p', 'why', p.text ?? '');
    b.append(tag, text);
    if (p.typing) {
      const cap = el('pre', 'typing');
      b.append(cap);
      typers.push({ cap, data: fetch(p.typing).then(r => r.json()), shown: '' });
    }
    b.onclick = () => pick(i);
    stage.append(b);
    clip(p.audio).then(c => text.textContent += ` · ${Math.round(c.duration)} s`,
      () => text.textContent += ' · could not load');
    return b;
  });
  function hear(i) {
    st.side = i;
    boxes.forEach((b, j) => b.classList.toggle('on', choice && j === i));
    if (!st.sources) return;
    gains.forEach((g, j) => g.gain.setTargetAtTime(j === i ? 1 : 0, ctx.currentTime, 0.003));
  }
  async function start() {
    const buffers = await Promise.all(panes.map(p => clip(p.audio)));
    await ctx.resume();
    if (st.gone) return;
    const end = Math.min(...buffers.map(b => b.duration));
    const at = ctx.currentTime + 0.05;
    st.sources = buffers.map((b, j) => {
      const s = ctx.createBufferSource();
      s.buffer = b;
      s.loop = true;
      s.loopEnd = end;
      gains[j] = ctx.createGain();
      gains[j].gain.value = j === st.side ? 1 : 0;
      s.connect(gains[j]).connect(ctx.destination);
      s.start(at);
      return s;
    });
    st.at = at;
    st.end = end;
    if (typers.length) st.raf = requestAnimationFrame(type_on);
  }
  // each typing pane shows its page as typed at the clip's tick (rows split by \n)
  async function type_on() {
    if (!st.sources) return;
    const now = ctx.currentTime - st.at;
    for (const t of typers) {
      const d = await t.data;
      const tick = now < 0 ? -1 : (now % st.end) * d.tps;
      const page = d.pages.find(p => p.from <= tick && tick < p.to);
      let html = '';
      for (let i = 0; page && i < page.text.length && page.at[i] <= tick; i++) {
        const c = page.text[i].replace('&', '&amp;').replace('<', '&lt;');
        const s = page.style[i];
        html += s === 'b' ? `<b>${c}</b>` : s === 'c' ? `<i>${c}</i>` : c;
      }
      if (html !== t.shown) t.cap.innerHTML = t.shown = html;
    }
    if (st.sources) st.raf = requestAnimationFrame(type_on);
  }
  function stop() {
    st.sources?.forEach(s => s.stop());
    st.sources = null;
    cancelAnimationFrame(st.raf);
    boxes.forEach(b => b.classList.remove('playing'));
  }
  async function toggle() {
    if (st.busy) return;
    st.busy = true;
    try { if (st.sources) stop(); else await start(); } finally { st.busy = false; }
    boxes.forEach((b, j) => b.classList.toggle('playing', !!st.sources && j === st.side));
  }
  async function pick(i) {
    if (st.sources && i === st.side) return toggle();
    hear(i);
    if (!st.sources) await toggle();
    boxes.forEach((b, j) => b.classList.toggle('playing', !!st.sources && j === st.side));
  }
  stop_sound = () => { st.gone = true; stop(); };
  const flip = el('button', 'ctl', panes.length > 2 ? 'cycle' : 'A/B flip');
  flip.title = 'the next one at the same instant';
  flip.onclick = () => pick((st.side + 1) % panes.length);
  if (choice) controls.append(flip);
  hear(0);
  return { toggle, flip: choice ? flip.onclick : () => {} };
}

// a sound board: every sound of every set alone, an event a row, the sets and their levels across.
// A cell plays once; a level's head plays its set from the top, an event's name its row
function sound_board(panes, stage, controls) {
  stage.classList.add('board');
  const cells = panes.map(p => ({ p, at: p.label.split(' / ') }));
  const names = (k) => [...new Set(cells.map(c => c.at[k]))];
  const rows = names(0), sets = names(1), levels = names(2);
  const table = el('table'), sets_row = el('tr'), levels_row = el('tr');
  let run = 0, source = null, last_list = cells;
  sets_row.append(el('td'));
  levels_row.append(el('td'));
  for (const [i, set] of sets.entries()) {
    const head = el('th', 'first');
    head.colSpan = levels.length;
    head.append(el('b', null, letter_of(i)), ' ' + set);
    sets_row.append(head);
    for (const [k, level] of levels.entries()) {
      const th = el('th', k ? '' : 'first');
      const b = el('button', '', '▶ ' + level);
      b.title = 'the whole set at this level';
      b.onclick = () => play(cells.filter(c => c.at[1] === set && c.at[2] === level));
      th.append(b);
      levels_row.append(th);
    }
  }
  table.append(sets_row, levels_row);
  for (const row of rows) {
    const tr = el('tr'), name = el('th', 'event'), all = el('button', '', row);
    all.title = 'this event in every set, level by level';
    all.onclick = () => play(cells.filter(c => c.at[0] === row));
    name.append(all);
    tr.append(name);
    for (const set of sets) for (const [k, level] of levels.entries()) {
      const td = el('td', k ? '' : 'first');
      const cell = cells.find(c => c.at[0] === row && c.at[1] === set && c.at[2] === level);
      if (cell) {
        cell.button = el('button', 'cell', '♪');
        cell.button.onclick = () => play([cell]);
        td.append(cell.button);
      }
      tr.append(td);
    }
    table.append(tr);
  }
  stage.append(table);
  function stop() {
    run++;
    source?.stop();
    source = null;
    for (const c of cells) c.button?.classList.remove('on');
  }
  async function play(list) {
    stop();
    last_list = list;
    const mine = run;
    for (const c of list) {
      let buffer;
      try { buffer = await clip(c.p.audio); } catch { c.button.textContent = '×'; continue; }
      await ctx.resume();
      if (mine !== run) return;
      c.button.classList.add('on', 'heard');
      source = ctx.createBufferSource();
      source.buffer = buffer;
      source.connect(ctx.destination);
      const ended = new Promise(done => { source.onended = done; });
      source.start();
      await ended;
      if (mine !== run) return;
      c.button.classList.remove('on');
      await new Promise(done => setTimeout(done, 160));
      if (mine !== run) return;
    }
    source = null;
  }
  const again = el('button', 'ctl', 'again');
  again.onclick = () => play(last_list);
  controls.append(again);
  stop_sound = () => { stop(); stage.classList.remove('board'); };
  return { toggle: () => source ? stop() : play(last_list), flip: () => {} };
}

// a pane's name: left | right for two, letters for the options of a slot
const side_name = (i, count) => count === 2 ? (i ? 'right' : 'left') : letter_of(i);
const letter_of = (i) => String.fromCharCode(97 + i);

function name_tag(i, called, label, picked) {
  const { name, pick } = pick_of(label);
  const tag = el('div', 'tag' + (i % 2 ? ' b' : ''));
  if (called) tag.append(el('b', null, called));
  tag.append(el('span', null, name));
  if (pick || picked) tag.append(el('i', 'pick', 'my pick'));
  return tag;
}

function pane_canvas(cell, zoom, dpr) {
  const canvas = el('canvas');
  canvas.width = cell[0] * zoom;
  canvas.height = cell[1] * zoom;
  canvas.style.width = canvas.width / dpr + 'px';
  canvas.style.height = canvas.height / dpr + 'px';
  return canvas;
}

function draw_cell(canvas, img, cell, column, line) {
  const g = canvas.getContext('2d');
  g.imageSmoothingEnabled = false;
  g.clearRect(0, 0, canvas.width, canvas.height);
  g.drawImage(img, column * cell[0], line * cell[1], ...cell, 0, 0, canvas.width, canvas.height);
}

// the step on screen, null the overview; builds: a pane build started before the latest is late;
// chosen_tab: the level looked at stays from step to step
let current = null, builds = 0, timer = 0, next_draw = 0, chosen_tab = '';
let resized = () => {};

function leave() {
  builds++;
  clearTimeout(timer);
  cancelAnimationFrame(next_draw);
  stop_sound();
  stop_sound = () => {};
  resized = () => {};
}

function empty_main() {
  const main = document.querySelector('main') ||
    document.body.appendChild(document.createElement('main'));
  main.replaceChildren();
  main.style.maxWidth = '';
  return main;
}

function show(si, first_tab, stopped_at) {
  leave();
  const q = questions[si], qtabs = q.tabs, chapter = chapters[q.chapter];
  const scrolled = chapter && questions[current]?.chapter === q.chapter ? window.scrollY : 0;
  current = si;
  const mark = (tab) => {
    chosen_tab = qtabs[tab].name || chosen_tab;
    history.replaceState(null, '', `#${q.id}${tab ? '.' + (tab + 1) : ''}`);
  };
  const start_tab = first_tab < qtabs.length ? first_tab : tab_named(qtabs, chosen_tab);
  const playing = stopped_at === undefined;
  const st = { tab: start_tab, frame: stopped_at ?? 0, play: playing, speed: 0, flip: false,
    side: 0 };
  const speeds_of = (ms) => ms ? [['game speed', ms], ['slow', ms * 4]] : speeds;
  let sp = speeds_of(qtabs[start_tab].ms ?? q.ms);
  let hold = hold_ms;
  const main = empty_main();
  main.classList.toggle('chaptered', !!chapter);
  mark(start_tab);
  mark_bar();
  if (chapter) main.append(chapter_head(chapter, q.chapter), el('p', 'look', q.look));
  else {
    const head = el('div', 'head');
    const words = el('div');
    words.append(el('h2', null, q.title), el('p', 'look', q.look));
    head.append(el('div', 'num', q.id), words);
    main.append(head);
  }
  if (q.why) main.append(el('p', 'why', q.why));
  const tabs = el('div', 'tabs');
  const sounds = !qtabs[0].panes[0].src;
  const stage = el('div', sounds ? 'stage' : 'stage panes');
  const controls = el('div', 'controls');
  const table = chapter?.sets.length ? rules_table(chapter) : null;
  const tabs_shown = qtabs.length > 1 ? [tabs] : [];
  if (chapter) {
    const tools = el('div', 'tools'), picker = el('div', 'picker');
    picker.append(...step_buttons(q.chapter));
    tools.append(picker, ...tabs_shown, controls);
    main.append(tools, stage);
    if (table) main.append(table.box);
  } else main.append(...tabs_shown, stage, controls);
  if (sounds) {
    // a tab swaps the clips heard (a fight, each sound alone: kb/sound.txt)
    let a = null;
    const hear_tab = (i) => {
      stop_sound();
      mark(i);
      stage.replaceChildren();
      controls.replaceChildren();
      tabs.querySelectorAll('button').forEach((x, j) => x.classList.toggle('on', j === i));
      table?.mark(q.title, qtabs[i].name);
      a = (qtabs[i].board ? sound_board : listen)(qtabs[i].panes, stage, controls);
    };
    qtabs.forEach((t, i) => {
      const b = el('button', '', t.name);
      b.onclick = () => hear_tab(i);
      tabs.append(b);
    });
    hear_tab(start_tab);
    const count = qtabs[0].panes.length;
    const hint = qtabs[0].board ? `click a cell, a level's head plays its whole set · answer: ` +
      `"${q.id} b", or parts ("hits of a, end of c") · ` : count > 2 ? `answer in chat: "${q.id} b" (or several) · click one to ` +
      'hear it · f cycle · ' : count === 2 ? `answer in chat: "${q.id} left" or ` +
      `"${q.id} right" · click a side to hear it · f flip · ` : 'click to hear · ';
    navigation(si, main, hint + 'space stop · n / p step');
    document.onkeydown = (e) => {
      if (has_modifier(e)) return;
      if (e.key === ' ') { e.preventDefault(); a.toggle(); }
      else if (e.key === 'f') a.flip();
      else step_keys(e, si);
    };
    window.scrollTo(0, scrolled);
    return;
  }

  let n = q.frames ?? 5, cols = n;
  let panes = [], cell = [48, 48];
  for (const t of qtabs) for (const p of t.panes) load(p.src);
  async function build() {
    const mine = ++builds;
    const t = qtabs[st.tab];
    const c = t.cell ?? q.cell ?? 48;
    cell = Array.isArray(c) ? c : [c, c];
    n = t.frames ?? q.frames ?? 5;
    cols = t.cols ?? q.cols ?? n;
    sp = speeds_of(t.ms ?? q.ms);
    hold = t.hold ?? q.hold ?? hold_ms;
    if (st.speed >= sp.length) st.speed = 0;
    if (st.frame >= n) st.frame = 0;
    fill_frames();
    const count = st.flip ? 1 : t.panes.length;
    const dpr = window.devicePixelRatio;
    const room = { count, cell, dpr, zoom: t.zoom,
      width: document.documentElement.clientWidth - around_stage,
      height: Math.max(window.innerHeight - around_pane, window.innerHeight / 2) };
    const { row, zoom } = fit(room);
    const css_w = cell[0] * zoom / dpr;
    // the slots' column stands left of the panes too, where that costs them no zoom; a column
    // under each pane where they stand in one row, wide enough for words
    const lined = table && count === chapter.sets.length && row === count && css_w >= words_min_w;
    const beside = table && fit({ ...room, width: room.width - slot_w - pane_gap });
    const slot_room = beside && beside.row === row && beside.zoom === zoom ? slot_w + pane_gap : 0;
    const row_w = Math.ceil(slot_room + row * css_w + pane_gap * (row - 1)) + around_stage;
    main.style.maxWidth = Math.max(words_w, row_w) + 'px';
    const list = st.flip ? [t.panes[st.side]] : t.panes;
    const sides = st.flip ? [st.side] : list.map((_, i) => i);
    const imgs = await Promise.all(list.map(p => load(p.src)));
    if (mine !== builds) return;
    // before the stage is empty: it measures, and a page that short would lose its scroll
    table?.lay_out(lined ? css_w : 0, slot_room > 0);
    table?.mark(q.title, t.name);
    stage.replaceChildren();
    stage.style.gridTemplateColumns = `repeat(${row}, max-content)`;
    stage.style.paddingLeft = slot_room ? `${24 + slot_room}px` : '';
    panes = [];
    for (const [i, p] of list.entries()) {
      const pane = el('div', 'pane');
      pane.style.width = css_w + 'px';
      const side = sides[i];
      const set = chapter?.sets[side] && pick_of(chapter.sets[side].name);
      const picked = set?.pick && set.name === pick_of(p.label).name;
      // a picture alone is no choice: no letter
      const called = t.panes.length > 1 || chapter ? side_name(side, t.panes.length) : '';
      const tag = name_tag(side, called, p.label, picked);
      const canvas = pane_canvas(cell, zoom, dpr);
      const ear = p.audio && !st.flip ? el('span', 'ear') : null;
      if (ear) {
        tag.append(ear);
        pane.classList.add('sounding');
        pane.onclick = () => hear(i);
      }
      pane.append(tag, canvas);
      if (p.text) pane.append(el('p', 'note', p.text));
      stage.append(pane);
      panes.push({ box: pane, canvas, img: imgs[i], ear });
    }
    for (const p of panes) snap(p.canvas, dpr);
    mark_heard();
    draw();
    resume();
  }
  function draw() {
    const line = Math.floor(st.frame / cols);
    for (const p of panes) draw_cell(p.canvas, p.img, cell, st.frame % cols, line);
    frames.querySelectorAll('button').forEach((b, i) => b.classList.toggle('on',
      i === st.frame));
    const r = frames.querySelector('input');
    if (r) { r.value = st.frame; r.nextSibling.textContent = `${st.frame + 1} / ${n}`; }
  }

  // began: when the loop's first frame stood, by the clock; a heard clip's own clock wins
  let began = 0, heard = null, asked = 0;
  const loop = () => ({ frames: n, frame_ms: sp[st.speed][1], hold });
  function resume() {
    began = performance.now() - st.frame * sp[st.speed][1];
    tick();
  }
  function tick() {
    clearTimeout(timer);
    cancelAnimationFrame(next_draw);
    if (st.flip) {
      const count = qtabs[st.tab].panes.length;
      timer = setTimeout(() => { st.side = (st.side + 1) % count; build(); }, flip_ms);
      return;
    }
    if (!st.play || n < 2) return;
    const frame = frame_at(heard ? heard.elapsed() : performance.now() - began, loop());
    if (frame !== st.frame) { st.frame = frame; draw(); }
    next_draw = requestAnimationFrame(tick);
  }

  // one pane heard at a time, from the strips' first frame; a click on it again is silence
  async function hear(i) {
    const again = heard?.side === i;
    hush();
    if (again) return;
    const mine = asked;
    let buffer;
    try { buffer = await clip(qtabs[st.tab].panes[i].audio); } catch {
      if (panes[i]?.ear) panes[i].ear.textContent = '♪ could not load';
      return;
    }
    await ctx.resume();
    if (mine !== asked) return;
    st.speed = 0;
    st.play = true;
    name_controls();
    const { frames: count, frame_ms } = loop();
    heard = { side: i, ...loop_clip(buffer, (count * frame_ms + hold) / 1000) };
    mark_heard();
    tick();
  }
  function hush() {
    asked++;
    if (!heard) return;
    began = performance.now() - heard.elapsed();
    heard.stop();
    heard = null;
    mark_heard();
  }
  function mark_heard() {
    panes.forEach((p, i) => {
      const on = heard?.side === i;
      p.box.classList.toggle('heard', on);
      if (p.ear) p.ear.textContent = on ? '♪ playing' : '♪ click to hear';
    });
  }
  stop_sound = hush;

  qtabs.forEach((t, i) => {
    const b = el('button', i === start_tab ? 'on' : '', t.name);
    b.onclick = () => {
      const side = heard?.side;
      hush();
      st.tab = i;
      mark(i);
      tabs.querySelectorAll('button').forEach((x, j) => x.classList.toggle('on', j === i));
      build().then(() => { if (t.panes[side]?.audio) hear(side); });
    };
    tabs.append(b);
  });
  const play = el('button', 'ctl'), speed = el('button', 'ctl');
  function name_controls() {
    play.textContent = st.play ? '❚❚ pause' : '▶ play';
    speed.textContent = sp[st.speed][0];
  }
  function pause() {
    hush();
    st.play = false;
    name_controls();
  }
  const toggle_play = () => {
    if (st.play) return pause();
    st.play = true;
    name_controls();
    resume();
  };
  play.onclick = toggle_play;
  speed.onclick = () => {
    hush();
    st.speed = (st.speed + 1) % sp.length;
    name_controls();
    resume();
  };
  name_controls();
  const frames = el('div', 'frames');
  const stop_at = (i) => { pause(); st.frame = i; draw(); tick(); };
  function fill_frames() {
    frames.replaceChildren();
    if (n > 30) {
      const r = el('input');
      r.type = 'range'; r.min = 0; r.max = n - 1; r.value = st.frame;
      r.style.width = '420px';
      r.oninput = () => stop_at(parseInt(r.value, 10));
      frames.append(r, el('span', 'hint', `${st.frame + 1} / ${n}`));
      return;
    }
    for (let i = 0; i < n; i++) {
      const b = el('button', null, q.names ? q.names[i] : String(i + 1));
      if (q.names) b.style.width = 'auto', b.style.padding = '0 10px';
      b.onclick = () => stop_at(i);
      frames.append(b);
    }
  }
  const many = qtabs[0].panes.length > 2;
  const flip = el('button', 'ctl', many ? 'cycle' : 'A/B flip');
  flip.title = many ? 'one spot, the options in turn' : 'one spot, left and right alternate';
  flip.onclick = () => {
    st.flip = !st.flip;
    flip.classList.toggle('on', st.flip);
    if (st.flip) pause();
    build();
  };
  if (qtabs.some(t => (t.frames ?? q.frames ?? 5) > 1)) controls.append(play, speed, frames);
  if (qtabs[0].panes.length >= 2) controls.append(flip);

  const pick_hint = many ? `"${q.id} b" (or several: "${q.id} a c")` :
    `"${q.id} left" or "${q.id} right"`;
  navigation(si, main, `answer in chat: ${pick_hint} · space play ` +
    `· ← → frame · f ${many ? 'cycle' : 'flip'} · n / p step`);

  document.onkeydown = (e) => {
    if (has_modifier(e)) return;
    if (e.key === ' ') { e.preventDefault(); toggle_play(); }
    else if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
      e.preventDefault();
      stop_at((st.frame + (e.key === 'ArrowRight' ? 1 : n - 1)) % n);
    } else if (e.key === 'f' && qtabs[0].panes.length >= 2) flip.onclick();
    else step_keys(e, si);
  };
  resized = build;
  build().then(() => window.scrollTo(0, scrolled));
}

function chapter_head(chapter, at) {
  const head = el('div', 'head'), words = el('div');
  words.append(el('h2', null, chapter.name), el('p', 'look', chapter.what));
  for (const note of chapter.notes) words.append(el('p', 'remark', note));
  head.append(el('div', 'num', String(at + 1)), words);
  return head;
}

function step_buttons(chapter) {
  return questions.flatMap((q, i) => {
    if (q.chapter !== chapter) return [];
    const b = el('button', i === current ? 'on' : '');
    b.append(el('b', null, q.id), el('span', null, q.title));
    b.onclick = () => show(i);
    return [b];
  });
}

// slots down, sets across: under the panes one by one where they stand in a row
function rules_table(chapter) {
  const box = el('div', 'rules');
  const line = (cls, slot, cells) => {
    const row = el('div', cls);
    row.append(el('div', 'slot', slot), ...cells);
    box.append(row);
    return row;
  };
  const heads = line('sets', '', chapter.sets.map((set, i) => {
    const head = el('div', 'set');
    head.append(name_tag(i, letter_of(i), set.name), el('p', null, set.rule));
    return head;
  }));
  const rows = chapter.rows.map(({ slot, cells }) =>
    line('row', slot, cells.map(text => el('p', null, text))));
  return {
    box,
    lay_out(column_w, slots_beside) {
      const count = chapter.sets.length;
      const columns = column_w ? `repeat(${count}, ${column_w}px)` :
        `repeat(${count}, minmax(0, 1fr))`;
      const beside = slots_beside || !column_w;
      box.classList.toggle('stacked', !beside);
      box.style.setProperty('--columns', beside ? `${slot_w}px ${columns}` : columns);
      heads.style.top = document.querySelector('.top').offsetHeight + 'px';
    },
    mark(step_title, tab_name) {
      rows.forEach((row, i) => row.classList.toggle('on',
        is_shown_row(chapter.rows[i].slot, step_title, tab_name)));
    },
  };
}

// every chapter with its sets, each a still that moves while the mouse is over the chapter
function overview() {
  leave();
  current = null;
  history.replaceState(null, '', '#overview');
  const main = empty_main();
  main.classList.add('chaptered');
  mark_bar();
  const dpr = window.devicePixelRatio;
  const room = document.documentElement.clientWidth - around_main - about_w;
  const list = el('div', 'overview');
  let widest = 0;
  chapters.forEach((chapter, at) => {
    const first = questions.findIndex(q => q.chapter === at);
    const pictured = questions.find(q => q.chapter === at && q.tabs[0].panes[0].still);
    const tab = (pictured ?? questions[first]).tabs[0];
    const { cell, cols } = tab;
    const zoom = cell && Math.max(1, Math.min(Math.round(max_overview_zoom * dpr),
      Math.floor(((room + pane_gap) / sets_a_line - pane_gap) * dpr / cell[0])));
    const css_w = cell ? cell[0] * zoom / dpr : 300;
    widest = Math.max(widest, css_w);
    const row = el('section'), about = el('div', 'about'), sets = el('div', 'sets');
    const open = el('button', 'open');
    open.append(el('div', 'num', String(at + 1)), el('h3', null, chapter.name));
    open.onclick = () => show(first);
    const go = el('div', 'picker');
    go.append(...step_buttons(at));
    about.append(open, el('p', null, chapter.what), go);
    const shown = chapter.sets.length ? chapter.sets :
      tab.panes.map(p => ({ name: p.label, rule: p.text }));
    // four stand two by two: one alone below reads as a leftover
    const a_line = shown.length === sets_a_line + 1 ? 2 : 'auto-fill';
    sets.style.gridTemplateColumns = `repeat(${a_line}, ${css_w}px)`;
    const moving = [];
    shown.forEach((set, i) => {
      const box = el('div', 'set'), pane = tab.panes[i];
      box.append(name_tag(i, letter_of(i), set.name));
      if (pane?.still) {
        const canvas = pane_canvas(cell, zoom, dpr);
        const draw_still = () => load(pane.still).then(img => draw_cell(canvas, img, cell, 0, 0));
        draw_still();
        moving.push({ canvas, src: pane.src, draw_still });
        box.append(canvas);
      }
      if (set.rule) box.append(el('p', null, set.rule));
      box.onclick = () => show(first);
      sets.append(box);
    });
    row.onmouseenter = async () => {
      const mine = ++builds;
      const imgs = await Promise.all(moving.map(m => load(m.src)));
      const began = performance.now();
      const loop = { frames: tab.frames, frame_ms: tab.ms, hold: tab.hold };
      const tick = () => {
        if (mine !== builds) return;
        const frame = frame_at(performance.now() - began, loop);
        moving.forEach((m, i) =>
          draw_cell(m.canvas, imgs[i], cell, frame % cols, Math.floor(frame / cols)));
        next_draw = requestAnimationFrame(tick);
      };
      if (moving.length) tick();
    };
    row.onmouseleave = () => { builds++; moving.forEach(m => m.draw_still()); };
    row.append(about, sets);
    list.append(row);
  });
  const width = about_w + sets_a_line * (widest + pane_gap) - pane_gap + around_main;
  main.style.maxWidth = Math.max(words_w, Math.ceil(width)) + 'px';
  main.append(el('h2', null, title), el('p', 'why', 'Click a chapter to open it. Answer in chat: ' +
    '"4.2 b" is chapter 4, step 2, option b. n / p next and previous step · N / P chapter · ' +
    'o this overview.'), list);
  document.onkeydown = (e) => { if (!has_modifier(e)) step_keys(e, -1); };
  resized = overview;
}

// the step before the first is the overview, where the page has one
function go_to(si) {
  if (questions[si]) show(si);
  else if (si === -1 && chapters.length) overview();
}

// the chapter so many on, from the overview the first
function go_chapter(distance) {
  const at = current === null ? -1 : questions[current].chapter;
  if (at + distance === -1) return overview();
  const first = questions.findIndex(q => q.chapter === at + distance);
  if (first >= 0) show(first);
}

function navigation(si, main, hint) {
  const nav = el('div', 'nav');
  const prev = el('button', 'ctl', '← previous');
  prev.disabled = si === 0 && !chapters.length;
  prev.onclick = () => go_to(si - 1);
  const next = el('button', 'ctl', 'next →');
  next.disabled = si + 1 === questions.length;
  next.onclick = () => go_to(si + 1);
  const keys = chapters.length ? ' · N / P chapter · o overview' : '';
  nav.append(prev, el('span', 'hint', hint + keys), next);
  main.append(nav);
}

const has_modifier = (e) => e.ctrlKey || e.altKey || e.metaKey;

function step_keys(e, si) {
  if (e.key === 'n') go_to(si + 1);
  else if (e.key === 'p') go_to(si - 1);
  else if (!chapters.length) return;
  else if (e.key === 'N') go_chapter(1);
  else if (e.key === 'P') go_chapter(-1);
  else if (e.key === 'o') overview();
}

// the top bar: every chapter by number and name, or a dot a step
function mark_bar() {
  const bar = document.querySelector('.dots');
  if (!chapters.length) {
    bar.replaceChildren(...questions.map((q, i) => {
      const b = el('button', 'dot' + (i === current ? ' on' : ''), q.id);
      b.title = q.title;
      b.onclick = () => show(i);
      return b;
    }));
    return;
  }
  const button = (text, on, onclick, hint = '') => {
    const b = el('button', on ? 'on' : '', text);
    b.onclick = onclick;
    b.title = hint;
    return b;
  };
  const at = current === null ? -1 : questions[current].chapter;
  const names = chapters.map((chapter, i) => {
    const b = button('', i === at, () => show(questions.findIndex(q => q.chapter === i)),
      chapter.what);
    b.append(el('b', null, String(i + 1)), el('span', null, chapter.name));
    return b;
  });
  const back = button('‹', false, () => go_chapter(-1), 'previous chapter (P)');
  const on = button('›', false, () => go_chapter(1), 'next chapter (N)');
  back.disabled = at === -1;
  on.disabled = at + 1 === chapters.length;
  bar.replaceChildren(button('overview', at === -1, overview), ...names, back, on);
}

function open_hash() {
  const place = place_of(location.hash.slice(1), questions.map(q => q.id));
  if (place) show(place.step, place.tab, place.frame);
  else overview();
}

function open_page() {
  document.title = title;
  const top = el('div', 'top');
  if (chapters.length) top.append(el('div', 'dots chapters'));
  else top.append(el('h1', null, title), el('div', 'dots'));
  document.body.prepend(top);
  open_hash();
  window.addEventListener('hashchange', open_hash);
  // a browser zoom changes devicePixelRatio and fires resize too
  window.addEventListener('resize', () => resized());
}

if (typeof module === 'object')
  module.exports = { fit, frame_at, place_of, tab_named, pick_of, is_shown_row, sound_board };
else document.addEventListener('DOMContentLoaded', open_page);
