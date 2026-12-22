// review.js's tests: node --test 'agent/web/*.test.js' (the gate, when agent/web changes)
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { fit } = require('./review.js');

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
});
