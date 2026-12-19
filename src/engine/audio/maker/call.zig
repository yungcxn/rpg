//! live calls (bird song, owl, fox, twig, bubble) played from data and a seed, integer only

const std = @import("std");
const audio_synth = @import("engine:audio/synth.zig");
const Rng = @import("engine:Rng.zig");

pub const voices = 12;
const panning = @import("engine:audio/panning.zig");
const one = 32767;
// samples every note fades out over at its end (against clicks), a power of two
const release_bits = 7;
const release_n = 1 << release_bits;
// an answer comes this long after the call ends
const answer_ms = [2]u32{ 400, 2000 };
// far calls: low pass corner from near to farthest, the dry share the farthest keeps (1/256)
const near_hz = 12000.0;
const far_hz = 1800.0;
const far_dry = 128;

pub const Wave = enum(u2) { sine, pulse, noise };

pub const Note = struct {
    wave: Wave = .sine,
    // pitch at the start and the end in hz (noise: how often it steps); `to` 0 holds `hz`
    hz: u16,
    to: u16 = 0,
    // each note's pitch, length and gap drawn up to this share off (1/256)
    spread: u8 = 0,
    jitter: u8 = 0,
    ms: u16,
    // silence after the note, ms
    gap: u16 = 0,
    // attack in ms; then the level falls to 1/e every `decay` ms (0 holds)
    attack: u8 = 3,
    decay: u16 = 0,
    // a wobble: rate in hz, depth on the level (255 down to silence) and on the pitch (1/256);
    // square: on/off pulses (a churr, a creak) instead of a sine swing
    lfo: u8 = 0,
    am: u8 = 0,
    fm: u8 = 0,
    square: bool = false,
    // noise mixed into the tone (a rasp), 255 all noise
    rasp: u8 = 0,
    // pulse: share of the period high (1/256)
    duty: u8 = 128,
    level: u8 = 255,
};

const Phrase = struct {
    notes: []const Note,
    // played a drawn number of times in a row, then `rest` ms of silence
    times: [2]u8 = .{ 1, 1 },
    rest: u16 = 0,
};

pub const Spec = struct {
    phrases: []const Phrase,
    // draws 0: the phrases in order; else this many drawn at random (a stream: lark, warbler)
    draws: [2]u8 = .{ 0, 0 },
    // a singer sings it this many times in a row, `pause` ms apart
    songs: [2]u8 = .{ 1, 1 },
    pause: u16 = 0,
    // each singer's pitch and tempo off by up to this share (1/256)
    pitch: u8 = 0,
    tempo: u8 = 0,
    // loudness at full gain, of full scale (1/255)
    level: u8,
    // answers alternate between this call and its mate (an owl pair), or repeat it
    mate: ?*const Spec = null,
};

pub const Event = struct {
    // the call's place in the table the mixer holds (Mixer.Tables.calls)
    call: u16,
    seed: u32,
    gain: u8,
    pan: i8,
    // 0 near .. 255 far: duller and wetter
    far: u8 = 0,
    // answers that follow it, back and forth
    answers: u8 = 0,
};

// the low pass coefficient (1/256) by far >> 4
const dull = blk: {
    var t: [16]u16 = undefined;
    for (&t, 0..) |*k, i| {
        const hz = near_hz * std.math.pow(f32, far_hz / near_hz, @as(f32, i) / 15);
        k.* = @intFromFloat(@round((1 - @exp(-std.math.tau * hz / audio_synth.rate)) * 256));
    }
    break :blk t;
};

fn inc_of(hz: u32) u32 {
    return @intCast((@as(u64, @min(hz, audio_synth.rate - 1)) << 32) / audio_synth.rate);
}

fn samples_of(ms: u32) u32 {
    return ms * audio_synth.rate / 1000;
}

