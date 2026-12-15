// compare page for the user's visual choices (playbooks/review.txt). The user answers in
// chat ("2 right", "3 left"), the page has no form. The page sets `title` and `questions`:
// { id, title, look, why, cell, frames, names, ms, hold, tabs: [{ name, cell, panes:
// [{ label, src, text }] }] }. Every step is numbered; one step on screen, its panes
// playing in sync: two are left | right, more are the options of one slot side by side,
// lettered a, b, c (the user 2026-12-04: all options of a slot on one page); the flip
// cycles through them in one spot. A pane is a strip of `frames` cells
// (`cell` px square, 1x; a tab's cell wins). ms: a frame's time at game speed, hold: the
// last frame's extra ms (350). cell may be [w, h]; a tab may set frames, ms, cols
// (frames per strip row; strips wrap into rows) and zoom (a fixed integer zoom, 1 or the
// game's; panes too wide to sit side by side stack). A sound pane is { label, audio: a wav,
// text } (text: its lufs): the step's clips start together and loop, one heard at a time,
// the flip swaps them at one instant; tabs swap the clips. A sound pane may set typing: a json
// file (zig build listen writes voice_<name>.typing.json): its text types under the clip, in
// time with it.
const speeds = [['normal', 170], ['game speed', 100], ['slow', 400]];
const hold_ms = 350, flip_ms = 600;
const stage_w = () => Math.max(1020, Math.min(window.innerWidth - 112, 1800));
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

// one step per question, all its panes together
const steps = [];
function flatten() {
  for (const q of questions) steps.push({ q, tabs: q.tabs, sub: null });
}

// a pane's name: left | right for two, letters for the options of a slot
const side_name = (i, count) => count === 2 ? (i ? 'right' : 'left') :
  String.fromCharCode(97 + i);

let current = 0, timer = null;

