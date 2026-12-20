// highlight.js's tests: node --test 'agent/web/*.test.js' (the gate, when agent/web changes)
'use strict';
const test = require('node:test');
const assert = require('node:assert');
const { tokenize, html, langOf } = require('./highlight.js');

const kinds = (line, lang, state) => tokenize(line, lang, state).tokens
  .filter(t => t.c).map(t => t.c + ':' + t.t);

test('zig: keywords, types, builtins, numbers, strings, a comment to the end', () => {
  assert.deepStrictEqual(kinds('pub fn at(x: u32) Rgba { return @intCast(0x1f); } // "no"', 'zig'),
    ['k:pub', 'k:fn', 't:u32', 't:Rgba', 'k:return', 'b:@intCast', 'n:0x1f', 'c:// "no"']);
  assert.deepStrictEqual(kinds('const s = "a \\" b"; // it\'s', 'zig'),
    ['k:const', 's:"a \\" b"', "c:// it's"]);
});

test('zig: a multi line string is one string, whatever it holds', () => {
  assert.deepStrictEqual(kinds('    \\\\usage: zig run "x" // not a comment', 'zig'),
    ['s:\\\\usage: zig run "x" // not a comment']);
});

test('quotes inside comments stay comment; names are not cut inside words', () => {
  assert.deepStrictEqual(kinds('x = 1 # say "hi" it\'s', 'py'), ['n:1', 'c:# say "hi" it\'s']);
  assert.deepStrictEqual(kinds('const x2 = ifx;', 'zig'), ['k:const']);
});

test('block comments and triple quotes carry to the next line', () => {
  const first = tokenize('a /* open', 'js');
  assert.strictEqual(first.state, 'block');
  const second = tokenize('still */ let b', 'js', first.state);
  assert.deepStrictEqual(second.tokens.filter(t => t.c).map(t => t.c + ':' + t.t),
    ['c:still */', 'k:let']);
  const doc = tokenize('x = """doc', 'py');
  assert.strictEqual(doc.state, 'triple"');
  assert.strictEqual(tokenize('end""" + 1', 'py', doc.state).tokens[0].t, 'end"""');
  assert.strictEqual(tokenize('theorem a /- x', 'lean').state, 'block');
});

test('html escapes and marks the changed part across tokens', () => {
  const { tokens } = tokenize('const a = "<b>";', 'zig');
  const want = '<span class="k">const</span> a = <span class="s">&quot;&lt;b&gt;&quot;</span>;';
  assert.strictEqual(html(tokens), want);
  assert.strictEqual(html(tokenize('ab cd', 'txt').tokens, 1, 4), 'a<mark class="x">b c</mark>d');
  assert.strictEqual(html(tokenize('fn x', 'zig').tokens, 1, 3),
    '<span class="k">f<mark class="x">n</mark></span><mark class="x"> </mark>x');
});

test('languages by path; unknown files are plain', () => {
  assert.strictEqual(langOf('src/game/Game.zig'), 'zig');
  assert.strictEqual(langOf('.githooks/post-commit'), 'sh');
  assert.strictEqual(langOf('agent/rules.txt'), null);
  assert.deepStrictEqual(kinds('const fn "x"', null), []);
});
