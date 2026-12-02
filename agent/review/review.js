// compare page for the user's visual choices (playbooks/review.txt). The user answers in
// chat ("2 right", "3 left"), the page has no form. The page sets `title` and `questions`:
// { id, title, look, why, cell, frames, names, ms, hold, tabs: [{ name, cell, panes:
// [{ label, src, text }] }] }. A question with more than two panes per tab becomes one
// step per candidate: left the first pane, right the candidate. Every step is numbered;
// one step on screen, left | right, playing in sync. A pane is a strip of `frames` cells
// (`cell` px square, 1x; a tab's cell wins). ms: a frame's time at game speed, hold: the
// last frame's extra ms (350).
const speeds = [['normal', 170], ['game speed', 100], ['slow', 400]];
const hold_ms = 350, flip_ms = 600, stage_w = 1020;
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

// one step per left | right pair
const steps = [];
function flatten() {
  for (const q of questions) {
    const k = Math.max(...q.tabs.map(t => t.panes.length));
    if (k <= 2) { steps.push({ q, tabs: q.tabs, sub: null }); continue; }
    for (let i = 1; i < k; i++) {
      const tabs = q.tabs.filter(t => t.panes[i]).map(t => ({ ...t,
        panes: [t.panes[0], t.panes[i]] }));
      steps.push({ q, tabs, sub: q.tabs[0].panes[i] });
    }
  }
}

let current = 0, timer = null;

function show(si) {
  clearTimeout(timer);
  current = si;
  history.replaceState(null, '', '#' + (si + 1));
  const { q, tabs: qtabs, sub } = steps[si];
  const st = { tab: 0, frame: 0, play: true, speed: 0, flip: false, side: 0 };
  const sp = q.ms ? [['game speed', q.ms], ['slow', q.ms * 4]] : speeds;
  const hold = q.hold ?? hold_ms;
  const main = document.querySelector('main');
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

  const n = q.frames ?? 5;
  let panes = [], cell = q.cell ?? 48;
  for (const t of qtabs) for (const p of t.panes) load(p.src);
  async function build() {
    const t = qtabs[st.tab];
    cell = t.cell ?? q.cell ?? 48;
    const count = st.flip ? 1 : t.panes.length;
    const zoom = Math.max(2, Math.min(8, Math.floor((stage_w - 20 * (count - 1)) /
      (count * cell))));
    const list = st.flip ? [t.panes[st.side]] : t.panes;
    const sides = st.flip ? [st.side] : list.map((_, i) => i);
    const imgs = await Promise.all(list.map(p => load(p.src)));
    stage.replaceChildren();
    panes = [];
    for (const [i, p] of list.entries()) {
      const pane = el('div', 'pane');
      const right = sides[i] === 1;
      const tag = el('div', 'tag' + (right ? ' b' : ''));
      tag.append(el('b', null, right ? 'right' : 'left'), el('span', null, p.label));
      const c = el('canvas');
      c.width = c.height = cell * zoom;
      pane.append(tag, c);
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
      g.drawImage(p.img, st.frame * cell, 0, cell, cell, 0, 0, cell * p.zoom, cell * p.zoom);
    }
    frames.querySelectorAll('button').forEach((b, i) => b.classList.toggle('on',
      i === st.frame));
  }
  function tick() {
    clearTimeout(timer);
    if (st.flip) {
      timer = setTimeout(() => { st.side ^= 1; build().then(tick); }, flip_ms);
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
  for (let i = 0; i < n; i++) {
    const b = el('button', null, q.names ? q.names[i] : String(i + 1));
    if (q.names) b.style.width = 'auto', b.style.padding = '0 10px';
    b.onclick = () => { st.frame = i; st.play = false; play.textContent = '▶ play'; draw();
      tick(); };
    frames.append(b);
  }
  const flip = el('button', 'ctl', 'A/B flip');
  flip.title = 'one spot, left and right alternate';
  flip.onclick = () => {
    st.flip = !st.flip;
    flip.classList.toggle('on', st.flip);
    if (st.flip) { st.play = false; play.textContent = '▶ play'; }
    build().then(tick);
  };
  if (n > 1) controls.append(play, speed, frames);
  if (qtabs[0].panes.length === 2) controls.append(flip);

  const nav = el('div', 'nav');
  const prev = el('button', 'ctl', '← previous');
  prev.disabled = si === 0;
  prev.onclick = () => show(si - 1);
  const next = el('button', 'ctl', 'next →');
  next.disabled = si + 1 === steps.length;
  next.onclick = () => show(si + 1);
  nav.append(prev, el('span', 'hint', `answer in chat: "${si + 1} left" or ` +
    `"${si + 1} right" · space play · ← → frame · f flip · n / p step`), next);
  main.append(nav);

  document.onkeydown = (e) => {
    if (e.key === ' ') { e.preventDefault(); toggle_play(); }
    else if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
      st.frame = (st.frame + (e.key === 'ArrowRight' ? 1 : n - 1)) % n;
      st.play = false; play.textContent = '▶ play'; draw(); tick();
    } else if (e.key === 'f' && qtabs[0].panes.length === 2) flip.onclick();
    else if (e.key === 'n' && !next.disabled) next.onclick();
    else if (e.key === 'p' && !prev.disabled) prev.onclick();
  };
  build().then(tick);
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
