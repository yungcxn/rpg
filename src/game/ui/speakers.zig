//! who speaks how: a row per speaker for typing pace, blips, pitch and contour

const std = @import("std");
const text = @import("text.zig");
const audio_sfx = @import("../audio/sfx.zig");
const recipes = @import("recipes");
const EngineAudioMixer = @import("engine:audio/Mixer.zig");
const EngineDevMeter = @import("engine:dev/Meter.zig");
const engine_audio_synth = @import("engine:audio/synth.zig");
const engine_shaders_hash = @import("engine:shaders/hash.zig");

// ticks a letter types, ticks more after a comma and after . ! ? (the old timing as default)
pub const Pace = struct { letter: u8 = 2, comma: u8 = 6, stop: u8 = 12 };

// which letters get a blip: each, or the first of a word
pub const On = enum { letter, word };

pub const Row = struct {
    pace: Pace,
    on: On,
    // the blips of the vowels a e i o u, then of the consonants that stop, hiss and hum
    vowels: [5]recipes.Id,
    stop: recipes.Id,
    hiss: recipes.Id,
    hum: recipes.Id,
    // semitones over the sounds as rendered
    semis: f32 = 0,
    // semitones a word moves by its hash and a sentence falls over its length
    contour: f32 = 0,
    // share of the punctuation's rises and falls (1 a person, 0 none)
    lilt: f32 = 0,
    // a machine: semitone steps picked by the letter's bits, no contour
    steps: ?[4]f32 = null,
    gain: u8,

    fn of(row: Row, class: Class) recipes.Id {
        return switch (class) {
            .a, .e, .i, .o, .u => row.vowels[@backingInt(class)],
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
pub const sounds: audio_sfx.Set = blk: {
    var set: audio_sfx.Set = .empty;
    for (rows) |row| {
        for (row.vowels) |vowel| set.insert(vowel);
        for ([_]recipes.Id{ row.stop, row.hiss, row.hum }) |sound| set.insert(sound);
    }
    break :blk set;
};

pub const Blip = struct { sound: recipes.Id, gain: u8, pitch: i8 };

// the blip of letter `i` of `page` (the one that just typed), null when it rests
pub fn blip(row: *const Row, page: []const u8, i: usize) ?Blip {
    if (!std.ascii.isAlphabetic(page[i])) return null;
    const word = word_at(page, i);
    const said = switch (row.on) {
        .letter => row.of(switch (std.ascii.toLower(page[i])) {
            'a' => .a,
            'e' => .e,
            'i' => .i,
            'o' => .o,
            'u' => .u,
            'y' => if (i == word.first) .hum else .i,
            'b', 'c', 'd', 'g', 'k', 'p', 'q', 't' => .stop,
            'f', 'h', 'j', 's', 'v', 'x', 'z' => .hiss,
            else => .hum,
        }),
        .word => if (word.first == i) row.vowels[0] else return null,
    };
    const sentence = sentence_at(page, i);
    var gain: f32 = @floatFromInt(row.gain);
    if (sentence.mark == '!') gain *= 1.25;
    const style = style_at(page, i);
    if (style == .bold) gain *= 1.15;
    const semis = if (row.steps) |steps|
        row.semis + steps[engine_shaders_hash.scramble(page[i]) & 3]
    else
        row.semis + lilt(row, page, word, sentence, i, style);
    return .{
        .sound = said,
        .gain = @intFromFloat(@min(@round(gain), EngineAudioMixer.full)),
        .pitch = pitch_of(semis),
    };
}

// a person's pitch in semitones: the word's level by its hash, a small step per letter, the
// fall over the sentence, the shape its punctuation gives, emphasis up
fn lilt(
    row: *const Row,
    page: []const u8,
    word: Word,
    sentence: Sentence,
    i: usize,
    style: text.Style,
) f32 {
    const levels = [4]f32{ -1, -1.0 / 3.0, 1.0 / 3.0, 1 };
    const hash = word.hash;
    const letter_in_word: u32 = @intCast(i - word.first);
    const step_bits = engine_shaders_hash.scramble(hash +% letter_in_word) & 3;
    const step = @as(f32, @floatFromInt(step_bits)) / 3 - 0.5;
    const span: f32 = @floatFromInt(@max(sentence.end - sentence.start, 1));
    const pos = @as(f32, @floatFromInt(i - sentence.start)) / span;
    var semis = row.contour * (levels[hash & 3] + 0.25 * step + 0.5 - pos);
    const along: f32 = if (word.last > word.first)
        @as(f32, @floatFromInt(i - word.first)) / @as(f32, @floatFromInt(word.last - word.first))
    else
        1;
    var end_mark: u8 = 0;
    for (page[word.start..word.end]) |letter| switch (letter) {
        ',', '.', '!', '?' => end_mark = letter,
        else => {},
    };
    const shape: f32 = switch (end_mark) {
        '?' => 4 * along,
        ',' => 1 * along,
        '.' => -1.5 * along,
        else => 0,
    };
    semis += row.lilt * (shape + @as(f32, if (sentence.mark == '!') 2 else 0));
    semis += switch (style) {
        .plain => 0,
        .bold => 1,
        .cursive => 1.5,
    };
    return semis;
}

const Class = enum { a, e, i, o, u, stop, hiss, hum };

// a word: a run without spaces, its first and last letter and a hash of its letters
const Word = struct { start: usize, end: usize, first: usize, last: usize, hash: u32 };

fn word_at(page: []const u8, i: usize) Word {
    const start = if (std.mem.findLastAny(u8, page[0..i], " \n")) |gap| gap + 1 else 0;
    const end = std.mem.findAnyPos(u8, page, i, " \n") orelse page.len;
    var word: Word = .{ .start = start, .end = end, .first = i, .last = i, .hash = 2166136261 };
    var seen = false;
    for (page[start..end], start..) |letter, index| {
        if (!std.ascii.isAlphabetic(letter)) continue;
        if (!seen) word.first = index;
        seen = true;
        word.last = index;
        word.hash = (word.hash ^ std.ascii.toLower(letter)) *% 16777619;
    }
    return word;
}

const Sentence = struct { start: usize, end: usize, mark: u8 };

// the sentence around `i`: from after the last . ! ? to the next one (its mark, 0 at the
// page's end)
fn sentence_at(page: []const u8, i: usize) Sentence {
    const start = if (std.mem.findLastAny(u8, page[0..i], ".!?")) |stop| stop + 1 else 0;
    const end = std.mem.findAnyPos(u8, page, i, ".!?") orelse page.len;
    return .{ .start = start, .end = end, .mark = if (end < page.len) page[end] else 0 };
}

fn style_at(page: []const u8, i: usize) text.Style {
    var style: text.Style = .plain;
    for (page[0..i]) |letter| if (text.marker(letter)) |mark| {
        style = text.layout.toggle(style, mark);
    };
    return style;
}

// playback speed for `semis` in the mixer's pitch steps, clamped to what a voice can play
fn pitch_of(semis: f32) i8 {
    const speed = @exp2(semis / 12);
    const steps = @round((speed - 1) * EngineAudioMixer.pitch_unit);
    return @intFromFloat(std.math.clamp(steps, -128, 127));
}

const t = std.testing;

test "letters speak, spaces and punctuation rest" {
    const page = "Hey, how are _you_?";
    for (rows) |row| {
        for (page, 0..) |letter, i| {
            const blipped = blip(row, page, i);
            if (!std.ascii.isAlphabetic(letter)) try t.expect(blipped == null);
            if (blipped) |got| try t.expect(sounds.contains(got.sound));
        }
    }
    // a babble speaks every letter, vowels open in their own color
    for (page, 0..) |letter, i| {
        if (std.ascii.isAlphabetic(letter)) try t.expect(blip(&person, page, i) != null);
    }
    try t.expectEqual(recipes.Id.voice_e, blip(&person, page, 1).?.sound);
    try t.expectEqual(recipes.Id.voice_hiss, blip(&person, page, 0).?.sound);
    try t.expectEqual(recipes.Id.voice_hum, blip(&person, page, 14).?.sound);
}

test "a sign reads a tick a word, on its first letter" {
    const page = "*East:* the old road.";
    var count: usize = 0;
    for (page, 0..) |_, i| if (blip(&sign, page, i)) |blipped| {
        try t.expectEqual(recipes.Id.read, blipped.sound);
        try t.expect(i == 1 or page[i - 1] == ' ');
        count += 1;
    };
    try t.expectEqual(@as(usize, 4), count);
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
    const first = blip(&person, "the old road and the pond", 2).?;
    const second = blip(&person, "the old road and the pond", 2).?;
    try t.expectEqual(first, second);
    const row = &machine;
    var seen: [4]bool = @splat(false);
    for ("sold out, *clunk* the coins") |letter| {
        const single = [1]u8{letter};
        const got = blip(&machine, &single, 0) orelse continue;
        var hit = false;
        for (row.steps.?, 0..) |step, k| {
            if (got.pitch != pitch_of(row.semis + step)) continue;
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
    const rate = engine_audio_synth.rate;
    const e5 = recipes.voice_hz;
    const Note = struct { sound: recipes.Id, hz: f64 };
    const notes = [_]Note{
        .{ .sound = .voice_a, .hz = e5 * 0.985 }, .{ .sound = .voice_e, .hz = e5 * 1.015 },
        .{ .sound = .voice_i, .hz = e5 * 1.103 }, .{ .sound = .voice_u, .hz = e5 * 1.044 },
        .{ .sound = .voice_o, .hz = e5 * 0.955 }, .{ .sound = .chirp, .hz = 1760 },
        .{ .sound = .dish_tone, .hz = 1046.5 },
    };
    const semitone = std.math.pow(f64, 2, 1.0 / 12.0);
    for (notes) |note| {
        const samples = audio_sfx.decoded(note.sound);
        const part = samples[samples.len / 8 .. samples.len * 7 / 8];
        const at = EngineDevMeter.tone_power(part, note.hz, rate);
        const up = EngineDevMeter.tone_power(part, note.hz * semitone, rate);
        const down = EngineDevMeter.tone_power(part, note.hz / semitone, rate);
        try t.expect(at > 2 * @max(up, down));
    }
}
