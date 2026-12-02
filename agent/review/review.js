// compare page for the user's visual choices (playbooks/review.txt). The page sets
// `title` and `questions`: { id, title, look, why, cell, frames, names, tabs: [{ name,
// panes: [{ label, src }] }], options: [{ label, text, rec }] }. Every pane is a strip of
// `frames` cells (`cell` px square, 1x); panes play in sync, side by side (2 panes: an
// A/B flip too). A pick plus a note posts one line to /answer (agent/tools/review.zig).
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

let current = 0, timer = null;
const done = new Set();

function show(qi) {
  clearTimeout(timer);
  current = qi;
  const q = questions[qi];
  const st = { tab: 0, frame: 0, play: true, speed: 0, flip: false, side: 0,
    pick: null };
  const main = document.querySelector('main');
  main.replaceChildren();
  dots();
  main.append(el('div', 'step', `Question ${qi + 1} of ${questions.length}`),
    el('h2', null, q.title), el('p', 'look', q.look));
  if (q.why) main.append(el('p', 'why', q.why));
  const tabs = el('div', 'tabs');
  if (q.tabs.length > 1) main.append(tabs);
  const stage = el('div', 'stage');
  const controls = el('div', 'controls');
  main.append(stage, controls);

  const cell = q.cell ?? 48, n = q.frames ?? 5;
  let panes = [];
  async function build() {
    const t = q.tabs[st.tab];
    const count = st.flip ? 1 : t.panes.length;
    const zoom = Math.max(2, Math.min(8, Math.floor((stage_w - 20 * (count - 1)) /
      (count * cell))));
    stage.replaceChildren();
    panes = [];
    const list = st.flip ? [t.panes[st.side]] : t.panes;
    for (const [i, p] of list.entries()) {
      const pane = el('div', 'pane');
      const after = t.panes.length === 2 && (st.flip ? st.side : i) === 1;
      const tag = el('div', 'tag' + (after ? ' b' : ''), p.label);
      const c = el('canvas');
      c.width = c.height = cell * zoom;
      pane.append(tag, c);
      stage.append(pane);
      panes.push({ c, img: await load(p.src), zoom, tag });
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
    if (!st.play) return;
    const last = st.frame === n - 1;
    timer = setTimeout(() => { st.frame = (st.frame + 1) % n; draw(); tick(); },
      speeds[st.speed][1] + (last ? hold_ms : 0));
  }

  q.tabs.forEach((t, i) => {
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
  const speed = el('button', 'ctl', speeds[0][0]);
  speed.onclick = () => {
    st.speed = (st.speed + 1) % speeds.length;
    speed.textContent = speeds[st.speed][0];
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
  flip.title = 'one spot, before and after alternate';
  flip.onclick = () => {
    st.flip = !st.flip;
    flip.classList.toggle('on', st.flip);
    if (st.flip) { st.play = false; play.textContent = '▶ play'; }
    build().then(tick);
  };
  controls.append(play, speed, frames);
  if (q.tabs[0].panes.length === 2) controls.append(flip);
  controls.append(el('span', 'hint', 'space play · ← → frame · f flip · 1-5 pick'));

  const choices = el('div', 'choices');
  const note = el('textarea');
  note.placeholder = 'note (optional)';
  const go = el('button', 'go', qi + 1 < questions.length ? 'Save & next' : 'Save');
  go.disabled = true;
  q.options.forEach((o, i) => {
    const c = el('button', 'choice');
    const b = el('b', null, `${i + 1} · ${o.label}`);
    if (o.rec) b.append(el('i', 'rec', 'recommended'));
    c.append(b, el('span', null, o.text));
    c.onclick = () => {
      st.pick = o.label;
      choices.querySelectorAll('.choice').forEach(x => x.classList.toggle('on', x === c));
      go.disabled = false;
    };
    choices.append(c);
  });
  go.onclick = async () => {
    const body = `q=${q.id} | choice=${st.pick} | note=${note.value.trim()}`;
    const r = await fetch('/answer', { method: 'POST', body });
    if (!r.ok) { go.textContent = 'error, retry'; return; }
    done.add(qi);
    if (qi + 1 < questions.length) show(qi + 1);
    else { dots(); go.textContent = 'Saved ✓ all done'; }
  };
  const send = el('div', 'send');
  send.append(note, go);
  main.append(choices, send);

  document.onkeydown = (e) => {
    if (e.target === note) return;
    if (e.key === ' ') { e.preventDefault(); toggle_play(); }
    else if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') {
      st.frame = (st.frame + (e.key === 'ArrowRight' ? 1 : n - 1)) % n;
      st.play = false; play.textContent = '▶ play'; draw(); tick();
    } else if (e.key === 'f' && q.tabs[0].panes.length === 2) flip.onclick();
    else if (/^[1-9]$/.test(e.key)) choices.children[+e.key - 1]?.click();
    else if (e.key === 'Enter' && !go.disabled) go.onclick();
  };
  build().then(tick);
}

function dots() {
  const d = document.querySelector('.dots');
  d.replaceChildren(...questions.map((q, i) => {
    const b = el('button', 'dot' + (i === current ? ' on' : '') + (done.has(i) ? ' done' : ''),
      String(i + 1));
    b.title = q.title;
    b.onclick = () => show(i);
    return b;
  }));
}

document.addEventListener('DOMContentLoaded', () => {
  document.title = title;
  const top = el('div', 'top');
  top.append(el('h1', null, title), el('div', 'dots'));
  document.body.prepend(top);
  const n = parseInt(location.hash.slice(1), 10);
  show(n >= 1 && n <= questions.length ? n - 1 : 0);
});