// a singer: its call by id and the note sounding as a copy, so the voice is a plain value (a
// state dump keeps it); the call table is passed in
pub const Voice = struct {
    on: bool = false,
    call: u16 = 0,
    // answering as the call's mate (an owl pair's other bird)
    mate_turn: bool = false,
    note: Note = .{ .hz = 0, .ms = 0 },
    rng: Rng = .{ .state = 0 },
    // the oscillator and its sweep, the wobble, the noise register
    phase: u32 = 0,
    inc: u32 = 0,
    step: i32 = 0,
    lfo: u16 = 0,
    lfo_inc: u16 = 0,
    lfsr: u16 = 1,
    // samples of the note left, then of silence after it
    left: u32 = 0,
    gap: u32 = 0,
    // the level (q15): rising by `rise` a sample during the attack, then falling by
    // `fall`/65536 of itself
    amp: i32 = 0,
    rise: i32 = 0,
    fall: i32 = 0,
    lp: i32 = 0,
    // per note: dry per side and echo send (1/65536 of the low passed sample)
    dry: [2]i32 = .{ 0, 0 },
    send: i32 = 0,
    k: i32 = 256,
    dry_share: i32 = 256,
    // the singer: pitch and tempo (1/256), the phrase, note, repeats and draws left
    pitch: u16 = 256,
    tempo: u16 = 256,
    phrase: u8 = 0,
    at: u8 = 0,
    times: u8 = 0,
    draws: u8 = 0,
    songs: u8 = 0,
    answers: u8 = 0,
    gain: u8 = 0,
    pan: i8 = 0,

    // a share off by up to `by`/256, as 256 +- that
    fn off(v: *Voice, by: u8) u32 {
        if (by == 0) return 256;
        return 256 - @as(u32, by) + v.rng.next() % (2 * @as(u32, by) + 1);
    }

    fn within(v: *Voice, r: [2]u8) u8 {
        return r[0] + @as(u8, @intCast(v.rng.next() % (@as(u32, r[1] - r[0]) + 1)));
    }

    pub fn start(v: *Voice, specs: []const Spec, e: Event) void {
        v.* = .{
            .on = true,
            .call = e.call,
            .rng = .{ .state = e.seed | 1 },
            .lfsr = @as(u16, @truncate(e.seed >> 7)) | 1,
            .answers = e.answers,
            .gain = e.gain,
            .pan = e.pan,
            .k = dull[e.far >> 4],
            .dry_share = @intCast(256 - @as(u32, e.far) * (256 - far_dry) / 255),
        };
        v.begin(specs);
    }

    fn now(v: *const Voice, specs: []const Spec) *const Spec {
        const first = &specs[v.call];
        return if (v.mate_turn) first.mate.? else first;
    }

    // a new singer
    fn begin(v: *Voice, specs: []const Spec) void {
        const call = v.now(specs);
        v.pitch = @intCast(v.off(call.pitch));
        v.tempo = @intCast(v.off(call.tempo));
        v.songs = v.within(call.songs);
        v.again(call);
    }

    fn again(v: *Voice, call: *const Spec) void {
        v.draws = if (call.draws[1] == 0) 0 else v.within(call.draws);
        v.phrase = if (v.draws == 0) 0 else @intCast(v.rng.next() % call.phrases.len);
        v.times = v.within(call.phrases[v.phrase].times);
        v.at = 0;
    }

    fn scaled(v: *Voice, ms: u32, jitter: u8) u32 {
        return samples_of(ms) * v.tempo / 256 * v.off(jitter) / 256;
    }

    fn sound(v: *Voice, level: u8, note: Note) void {
        v.note = note;
        const pitch = @as(u64, v.pitch) * v.off(note.spread);
        const end_hz: u64 = if (note.to == 0) note.hz else note.to;
        const from: u32 = @intCast(note.hz * pitch >> 16);
        const to: u32 = @intCast(end_hz * pitch >> 16);
        v.left = @max(v.scaled(note.ms, note.jitter), release_n);
        v.gap = v.scaled(note.gap, note.jitter);
        v.inc = inc_of(from);
        const sweep = @as(i64, inc_of(to)) - v.inc;
        v.step = @intCast(@divTrunc(sweep, @as(i64, v.left)));
        v.lfo_inc = @intCast(@as(u32, note.lfo) * 65536 / audio_synth.rate);

        const attack: i32 = @intCast(@max(samples_of(note.attack), 1));
        v.amp = 0;
        v.rise = @divTrunc(one, attack);
        v.fall = if (note.decay == 0) 0 else @intCast(65536 / @max(samples_of(note.decay), 1));
        v.lp = 0;

        const volume: i32 = @intCast(@as(u32, level) * note.level / 255 * v.gain / 255);
        const shares = panning.sides(v.pan);
        for (&v.dry, shares) |*dry, share| {
            dry.* = @divTrunc(volume * share * v.dry_share, panning.side);
        }
        const wet = volume * (shares[0] + shares[1]) * (256 - v.dry_share);
        v.send = @divTrunc(wet, 2 * panning.side);
    }

    // the next note or silence; false when the call and its answers are over
    fn next(v: *Voice, specs: []const Spec) bool {
        const call = v.now(specs);
        const phrase = &call.phrases[v.phrase];
        if (v.at < phrase.notes.len) {
            v.sound(call.level, phrase.notes[v.at]);
            v.at += 1;
            return true;
        }

        v.at = 0;
        if (v.times > 1) {
            v.times -= 1;
            return true;
        }

        v.gap += samples_of(phrase.rest) * v.tempo / 256;
        if (v.draws > 1) {
            v.draws -= 1;
            v.phrase = @intCast(v.rng.next() % call.phrases.len);
        } else if (v.draws == 0 and v.phrase + 1 < call.phrases.len) {
            v.phrase += 1;
        } else if (v.songs > 1) {
            v.songs -= 1;
            v.gap += samples_of(call.pause) * v.tempo / 256;
            v.again(call);
            return true;
        } else return v.answer(specs);
        v.times = v.within(call.phrases[v.phrase].times);
        return true;
    }

    fn answer(v: *Voice, specs: []const Spec) bool {
        if (v.answers == 0) return false;
        v.answers -= 1;
        v.mate_turn = !v.mate_turn and specs[v.call].mate != null;
        const spread: i32 = panning.side / 4;
        const jitter = @as(i32, @intCast(v.rng.next() % (2 * spread + 1))) - spread;
        const mirrored = -@as(i32, v.pan) + jitter;
        v.pan = @intCast(std.math.clamp(mirrored, -panning.side, panning.side));
        v.gap = samples_of(answer_ms[0] + v.rng.next() % (answer_ms[1] - answer_ms[0]));
        v.begin(specs);
        return true;
    }

    // adds the voice to `dry` (left, right pairs) and its echo send to `send` (one a frame)
    pub fn add(v: *Voice, specs: []const Spec, dry: []i32, send: []i32) void {
        const frames: u32 = @intCast(send.len);
        var k: u32 = 0;
        while (k < frames) {
            if (v.left == 0) {
                if (v.gap > 0) {
                    const skip = @min(v.gap, frames - k);
                    v.gap -= skip;
                    k += skip;
                } else if (!v.next(specs)) {
                    v.on = false;
                    return;
                }
                continue;
            }
            const run = @min(v.left, frames - k);
            v.render(dry[2 * k ..][0 .. 2 * run], send[k..][0..run]);
            k += run;
        }
    }

    fn render(v: *Voice, dry: []i32, send: []i32) void {
        const note = &v.note;
        const peak = one - v.rise;
        for (send, 0..) |*send_out, i| {
            v.lfo +%= v.lfo_inc;
            var wobble: i32 = audio_synth.sine[v.lfo >> 8];
            if (note.square) wobble = std.math.clamp(wobble * 4, -one, one);
            const shade = one + 1 - (@as(i32, note.am) * (one - wobble) >> 9);
            const bend = @as(i64, v.inc) * note.fm * wobble >> 23;

            const before = v.phase;
            const advance: u64 = @intCast(@as(i64, v.inc) + bend);
            v.phase +%= @truncate(advance);
            if (note.wave == .noise) {
                if (v.phase < before) v.lfsr = audio_synth.noise_step(v.lfsr);
            } else if (note.rasp > 0) v.lfsr = audio_synth.noise_step(v.lfsr);
            const noise: i32 = if (v.lfsr & 1 == 0) one else -one;
            var tone: i32 = switch (note.wave) {
                .sine => audio_synth.sine[v.phase >> 24],
                .pulse => if (v.phase >> 24 < note.duty) one else -one,
                .noise => noise,
            };
            tone += (noise - tone) * note.rasp >> 8;

            if (v.rise > 0) {
                v.amp += v.rise;
                if (v.amp >= peak) v.rise = 0;
            } else v.amp -= v.amp * v.fall >> 16;
            const env = if (v.left < release_n)
                v.amp * @as(i32, @intCast(v.left)) >> release_bits
            else
                v.amp;
            const shaped = (tone * env >> 15) * shade >> 15;
            v.lp += (shaped - v.lp) * v.k >> 8;

            dry[2 * i] += v.lp * v.dry[0] >> 16;
            dry[2 * i + 1] += v.lp * v.dry[1] >> 16;
            send_out.* += v.lp * v.send >> 16;
            v.inc = @intCast(@as(i64, v.inc) + v.step);
            v.left -= 1;
        }
    }
};

