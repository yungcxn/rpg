// renders `questions` (set by the page) as cards; a pick plus an optional note posts one
// line to /answer (agent/tools/review.zig appends it to answers.txt)
function el(tag, cls, text) {
  const e = document.createElement(tag);
  if (cls) e.className = cls;
  if (text) e.textContent = text;
  return e;
}

function figure(f) {
  const fig = el('figure');
  const img = el('img');
  img.src = f.src;
  if (f.scale) img.addEventListener('load', () => { img.width = img.naturalWidth * f.scale; });
  fig.append(img);
  if (f.cap) fig.append(el('figcaption', null, f.cap));
  return fig;
}

function render(q) {
  const s = el('section', 'q');
  s.append(el('h2', null, q.title), el('p', 'why', q.why));
  if (q.compare) {
    const c = el('div', 'compare');
    q.compare.forEach(f => c.append(figure(f)));
    s.append(c);
  }
  const grid = el('div', 'options');
  let picked = null;
  const button = el('button', null, 'Send');
  button.disabled = true;
  q.options.forEach(o => {
    const card = el('div', 'opt');
    const h = el('h3', null, o.label);
    if (o.rec) h.append(el('span', 'rec', 'recommended'));
    card.append(h, el('p', null, o.text));
    if (o.imgs) {
      const imgs = el('div', 'imgs');
      o.imgs.forEach(f => imgs.append(figure(f)));
      card.append(imgs);
    }
    card.addEventListener('click', () => {
      grid.querySelectorAll('.opt').forEach(x => x.classList.remove('picked'));
      card.classList.add('picked');
      picked = o.label;
      button.disabled = false;
    });
    grid.append(card);
  });
  s.append(grid);
  const send = el('div', 'send');
  const note = el('textarea');
  note.placeholder = 'note (optional)';
  const state = el('span', 'state');
  button.addEventListener('click', async () => {
    const body = `q=${q.id} | choice=${picked} | note=${note.value.trim()}`;
    const r = await fetch('/answer', { method: 'POST', body });
    state.textContent = r.ok ? 'saved ✓' : 'error';
  });
  send.append(note, button, state);
  s.append(send);
  return s;
}

document.addEventListener('DOMContentLoaded', () => {
  document.querySelector('main').append(...questions.map(render));
});
