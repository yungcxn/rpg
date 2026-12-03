// who speaks how: each speaker is a row (how fast its text types, which letters get a blip,
// its chip sounds, pitch and contour), so a new speaker only adds a row. the game asks for
// the blip of the letter that typed this tick: vowels open, consonants clip, spaces and
// punctuation rest (their pauses are the speaker's pace). a person's pitch moves per word
// by a hash of the word (same text, same mumble), falls over a sentence, rises into a
// question and at a comma, falls at a full stop, lifts and swells on an !; emphasis
// (*bold*, _cursive_) speaks up. a machine steps through fixed pitches by the letter's bits.
const std = @import("std");
const text = @import("text.zig");
const sfx = @import("sfx.zig");
const Sfx = sfx.Sfx;

// ticks a letter types, ticks more after a comma and after . ! ? (the old timing as default)
pub const Pace = struct { letter: u8 = 2, comma: u8 = 6, stop: u8 = 12 };

// which letters get a blip: each, or the first of a word
pub const On = enum { letter, word };

pub const Row = struct {
    pace: Pace,
    on: On,
    // the blips of the vowels a e i o u, then of the consonants that stop, hiss and hum
    vowels: [5]Sfx,
    stop: Sfx,
    hiss: Sfx,
    hum: Sfx,
    // semitones over the sounds as rendered
    semis: f32 = 0,
    // semitones a word moves by its hash and a sentence falls over its length
    contour: f32 = 0,
    // share of the punctuation's rises and falls (1 a person, 0 none)
    lilt: f32 = 0,
    // a machine: semitone steps picked by the letter's bits, no contour
    steps: ?[4]f32 = null,
    gain: u8,

    fn of(row: Row, c: Class) Sfx {
        return switch (c) {
            .a, .e, .i, .o, .u => row.vowels[@backingInt(c)],
            .stop => row.stop,
            .hiss => row.hiss,
            .hum => row.hum,
        };
    }
};

// a person babbles, a blip a letter, at 30 letters a second (the user found 20 slow,
// 2026-12-03); the princess speaks at the sounds' own pitch, other people a row each with
// their own semis
pub const person: Row = .{
    .pace = .{ .letter = 2, .comma = 6, .stop = 12 },
    .on = .letter,
    .vowels = .{ .voice_a, .voice_e, .voice_i, .voice_o, .voice_u },
    .stop = .voice_stop,
    .hiss = .voice_hiss,
    .hum = .voice_hum,
    .contour = 1.5,
    .lilt = 1,
    .gain = 132,
};

// signs, notes and the well are read: a soft tick a word, quick
pub const sign: Row = .{
    .pace = .{ .letter = 1, .comma = 4, .stop = 8 },
    .on = .word,
    .vowels = @splat(.read),
    .stop = .read,
    .hiss = .read,
    .hum = .read,
    .contour = 1,
    .gain = 240,
};

// the fallen dish: radio tones on four low steps, hiss between
pub const dish: Row = .{
    .pace = .{ .letter = 2, .comma = 8, .stop = 16 },
    .on = .letter,
    .vowels = @splat(.dish_tone),
    .stop = .dish_hiss,
    .hiss = .dish_hiss,
    .hum = .dish_tone,
    .steps = .{ -5, -2, 0, 3 },
    .gain = 120,
};

// machines (and robots that talk, later): data chirps over static, even and fast
pub const machine: Row = .{
    .pace = .{ .letter = 1, .comma = 3, .stop = 8 },
    .on = .letter,
    .vowels = @splat(.chirp),
    .stop = .chirp_static,
    .hiss = .chirp_static,
    .hum = .chirp,
    .steps = .{ -5, 0, 4, 7 },
    .gain = 190,
};

pub const rows = [_]*const Row{ &person, &sign, &dish, &machine };

// every sound a voice may make
pub const sounds: sfx.Set = blk: {
    var s: sfx.Set = .empty;
    for (rows) |r| {
        for (r.vowels) |v| s.insert(v);
        for ([_]Sfx{ r.stop, r.hiss, r.hum }) |c| s.insert(c);
    }
    break :blk s;
};

pub const Blip = struct { sound: Sfx, gain: u8, pitch: i8 };

// the blip of letter `i` of `page` (the one that just typed), null when it rests
pub fn blip(row: *const Row, page: []const u8, i: usize) ?Blip {
    if (!std.ascii.isAlphabetic(page[i])) return null;
    const w = word_at(page, i);
    const said = switch (row.on) {
        .letter => row.of(class_of(page, w, i)),
        .word => if (w.first == i) row.vowels[0] else return null,
    };
    const s = sentence_at(page, i);
    var gain: f32 = @floatFromInt(row.gain);
    if (s.mark == '!') gain *= 1.25;
    const style = style_at(page, i);
    if (style == .bold) gain *= 1.15;
    const semis = if (row.steps) |steps|
        row.semis + steps[scramble(page[i]) & 3]
    else
        row.semis + lilt(row, page, w, s, i, style);
    return .{
        .sound = said,
        .gain = @intFromFloat(@min(@round(gain), sfx.full)),
        .pitch = pitch_of(semis),
    };
}