// a voice played alone until it ends (or the buffers are full)
fn solo(specs: []const Spec, e: Event, dry: []i32, send: []i32) usize {
    var v: Voice = .{};
    v.start(specs, e);
    var at: usize = 0;
    while (v.on and at + audio_synth.block_frames <= send.len) : (at += audio_synth.block_frames) {
        const block = audio_synth.block_frames;
        v.add(specs, dry[2 * at ..][0 .. 2 * block], send[at..][0..block]);
    }
    return at;
}

fn sides_of(dry: []const i32, from: usize, to: usize) [2]i64 {
    var e: [2]i64 = .{ 0, 0 };
    for (from..to) |i| for (0..2) |c| {
        e[c] += @as(i64, dry[2 * i + c]) * dry[2 * i + c];
    };
    return e;
}

fn mono(dry: []const i32, out: []i16) void {
    for (out, 0..) |*o, i| o.* = @intCast(@divTrunc(dry[2 * i] + dry[2 * i + 1], 2));
}

const two_notes: Spec = .{
    .phrases = &.{.{ .notes = &.{
        .{ .wave = .pulse, .hz = 1000, .ms = 120, .gap = 40, .duty = 64 },
        .{ .hz = 2000, .to = 1500, .ms = 80 },
    } }},
    .pitch = 30,
    .tempo = 30,
    .level = 200,
};

