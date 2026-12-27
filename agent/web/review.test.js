// review.js's tests: node --test 'agent/web/*.test.js' (the gate, when agent/web changes)
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { fit, frame_at, place_of, tab_named, pick_of, is_shown_row, sound_board } =
  require('./review.js');

const pane = { count: 2, cell: [124, 110], width: 1806, height: 960, dpr: 1 };

test('two panes take the biggest whole zoom that fits width and height', () => {
  assert.deepStrictEqual(fit(pane), { row: 2, zoom: 7 });
  assert.deepStrictEqual(fit({ ...pane, height: 500 }), { row: 2, zoom: 4 });
  assert.deepStrictEqual(fit({ ...pane, cell: [16, 16] }), { row: 2, zoom: 8 });
});

test('the zoom is in device px, whole at any ratio', () => {
  assert.deepStrictEqual(fit({ ...pane, dpr: 2 }), { row: 2, zoom: 14 });
  assert.deepStrictEqual(fit({ ...pane, width: 1445, height: 768, dpr: 1.25 }),
    { row: 2, zoom: 7 });
  assert.deepStrictEqual(fit({ ...pane, zoom: 3, dpr: 1.5 }), { row: 2, zoom: 5 });
  assert.deepStrictEqual(fit({ ...pane, zoom: 1, dpr: 0.5 }), { row: 2, zoom: 1 });
});

test('a narrow window lowers the zoom and keeps them side by side', () => {
  assert.deepStrictEqual(fit({ ...pane, width: 600 }), { row: 2, zoom: 2 });
  assert.deepStrictEqual(fit({ ...pane, width: 600, zoom: 5 }), { row: 2, zoom: 2 });
  assert.deepStrictEqual(fit({ ...pane, width: 268 }), { row: 2, zoom: 1 });
});

test('two wrap only when even 1x is too wide, four and more to stay clear', () => {
  assert.deepStrictEqual(fit({ ...pane, width: 267 }), { row: 1, zoom: 2 });
  const four = { count: 4, cell: [208, 120], width: 1800, height: 960, dpr: 1 };
  assert.deepStrictEqual(fit(four), { row: 2, zoom: 4 });
  assert.deepStrictEqual(fit({ ...four, cell: [48, 48] }), { row: 4, zoom: 8 });
  assert.deepStrictEqual(fit({ ...four, width: 100 }), { row: 1, zoom: 1 });
  const eight = { count: 8, cell: [176, 64], width: 1791, height: 620, dpr: 1 };
  assert.deepStrictEqual(fit(eight), { row: 3, zoom: 3 });
  assert.deepStrictEqual(fit({ ...eight, count: 3 }), { row: 3, zoom: 3 });
  // three and more asked for bigger wrap until they are
  assert.deepStrictEqual(fit({ count: 3, cell: [340, 96], width: 1806, height: 620, dpr: 1,
    zoom: 5 }), { row: 1, zoom: 5 });
  assert.deepStrictEqual(fit({ count: 7, cell: [136, 118], width: 1806, height: 620, dpr: 1,
    zoom: 6 }), { row: 2, zoom: 6 });
  assert.deepStrictEqual(fit({ ...eight, count: 5, width: 2430 }), { row: 3, zoom: 4 });
});

test('three whole game views wrap before they fall to 1x', () => {
  const views = { count: 3, cell: [320, 180], width: 1806, height: 620, dpr: 1 };
  assert.deepStrictEqual(fit(views), { row: 2, zoom: 2 });
  assert.deepStrictEqual(fit({ ...views, width: 2000 }), { row: 3, zoom: 2 });
});

test('a frame by the clock: the last one held, then the loop starts over', () => {
  const loop = { frames: 3, frame_ms: 33, hold: 500 };
  const seen = [-40, 0, 32, 33, 66, 98, 598, 599, 632].map(ms => frame_at(ms, loop));
  assert.deepStrictEqual(seen, [0, 0, 0, 1, 2, 2, 2, 0, 1]);
});