// a person's pitch in semitones: the word's level by its hash, a small step per letter, the
// fall over the sentence, the shape its punctuation gives, emphasis up
fn lilt(row: *const Row, page: []const u8, w: Word, s: Sentence, i: usize, style: text.Style) f32 {
    const levels = [4]f32{ -1, -1.0 / 3.0, 1.0 / 3.0, 1 };
    const h = w.hash;
    const k: u32 = @intCast(i - w.first);
    const step = @as(f32, @floatFromInt(scramble(h +% k) & 3)) / 3 - 0.5;
    const span: f32 = @floatFromInt(@max(s.end - s.start, 1));
    const pos = @as(f32, @floatFromInt(i - s.start)) / span;
    var semis = row.contour * (levels[h & 3] + 0.25 * step + 0.5 - pos);
    const along: f32 = if (w.last > w.first)
        @as(f32, @floatFromInt(i - w.first)) / @as(f32, @floatFromInt(w.last - w.first))
    else
        1;
    const shape: f32 = switch (end_mark(page, w)) {
        '?' => 4 * along,
        ',' => 1 * along,
        '.' => -1.5 * along,
        else => 0,
    };
    semis += row.lilt * (shape + @as(f32, if (s.mark == '!') 2 else 0));
    semis += switch (style) {
        .plain => 0,
        .bold => 1,
        .cursive => 1.5,
    };
    return semis;
}

const Class = enum { a, e, i, o, u, stop, hiss, hum };

fn class_of(page: []const u8, w: Word, i: usize) Class {
    return switch (std.ascii.toLower(page[i])) {
        'a' => .a,
        'e' => .e,
        'i' => .i,
        'o' => .o,
        'u' => .u,
        'y' => if (i == w.first) .hum else .i,
        'b', 'c', 'd', 'g', 'k', 'p', 'q', 't' => .stop,
        'f', 'h', 'j', 's', 'v', 'x', 'z' => .hiss,
        else => .hum,
    };
}

// a word: a run without spaces, its first and last letter and a hash of its letters
const Word = struct { start: usize, end: usize, first: usize, last: usize, hash: u32 };

fn word_at(page: []const u8, i: usize) Word {
    var start = i;
    while (start > 0 and !gap(page[start - 1])) start -= 1;
    var end = i;
    while (end < page.len and !gap(page[end])) end += 1;
    var w: Word = .{ .start = start, .end = end, .first = i, .last = i, .hash = 2166136261 };
    var seen = false;
    for (page[start..end], start..) |ch, k| {
        if (!std.ascii.isAlphabetic(ch)) continue;
        if (!seen) w.first = k;
        seen = true;
        w.last = k;
        w.hash = (w.hash ^ std.ascii.toLower(ch)) *% 16777619;
    }
    return w;
}

fn gap(ch: u8) bool {
    return ch == ' ' or ch == '\n';
}

// the punctuation that ends a word: the last of , . ! ? in it, 0 for none
fn end_mark(page: []const u8, w: Word) u8 {
    var mark: u8 = 0;
    for (page[w.start..w.end]) |ch| switch (ch) {
        ',', '.', '!', '?' => mark = ch,
        else => {},
    };
    return mark;
}

const Sentence = struct { start: usize, end: usize, mark: u8 };

fn stop(ch: u8) bool {
    return ch == '.' or ch == '!' or ch == '?';
}

// the sentence around `i`: from after the last . ! ? to the next one (its mark, 0 at the
// page's end)
fn sentence_at(page: []const u8, i: usize) Sentence {
    var start = i;
    while (start > 0 and !stop(page[start - 1])) start -= 1;
    var end = i;
    while (end < page.len and !stop(page[end])) end += 1;
    return .{ .start = start, .end = end, .mark = if (end < page.len) page[end] else 0 };
}

fn style_at(page: []const u8, i: usize) text.Style {
    var s: text.Style = .plain;
    for (page[0..i]) |ch| if (text.marker(ch)) |m| {
        s = text.toggle(s, m);
    };
    return s;
}

fn scramble(v0: u32) u32 {
    var v = v0 *% 0x9E3779B1;
    v = (v ^ v >> 16) *% 0x7FEB352D;
    v = (v ^ v >> 15) *% 0x846CA68B;
    return v ^ v >> 16;
}