test "a call plays and frees its voice; a seed is one singer, another seed another" {
    const t = std.testing;
    var a: [2 * audio_synth.rate]i32 = @splat(0);
    var b: [2 * audio_synth.rate]i32 = @splat(0);
    var c: [2 * audio_synth.rate]i32 = @splat(0);
    var send: [audio_synth.rate]i32 = @splat(0);
    const e: Event = .{ .call = 0, .seed = 5, .gain = 255, .pan = 0 };
    try t.expect(solo(&.{two_notes}, e, &a, &send) < audio_synth.rate / 2);
    _ = solo(&.{two_notes}, e, &b, &send);
    try t.expectEqualSlices(i32, &a, &b);
    var other = e;
    other.seed = 6;
    _ = solo(&.{two_notes}, other, &c, &send);
    try t.expect(!std.mem.eql(i32, &a, &c));
    var loud: u32 = 0;
    for (a) |s| loud = @max(loud, @abs(s));
    try t.expect(loud > 10000);
}

test "a far call plays duller and wetter" {
    const t = std.testing;
    const Meter = @import("engine:dev/Meter.zig");
    var dry_n: [2 * audio_synth.rate]i32 = @splat(0);
    var send_n: [audio_synth.rate]i32 = @splat(0);
    var dry_f: [2 * audio_synth.rate]i32 = @splat(0);
    var send_f: [audio_synth.rate]i32 = @splat(0);
    const e: Event = .{ .call = 0, .seed = 9, .gain = 255, .pan = 0 };
    _ = solo(&.{two_notes}, e, &dry_n, &send_n);
    var away = e;
    away.far = 255;
    _ = solo(&.{two_notes}, away, &dry_f, &send_f);
    var near: [audio_synth.rate / 8]i16 = undefined;
    var far: [audio_synth.rate / 8]i16 = undefined;
    mono(&dry_n, &near);
    mono(&dry_f, &far);
    // brightness: the strongest upper harmonic against the strongest root (the pitch is drawn)
    var brightness: [2]f64 = undefined;
    for ([_][]const i16{ &near, &far }, &brightness) |x, *bright| {
        var root: f64 = 0;
        var f: f64 = 700;
        while (f < 1400) : (f += 10) root = @max(root, Meter.tone_power(x, f, audio_synth.rate));
        var top: f64 = 0;
        f = 3500;
        while (f < 7000) : (f += 10) top = @max(top, Meter.tone_power(x, f, audio_synth.rate));
        bright.* = top / root;
    }
    const near_bright, const far_bright = brightness;
    try t.expect(far_bright < near_bright / 4);
    var dry_near: u64 = 0;
    var dry_far: u64 = 0;
    var wet_near: u64 = 0;
    var wet_far: u64 = 0;
    for (dry_n, dry_f) |x, y| {
        dry_near += @abs(x);
        dry_far += @abs(y);
    }
    for (send_n, send_f) |x, y| {
        wet_near += @abs(x);
        wet_far += @abs(y);
    }
    try t.expectEqual(@as(u64, 0), wet_near);
    try t.expect(4 * wet_far > dry_far and dry_near > 2 * dry_far);
}