function show(si) {
  clearTimeout(timer);
  stop_sound();
  current = si;
  history.replaceState(null, '', '#' + (si + 1));
  const { q, tabs: qtabs, sub } = steps[si];
  const st = { tab: 0, frame: 0, play: true, speed: 0, flip: false, side: 0 };
  const speeds_of = (ms) => ms ? [['game speed', ms], ['slow', ms * 4]] : speeds;
  let sp = speeds_of(q.ms);
  const hold = q.hold ?? hold_ms;
  const main = document.querySelector('main') ||
    document.body.appendChild(document.createElement('main'));
  main.replaceChildren();
  dots();
  const head = el('div', 'head');
  const words = el('div');
  words.append(el('h2', null, q.title + (sub ? ` · ${sub.label}` : '')),
    el('p', 'look', q.look));
  head.append(el('div', 'num', String(si + 1)), words);
  main.append(head);
  if (q.why) main.append(el('p', 'why', q.why));
  if (sub?.text) main.append(el('p', 'cand', `right: ${sub.text}`));
  const tabs = el('div', 'tabs');
  if (qtabs.length > 1) main.append(tabs);
  const stage = el('div', 'stage');
  const controls = el('div', 'controls');
  main.append(stage, controls);
  if (qtabs[0].panes[0].audio) {
    // a tab swaps the clips heard (a fight, each sound alone: kb/sound.txt)
    let a = null;
    const hear_tab = (i) => {
      stop_sound();
      stage.replaceChildren();
      controls.replaceChildren();
      tabs.querySelectorAll('button').forEach((x, j) => x.classList.toggle('on', j === i));
      a = listen(qtabs[i].panes, stage, controls);
    };
    qtabs.forEach((t, i) => {
      const b = el('button', '', t.name);
      b.onclick = () => hear_tab(i);
      tabs.append(b);
    });
    hear_tab(0);
    const count = qtabs[0].panes.length;
    const hint = count > 2 ? `answer in chat: "${si + 1} b" (or several) · click one to ` +
      'hear it · f cycle · ' : count === 2 ? `answer in chat: "${si + 1} left" or ` +
      `"${si + 1} right" · click a side to hear it · f flip · ` : 'click to hear · ';
    const { prev, next } = navigation(si, main, hint + 'space stop · n / p step');
    document.onkeydown = (e) => {
      if (e.key === ' ') { e.preventDefault(); a.toggle(); }
      else if (e.key === 'f') a.flip();
      else step_keys(e, prev, next);
    };
    return;
  }

  let n = q.frames ?? 5, cols = n;
  let panes = [], cell = [48, 48];
  for (const t of qtabs) for (const p of t.panes) load(p.src);
  async function build() {
    const t = qtabs[st.tab];
    const c = t.cell ?? q.cell ?? 48;
    cell = Array.isArray(c) ? c : [c, c];
    n = t.frames ?? q.frames ?? 5;
    cols = t.cols ?? q.cols ?? n;
    sp = speeds_of(t.ms ?? q.ms);
    if (st.speed >= sp.length) st.speed = 0;
    if (st.frame >= n) st.frame = 0;
    fill_frames();
    const count = st.flip ? 1 : t.panes.length;
    const zoom = t.zoom ?? Math.max(2, Math.min(8, Math.floor((stage_w() - 48 -
      20 * (count - 1)) / (count * cell[0]))));
    main.style.maxWidth = t.zoom ? 'none' : '';
    const list = st.flip ? [t.panes[st.side]] : t.panes;
    const sides = st.flip ? [st.side] : list.map((_, i) => i);
    const imgs = await Promise.all(list.map(p => load(p.src)));
    stage.replaceChildren();
    panes = [];
    for (const [i, p] of list.entries()) {
      const pane = el('div', 'pane');
      const tag = el('div', 'tag' + (sides[i] % 2 ? ' b' : ''));
      tag.append(el('b', null, side_name(sides[i], t.panes.length)), el('span', null, p.label));
      const c = el('canvas');
      c.width = cell[0] * zoom;
      c.height = cell[1] * zoom;
      pane.append(tag, c);
      if (p.text) {
        const note = el('p', 'note', p.text);
        note.style.maxWidth = c.width + 'px';
        pane.append(note);
      }
      stage.append(pane);
      panes.push({ c, img: imgs[i], zoom });
    }
    draw();
  }
  function draw() {
    for (const p of panes) {
      const g = p.c.getContext('2d');
      g.imageSmoothingEnabled = false;
      g.clearRect(0, 0, p.c.width, p.c.height);
      const sx = (st.frame % cols) * cell[0], sy = Math.floor(st.frame / cols) * cell[1];
      g.drawImage(p.img, sx, sy, cell[0], cell[1], 0, 0, cell[0] * p.zoom, cell[1] * p.zoom);
    }
    frames.querySelectorAll('button').forEach((b, i) => b.classList.toggle('on',
      i === st.frame));
    const r = frames.querySelector('input');
    if (r) { r.value = st.frame; r.nextSibling.textContent = `${st.frame + 1} / ${n}`; }
  }
  function tick() {
    clearTimeout(timer);
    if (st.flip) {
      const count = qtabs[st.tab].panes.length;
      timer = setTimeout(() => { st.side = (st.side + 1) % count; build().then(tick); },
        flip_ms);
      return;
    }
    if (!st.play || n < 2) return;
    const last = st.frame === n - 1;
    timer = setTimeout(() => { st.frame = (st.frame + 1) % n; draw(); tick(); },
      sp[st.speed][1] + (last ? hold : 0));
  }

  qtabs.forEach((t, i) => {
    const b = el('button', i === 0 ? 'on' : '', t.name);
    b.onclick = () => {
      st.tab = i;
      tabs.querySelectorAll('button').forEach((x, j) => x.classList.toggle('on', j === i));
      build().then(tick);
    };
    tabs.append(b);
  });
  const play = el('button', 'ctl', '❚❚ pause');
  const toggle_play = () => {
    st.play = !st.play;
    play.textContent = st.play ? '❚❚ pause' : '▶ play';
    tick();
  };
  play.onclick = toggle_play;
  const speed = el('button', 'ctl', sp[0][0]);
  speed.onclick = () => {
    st.speed = (st.speed + 1) % sp.length;
    speed.textContent = sp[st.speed][0];
    tick();
  };
  const frames = el('div', 'frames');
  const stop_at = (i) => { st.frame = i; st.play = false; play.textContent = '▶ play'; draw();
    tick(); };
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
    if (st.flip) { st.play = false; play.textContent = '▶ play'; }
    build().then(tick);
  };
  if (qtabs.some(t => (t.frames ?? q.frames ?? 5) > 1)) controls.append(play, speed, frames);
  if (qtabs[0].panes.length >= 2) controls.append(flip);

  const pick_hint = many ? `"${si + 1} b" (or several: "${si + 1} a c")` :
    `"${si + 1} left" or "${si + 1} right"`;
  const { prev, next } = navigation(si, main, `answer in chat: ${pick_hint} · space play ` +
    `· ← → frame · f ${many ? 'cycle' : 'flip'} · n / p step`);

  document.onkeydown = (e) => {
    if (e.key === ' ') { e.preventDefault(); toggle_play(); }
    else if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
      st.frame = (st.frame + (e.key === 'ArrowRight' ? 1 : n - 1)) % n;
      st.play = false; play.textContent = '▶ play'; draw(); tick();
    } else if (e.key === 'f' && qtabs[0].panes.length === 2) flip.onclick();
    else step_keys(e, prev, next);
  };
  build().then(tick);
}

function navigation(si, main, hint) {
  const nav = el('div', 'nav');
  const prev = el('button', 'ctl', '← previous');
  prev.disabled = si === 0;
  prev.onclick = () => show(si - 1);
  const next = el('button', 'ctl', 'next →');
  next.disabled = si + 1 === steps.length;
  next.onclick = () => show(si + 1);
  nav.append(prev, el('span', 'hint', hint), next);
  main.append(nav);
  return { prev, next };
}

function step_keys(e, prev, next) {
  if (e.key === 'n' && !next.disabled) next.onclick();
  else if (e.key === 'p' && !prev.disabled) prev.onclick();
}

function dots() {
  const d = document.querySelector('.dots');
  d.replaceChildren(...steps.map((s, i) => {
    const b = el('button', 'dot' + (i === current ? ' on' : ''), String(i + 1));
    b.title = s.q.title + (s.sub ? ` · ${s.sub.label}` : '');
    b.onclick = () => show(i);
    return b;
  }));
}

document.addEventListener('DOMContentLoaded', () => {
  flatten();
  document.title = title;
  const top = el('div', 'top');
  top.append(el('h1', null, title), el('div', 'dots'));
  document.body.prepend(top);
  const n = parseInt(location.hash.slice(1), 10);
  show(n >= 1 && n <= steps.length ? n - 1 : 0);
});