// playback speed for `semis` in the mixer's pitch steps, clamped to what a voice can play
fn pitch_of(semis: f32) i8 {
    const speed = @exp2(semis / 12);
    const p = @round((speed - 1) * sfx.pitch_unit);
    return @intFromFloat(std.math.clamp(p, -128, 127));
}

const t = std.testing;

test "letters speak, spaces and punctuation rest" {
    const page = "Hey, how are _you_?";
    for (rows) |row| {
        for (page, 0..) |ch, i| {
            const b = blip(row, page, i);
            if (!std.ascii.isAlphabetic(ch)) try t.expect(b == null);
            if (b) |x| try t.expect(sounds.contains(x.sound));
        }
    }
    // a babble speaks every letter, vowels open in their own color
    for (page, 0..) |ch, i| {
        if (std.ascii.isAlphabetic(ch)) try t.expect(blip(&person, page, i) != null);
    }
    try t.expectEqual(Sfx.voice_e, blip(&person, page, 1).?.sound);
    try t.expectEqual(Sfx.voice_hiss, blip(&person, page, 0).?.sound);
    try t.expectEqual(Sfx.voice_hum, blip(&person, page, 14).?.sound);
}

test "a sign reads a tick a word, on its first letter" {
    const page = "*East:* the old road.";
    var n: usize = 0;
    for (page, 0..) |_, i| if (blip(&sign, page, i)) |b| {
        try t.expectEqual(Sfx.read, b.sound);
        try t.expect(i == 1 or page[i - 1] == ' ');
        n += 1;
    };
    try t.expectEqual(@as(usize, 4), n);
}

test "pitch: a question rises into its end, an ! lifts and swells, a full stop falls" {
    const ask = "Are you here?";
    const tell = "Are you here.";
    const shout = "Are you here!";
    const last = ask.len - 2;
    try t.expect(blip(&person, ask, last).?.pitch > blip(&person, tell, last).?.pitch);
    try t.expect(blip(&person, ask, last).?.pitch > blip(&person, ask, last - 3).?.pitch);
    try t.expect(blip(&person, shout, 0).?.pitch > blip(&person, tell, 0).?.pitch);
    try t.expect(blip(&person, shout, 0).?.gain > blip(&person, tell, 0).?.gain);
    // emphasis speaks up
    const plain = blip(&person, "so you know", 3).?;
    const cursive = blip(&person, "so _you_ know", 4).?;
    try t.expect(cursive.pitch > plain.pitch);
}

test "same word, same mumble; a machine steps through its four pitches evenly" {
    const a = blip(&person, "the old road and the pond", 2).?;
    const b = blip(&person, "the old road and the pond", 2).?;
    try t.expectEqual(a, b);
    const row = &machine;
    var seen: [4]bool = @splat(false);
    for ("sold out, *clunk* the coins") |ch| {
        const s = [1]u8{ch};
        const x = blip(&machine, &s, 0) orelse continue;
        var hit = false;
        for (row.steps.?, 0..) |st, k| {
            if (x.pitch != pitch_of(row.semis + st)) continue;
            seen[k] = true;
            hit = true;
        }
        try t.expect(hit);
    }
    try t.expectEqual([4]bool{ true, true, true, true }, seen);
}

test "pitch steps: an octave down is half speed, up clamps at the mixer's limit" {
    try t.expectEqual(@as(i8, 0), pitch_of(0));
    try t.expectEqual(@as(i8, -128), pitch_of(-12));
    try t.expectEqual(@as(i8, 127), pitch_of(12));
    try t.expectEqual(@as(i8, 31), pitch_of(2));
}

test "a person's vowels sing at e5 (i and u a little higher), a chirp at a6, a dish at c6" {
    const engine = @import("engine");
    const rate = engine.synth.rate;
    const e5 = @import("sounds").voice_hz;
    const Note = struct { s: Sfx, hz: f64 };
    const notes = [_]Note{
        .{ .s = .voice_a, .hz = e5 * 0.985 }, .{ .s = .voice_e, .hz = e5 * 1.015 },
        .{ .s = .voice_i, .hz = e5 * 1.103 }, .{ .s = .voice_u, .hz = e5 * 1.044 },
        .{ .s = .voice_o, .hz = e5 * 0.955 }, .{ .s = .chirp, .hz = 1760 },
        .{ .s = .dish_tone, .hz = 1046.5 },
    };
    const semitone = std.math.pow(f64, 2, 1.0 / 12.0);
    for (notes) |n| {
        const x = sfx.samples.get(n.s);
        const part = x[x.len / 8 .. x.len * 7 / 8];
        const at = engine.Meter.tone_power(part, n.hz, rate);
        const up = engine.Meter.tone_power(part, n.hz * semitone, rate);
        const down = engine.Meter.tone_power(part, n.hz / semitone, rate);
        try t.expect(at > 2 * @max(up, down));
    }
}