test "an answer comes 0.4 to 2 s after the call, from the other side; a mate answers" {
    const t = std.testing;
    const Meter = @import("engine:dev/Meter.zig");
    const mate: Spec = .{
        .phrases = &.{.{ .notes = &.{.{ .hz = 900, .ms = 100 }} }},
        .level = 200,
    };
    const first: Spec = .{
        .phrases = &.{.{ .notes = &.{.{ .hz = 1500, .ms = 100 }} }},
        .level = 200,
        .mate = &mate,
    };
    for (1..9) |seed| {
        var dry: [2 * 3 * audio_synth.rate]i32 = @splat(0);
        var send: [3 * audio_synth.rate]i32 = @splat(0);
        const e: Event = .{
            .call = 0,
            .seed = @intCast(seed),
            .gain = 255,
            .pan = -100,
            .answers = 1,
        };
        _ = solo(&.{first}, e, &dry, &send);
        const call_end = audio_synth.rate / 10;
        var answer_at: usize = call_end;
        while (dry[2 * answer_at] == 0 and dry[2 * answer_at + 1] == 0) answer_at += 1;
        const gap = answer_at - call_end;
        const per_ms = audio_synth.rate / 1000;
        try t.expect(gap + 1 >= per_ms * answer_ms[0] and gap <= per_ms * answer_ms[1]);
        const before = sides_of(&dry, 0, call_end);
        const after = sides_of(&dry, answer_at, answer_at + audio_synth.rate / 10);
        try t.expect(before[0] > before[1] and after[1] > after[0]);
        var m: [audio_synth.rate / 10]i16 = undefined;
        mono(dry[2 * answer_at ..], &m);
        try t.expect(
            Meter.tone_power(
                &m,
                900,
                audio_synth.rate,
            ) > 10 * Meter.tone_power(&m, 1500, audio_synth.rate),
        );
    }
}

test "a bubble's pitch rises as it dies: goertzel at 6 khz early, higher late" {
    const t = std.testing;
    const Meter = @import("engine:dev/Meter.zig");
    const bubble: Spec = .{
        .phrases = &.{.{ .notes = &.{.{
            .hz = 6000,
            .to = 8400,
            .ms = 45,
            .attack = 1,
            .decay = 14,
        }} }},
        .level = 255,
    };
    var dry: [2 * audio_synth.rate / 10]i32 = @splat(0);
    var send: [audio_synth.rate / 10]i32 = @splat(0);
    _ = solo(&.{bubble}, .{ .call = 0, .seed = 3, .gain = 255, .pan = 0 }, &dry, &send);
    const third = audio_synth.rate * 45 / 1000 / 3;
    var early: [third]i16 = undefined;
    var late: [third]i16 = undefined;
    mono(dry[0..], &early);
    mono(dry[2 * 2 * third ..], &late);
    try t.expect(
        Meter.tone_power(
            &early,
            6200,
            audio_synth.rate,
        ) > 4 * Meter.tone_power(&early, 8200, audio_synth.rate),
    );
    try t.expect(
        Meter.tone_power(
            &late,
            8200,
            audio_synth.rate,
        ) > 4 * Meter.tone_power(&late, 6200, audio_synth.rate),
    );
}
