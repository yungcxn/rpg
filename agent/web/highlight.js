// highlight: a small tokenizer of our own for the history's diffs (no library): zig, and by word
// lists lean, python, js and shell; json strings and numbers; any other file plain. One line at
// a time, a block comment or triple quote carried to the next as state; tested by
// highlight.test.js (node --test 'agent/web/*.test.js')
(() => {
'use strict';

const words = s => new Set(s.split(' '));

const langs = {
  zig: {
    line: ['//'],
    keywords: words('const var fn pub return if else while for switch break continue defer ' +
      'errdefer try catch orelse and or comptime inline struct enum union error test ' +
      'unreachable undefined null true false extern export packed align threadlocal noreturn ' +
      'opaque noalias callconv asm volatile allowzero nosuspend suspend resume linksection'),
    types: words('u8 u16 u32 u64 u128 i8 i16 i32 i64 i128 f16 f32 f64 f80 f128 usize isize ' +
      'bool void type anytype anyerror comptime_int comptime_float noreturn anyopaque'),
    builtins: true, capitals: true, multiline: '\\\\', quotes: '"\'',
  },
  lean: {
    line: ['--'], block: ['/-', '-/'],
    keywords: words('theorem lemma def structure inductive where match with fun let have show ' +
      'by import open namespace end section variable instance class if then else do return ' +
      'abbrev example private protected partial mutual deriving at intro exact simp omega ' +
      'decide rfl cases induction calc'),
    types: words('Nat Int Bool Prop Type List Array Fin UInt8 UInt32 UInt64 String'),
    capitals: true, quotes: '"',
  },
  py: {
    line: ['#'], triple: true,
    keywords: words('def class return if elif else for while in not and or import from as with ' +
      'try except finally raise pass None True False lambda yield global nonlocal assert del ' +
      'break continue is'),
    types: words('int float str bool list dict tuple set bytes'),
    capitals: true, quotes: '"\'',
  },
  js: {
    line: ['//'], block: ['/*', '*/'],
    keywords: words('const let var function return if else for while of in new class extends ' +
      'import export from async await try catch finally throw typeof instanceof null undefined ' +
      'true false this switch case break continue default do'),
    types: words(''), capitals: true, quotes: '"\'`',
  },
  sh: {
    line: ['#'],
    keywords: words('if then else elif fi for do done case esac while function return exit in ' +
      'local export set'),
    types: words(''), quotes: '"\'',
  },
  json: { line: [], keywords: words('true false null'), types: words(''), quotes: '"' },
};

function langOf(path) {
  const ext = (path.match(/\.([a-z]+)$/) || [])[1];
  if (ext === 'zig' || ext === 'zon') return 'zig';
  if (ext === 'lean') return 'lean';
  if (ext === 'py') return 'py';
  if (ext === 'js' || ext === 'mjs') return 'js';
  if (ext === 'sh' || path.startsWith('.githooks/')) return 'sh';
  if (ext === 'json' || ext === 'jsonl') return 'json';
  return null;
}

// a line as tokens [{c, t}] (c: '' plain, k keyword, t type, s string, n number, c comment,
// b builtin); state: null or the block that is still open ('block', 'triple"' ...)
function tokenize(text, lang, state = null) {
  const L = langs[lang];
  const out = [];
  const push = (c, t) => { if (t) out.push({ c, t }); };
  if (!L) { push('', text); return { tokens: out, state: null }; }
  let i = 0;
  if (state) {
    const close = state === 'block' ? L.block[1] : state.slice(6).repeat(3);
    const end = text.indexOf(close);
    const kind = state === 'block' ? 'c' : 's';
    if (end < 0) { push(kind, text); return { tokens: out, state }; }
    push(kind, text.slice(0, end + close.length));
    i = end + close.length;
    state = null;
  }
  if (L.multiline && text.trimStart().startsWith(L.multiline)) {
    const at = text.indexOf(L.multiline);
    push('', text.slice(0, at));
    push('s', text.slice(at));
    return { tokens: out, state: null };
  }
  let plain = '';
  const flush = () => { push('', plain); plain = ''; };
  while (i < text.length) {
    const rest = text.slice(i);
    const comment = L.line.find(m => rest.startsWith(m));
    if (comment) { flush(); push('c', rest); break; }
    if (L.block && rest.startsWith(L.block[0])) {
      flush();
      const end = text.indexOf(L.block[1], i + L.block[0].length);
      if (end < 0) { push('c', rest); return { tokens: out, state: 'block' }; }
      push('c', text.slice(i, end + L.block[1].length));
      i = end + L.block[1].length;
      continue;
    }
    const ch = text[i];
    if (L.triple && (rest.startsWith('"""') || rest.startsWith("'''"))) {
      flush();
      const q = rest.slice(0, 3);
      const end = text.indexOf(q, i + 3);
      if (end < 0) { push('s', rest); return { tokens: out, state: 'triple' + q[0] }; }
      push('s', text.slice(i, end + 3));
      i = end + 3;
      continue;
    }
    if (L.quotes.includes(ch)) {
      flush();
      let j = i + 1;
      while (j < text.length && text[j] !== ch) j += text[j] === '\\' ? 2 : 1;
      push('s', text.slice(i, j + 1));
      i = j + 1;
      continue;
    }
    const word = rest.match(/^@?[A-Za-z_][A-Za-z0-9_]*/);
    if (word && /[A-Za-z0-9_]/.test(text[i - 1] || ' ') === false) {
      flush();
      const w = word[0];
      let c = '';
      if (w[0] === '@') c = L.builtins ? 'b' : '';
      else if (L.keywords.has(w)) c = 'k';
      else if (L.types.has(w) || (L.capitals && /^[A-Z][a-z0-9]/.test(w))) c = 't';
      if (w[0] === '@' && !L.builtins) { plain += '@'; i += 1; continue; }
      push(c, w);
      i += w.length;
      continue;
    }
    const num = rest.match(/^(0x[0-9a-fA-F_]+|[0-9][0-9_]*(\.[0-9_]+)?([eE][-+]?[0-9]+)?)/);
    if (num && !/[A-Za-z0-9_]/.test(text[i - 1] || ' ')) {
      flush();
      push('n', num[0]);
      i += num[0].length;
      continue;
    }
    plain += ch;
    i += 1;
  }
  flush();
  return { tokens: out, state: null };
}

const escape = s => s.replace(/[&<>"]/g, c =>
  ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' })[c]);

// the tokens as html, the chars in [from, to) wrapped in <mark class="x"> (the changed part of a
// line)
function html(tokens, from = -1, to = -1) {
  let out = '';
  let at = 0;
  for (const { c, t } of tokens) {
    let piece = '';
    const cuts = [0, t.length];
    for (const edge of [from - at, to - at]) if (edge > 0 && edge < t.length) cuts.push(edge);
    cuts.sort((a, b) => a - b);
    for (let k = 0; k + 1 < cuts.length; k++) {
      const part = escape(t.slice(cuts[k], cuts[k + 1]));
      if (!part) continue;
      const inside = at + cuts[k] >= from && at + cuts[k + 1] <= to && from < to;
      piece += inside ? `<mark class="x">${part}</mark>` : part;
    }
    out += c ? `<span class="${c}">${piece}</span>` : piece;
    at += t.length;
  }
  return out;
}

// its own scope: a page's names (words, escape) never clash with these
const api = { tokenize, html, langOf };
if (typeof module !== 'undefined') module.exports = api;
else Object.assign(globalThis, api);
})();