test('a hash opens a step, a tab and a frame; with chapters both numbers name the step', () => {
  const plain = ['1', '2', '3'];
  assert.deepStrictEqual(place_of('2.3.14', plain), { step: 1, tab: 2, frame: 13 });
  assert.deepStrictEqual(place_of('3', plain), { step: 2, tab: undefined, frame: undefined });
  assert.deepStrictEqual(place_of('', plain), { step: 0 });
  const chaptered = ['1.1', '1.2', '2.1', '10.1'];
  assert.deepStrictEqual(place_of('1.2.3.60', chaptered), { step: 1, tab: 2, frame: 59 });
  assert.strictEqual(place_of('2', chaptered).step, 2);
  assert.strictEqual(place_of('10.1', chaptered).step, 3);
  for (const hash of ['', 'overview', '2.7', '11'])
    assert.strictEqual(place_of(hash, chaptered), null);
});

test('the level looked at is found by its name, else the first tab', () => {
  const tabs = [{ name: 'level 1' }, { name: 'level 3' }];
  assert.strictEqual(tab_named(tabs, 'level 3'), 1);
  assert.strictEqual(tab_named(tabs, 'level 2'), 0);
});

test('the pick is a mark behind the name', () => {
  assert.deepStrictEqual(pick_of('the vaulter (my pick)'), { name: 'the vaulter', pick: true });
  assert.deepStrictEqual(pick_of('my pick of three'), { name: 'my pick of three', pick: false });
});

test('the table marks the rows of the step and the tab on screen', () => {
  const slots = ['light', 'light held', 'heavy', 'heavy held', 'heavy foe', 'level 1', 'level 2'];
  const shown = slots.filter(slot => is_shown_row(slot, 'Heavy', 'level 2'));
  assert.deepStrictEqual(shown, ['heavy', 'heavy held', 'level 2']);
});

// what sound_board needs of a browser, nothing more
function fake_page() {
  const heard = [], made = [];
  const node = (tag) => {
    const classes = new Set();
    const n = { tag, kids: [], append: (...kids) => n.kids.push(...kids),
      classList: { add: (...c) => c.forEach(x => classes.add(x)),
        remove: (...c) => c.forEach(x => classes.delete(x)) } };
    made.push(n);
    return n;
  };
  globalThis.document = { createElement: node };
  globalThis.fetch = async (src) => ({ arrayBuffer: async () => src });
  globalThis.AudioContext = class {
    async resume() {}
    async decodeAudioData(src) { return src; }
    createBufferSource() {
      const s = { connect() {}, stop: () => s.onended?.() };
      s.start = () => { heard.push(s.buffer); setTimeout(() => s.onended(), 1); };
      return s;
    }
  };
  return { heard, made, node };
}

test('a sound board: a cell plays once, a level its whole set, an event every set', async () => {
  const { heard, made, node } = fake_page();
  const panes = ['swing', 'hit 1'].flatMap(event => ['wire', 'torch'].flatMap(set =>
    [1, 2].map(level => ({ label: `${event} / ${set} / ${level}`,
      audio: `${event[0]}${set[0]}${level}` }))));
  sound_board(panes, node('div'), node('div'));
  const buttons = (text) => made.filter(n => n.tag === 'button' && n.textContent === text);
  assert.strictEqual(buttons('♪').length, panes.length);
  const heard_after = async (button) => {
    heard.length = 0;
    button.onclick();
    await new Promise(done => setTimeout(done, 900));
    return heard.join(' ');
  };
  assert.strictEqual(await heard_after(buttons('♪')[5]), 'hw2');
  assert.strictEqual(await heard_after(buttons('▶ 2')[1]), 'st2 ht2');
  assert.strictEqual(await heard_after(buttons('hit 1')[0]), 'hw1 hw2 ht1 ht2');
});
