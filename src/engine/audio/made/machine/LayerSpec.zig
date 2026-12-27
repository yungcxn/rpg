//! one layer of a machine sound read from its words: a source, what bends it, its loudness

const std = @import("std");
const builtin = @import("builtin");
const signal = @import("engine:audio/made/signal.zig");
const Rng = @import("engine:Rng.zig");
const Line = @import("engine:audio/made/machine/Line.zig");

const LayerSpec = @This();
const Words = std.mem.TokenIterator(u8, .any);

pub const most_copies = 9;
const most_modes = 28;
pub const most_passes = 5;

/// a value that glides by ratio through its points, ms: "400>90@60>70@300"
const Glide = struct {
    value: [most_points]f32 = @splat(0),
    at: [most_points]f32 = @splat(0),
    len: usize = 1,

    const most_points = 6;

    fn parse(word: []const u8) error{BadLine}!Glide {
        var glide: Glide = .{ .len = 0 };
        var points = std.mem.tokenizeScalar(u8, word, '>');
        while (points.next()) |point| : (glide.len += 1) {
            if (glide.len == most_points) return error.BadLine;
            const split = std.mem.findScalar(u8, point, '@');
            glide.value[glide.len] = try number(point[0 .. split orelse point.len]);
            glide.at[glide.len] = if (split) |s| try number(point[s + 1 ..]) / 1000 else 0;
        }
        return if (glide.len > 0) glide else error.BadLine;
    }

    pub fn get(self: *const Glide, now: f32) f32 {
        for (1..self.len) |i| {
            if (now >= self.at[i]) continue;
            const from = @max(self.value[i - 1], 1e-3);
            const to = @max(self.value[i], 1e-3);
            const share = (now - self.at[i - 1]) / (self.at[i] - self.at[i - 1]);
            return from * std.math.pow(f32, to / from, share);
        }
        return self.value[self.len - 1];
    }
};

pub const Source = union(enum) {
    sine,
    tri,
    // copies side by side, spread over cents
    saw: struct { copies: Glide, cents: Glide },
    // the share of its turn it is high
    sq: struct { duty: Glide },
    // a sine bent by one `ratio` times as high, which bends itself too
    fm: struct { ratio: f32, index: Glide, feedback: Glide },
    // teeth meet at hz, the rotor turns `teeth` times slower
    motor: struct { teeth: Glide, wear: Glide },
    // sparks between hz and `top`, struck anew each half wave of the mains
    arc: struct { top: Glide, mains: Glide },
    noise,
    // noise that draws a value hz times a second; of one bit and 127 steps
    clock,
    metal,
    // struck once: modes made up by its take, or written out ("2.76:.5:160", ratio gain ring)
    steel,
    modes,
    // hz times a second: a spark; a small body between two hz; a wheel's pawl
    crackle,
    shards: struct { low: Glide, high: Glide, ring: f32 },
    ticks: struct { hz: Glide, ring_ms: Glide },
    // a sound written as code (Maker.zig)
    made: Asked,
};

const Asked = struct {
    name: []const u8,
    numbers: [most_numbers]f32 = undefined,
    count: usize = 0,
    // what its maker gave
    samples: []const f32 = &.{},

    const most_numbers = 12;
};

const Mode = struct { ratio: f32, gain: f32, ring: f32 };
const Pass = struct { kind: enum { lp, hp, bp, pk }, hz: Glide, q: f32 };
const Swing = struct { hz: Glide, depth: f32 };

source: Source = .noise,
hz: Glide = .{},
modes: [most_modes]Mode = undefined,
mode_count: usize = 0,
passes: [most_passes]Pass = undefined,
pass_count: usize = 0,
formants: ?[3]Glide = null,
// a phaser: its middle, octaves it sweeps to a side, how often, what goes round again
phaser: ?struct { hz: Glide, octaves: f32, turn_hz: f32, again: f32 } = null,
flanger: ?struct { ms: Glide, again: f32 } = null,
comb: ?struct { hz: Glide, again: f32 } = null,
// a click through many all passes: the high parts run ahead, a discharge along a wire
discharge: ?struct { passes: usize, along: f32 } = null,
ring_hz: ?Glide = null,
swing: ?Swing = null,
gate: ?Swing = null,
rough: ?struct { hz: f32, depth: f32 } = null,
drift: ?struct { hz: f32, cents: f32 } = null,
drive: f32 = 0,
fold: f32 = 0,
bits: f32 = 0,
crush_hz: f32 = 0,
// a low pass after the drive, 0 none
dull_hz: f32 = 0,
// seconds into the sound, then of its rise, its top and its fall
at: f32 = 0,
attack: f32 = 0.0006,
hold: f32 = 0,
fall: f32 = 0.2,
gain: f32 = 1,
swells: bool = false,
backwards: bool = false,
// it lasts as long as what its maker gives: no word says how long
uncut: bool = false,

pub fn seconds(self: *const LayerSpec) f32 {
    return self.at + self.attack + self.hold + self.fall;
}

const Option = enum {
    a,
    h,
    d,
    at,
    v,
    dr,
    fold,
    bits,
    down,
    am,
    gate,
    rough,
    drift,
    comb,
    ph,
    fl,
    disp,
    rm,
    form,
    olp,
    swell,
    rev,
};

/// `seed`: the take, a plate's modes are drawn from it
pub fn parse(text: []const u8, seed: u32) error{BadLine}!LayerSpec {
    var words = std.mem.tokenizeAny(u8, text, Line.blank);
    var spec: LayerSpec = .{};
    var shaped = false;
    while (words.next()) |word| {
        if (std.meta.stringToEnum(std.meta.Tag(Source), word)) |source| {
            try spec.read_source(source, &words, seed);
        } else if (std.mem.findScalar(u8, word, ':') != null) {
            try spec.read_mode(word);
        } else if (std.meta.stringToEnum(@FieldType(Pass, "kind"), word)) |kind| {
            if (spec.pass_count == most_passes) return error.BadLine;
            spec.passes[spec.pass_count] = .{
                .kind = kind,
                .hz = try glide_in(&words),
                .q = try number_in(&words),
            };
            spec.pass_count += 1;
        } else {
            const option = std.meta.stringToEnum(Option, word) orelse return refused(word);
            try spec.read_option(option, &words);
            if (option == .h or option == .d) shaped = true;
        }
    }

    var longest: f32 = 0;
    for (spec.modes[0..spec.mode_count]) |mode| longest = @max(longest, mode.ring);
    if (spec.source == .steel) longest = spec.modes[0].ring;
    spec.uncut = spec.source == .made and !shaped;
    if (longest > 0 and !shaped) {
        spec.hold = longest;
        spec.fall = 0.01;
    }
    return spec;
}

fn read_source(
    spec: *LayerSpec,
    source: std.meta.Tag(Source),
    words: *Words,
    seed: u32,
) error{BadLine}!void {
    if (source != .noise and source != .made) spec.hz = try glide_in(words);
    spec.source = switch (source) {
        inline .sine, .tri, .noise, .clock, .metal, .modes, .crackle => |plain| plain,
        .saw => .{ .saw = .{ .copies = try glide_in(words), .cents = try glide_in(words) } },
        .sq => .{ .sq = .{ .duty = try glide_in(words) } },
        .fm => .{ .fm = .{
            .ratio = try number_in(words),
            .index = try glide_in(words),
            .feedback = try glide_in(words),
        } },
        .motor => .{ .motor = .{ .teeth = try glide_in(words), .wear = try glide_in(words) } },
        .arc => .{ .arc = .{ .top = try glide_in(words), .mains = try glide_in(words) } },
        .shards => .{ .shards = .{
            .low = try glide_in(words),
            .high = try glide_in(words),
            .ring = try number_in(words) / 1000,
        } },
        .ticks => .{ .ticks = .{ .hz = try glide_in(words), .ring_ms = try glide_in(words) } },
        .steel => steel: {
            const count = try number_in(words);
            const bright = try number_in(words);
            const ring = try number_in(words) / 1000;
            if (count < 1 or count > most_modes) return error.BadLine;
            spec.draw_plate(@intFromFloat(count), bright, ring, seed);
            break :steel .steel;
        },
        .made => .{ .made = try asked_in(words) },
    };
}

// the name, then every number up to the first word that is none
fn asked_in(words: *Words) error{BadLine}!Asked {
    var asked: Asked = .{ .name = words.next() orelse return error.BadLine };
    while (words.peek()) |word| : (asked.count += 1) {
        const value = std.fmt.parseFloat(f32, word) catch break;
        if (asked.count == Asked.most_numbers) return error.BadLine;
        asked.numbers[asked.count] = value;
        _ = words.next();
    }
    return asked;
}

/// the samples of a layer written as code
pub fn give(spec: *LayerSpec, samples: []const f32) void {
    spec.source.made.samples = samples;
    if (!spec.uncut) return;
    spec.hold = signal.seconds_at(samples.len);
    spec.fall = 0.004;
}

// a plate: many modes no two in tune, the high ones die first
fn draw_plate(spec: *LayerSpec, count: usize, bright: f32, ring: f32, seed: u32) void {
    var rng = rng_of(seed *% 31 +% 5);
    spec.mode_count = count;
    for (spec.modes[0..count], 0..) |*mode, i| {
        const n: f32 = @floatFromInt(i);
        const off = 0.22 * signal.white(&rng) * @min(n, 1);
        const ratio = 1 + n * 0.58 + 0.035 * n * n + off;
        mode.* = .{
            .ratio = ratio,
            .gain = std.math.pow(f32, bright, n) * (0.6 + 0.4 * signal.chance(&rng)),
            .ring = ring / std.math.pow(f32, ratio, 0.75),
        };
    }
}

/// small seeds look alike in their first draws: these are left out
pub fn rng_of(seed: u32) Rng {
    var rng: Rng = .init(seed);
    for (0..4) |_| _ = rng.next();
    return rng;
}

fn read_mode(spec: *LayerSpec, word: []const u8) error{BadLine}!void {
    var parts = std.mem.tokenizeScalar(u8, word, ':');
    if (spec.mode_count == most_modes) return error.BadLine;
    spec.modes[spec.mode_count] = .{
        .ratio = try number(parts.next() orelse return error.BadLine),
        .gain = try number(parts.next() orelse return error.BadLine),
        .ring = try number(parts.next() orelse return error.BadLine) / 1000,
    };
    spec.mode_count += 1;
}

fn read_option(spec: *LayerSpec, option: Option, words: *Words) error{BadLine}!void {
    switch (option) {
        .swell => spec.swells = true,
        .rev => spec.backwards = true,
        .a => spec.attack = @max(try number_in(words), 0.3) / 1000,
        .h => spec.hold = try number_in(words) / 1000,
        .d => spec.fall = try number_in(words) / 1000,
        .at => spec.at = try number_in(words) / 1000,
        .v => spec.gain = try number_in(words),
        .dr => spec.drive = try number_in(words),
        .fold => spec.fold = try number_in(words),
        .bits => spec.bits = try number_in(words),
        .down => spec.crush_hz = try number_in(words),
        .olp => spec.dull_hz = try number_in(words),
        .rm => spec.ring_hz = try glide_in(words),
        .am => spec.swing = .{ .hz = try glide_in(words), .depth = try number_in(words) },
        .gate => spec.gate = .{ .hz = try glide_in(words), .depth = try number_in(words) },
        .rough => spec.rough = .{ .hz = try number_in(words), .depth = try number_in(words) },
        .drift => spec.drift = .{ .hz = try number_in(words), .cents = try number_in(words) },
        .comb => spec.comb = .{ .hz = try glide_in(words), .again = try number_in(words) },
        .fl => spec.flanger = .{ .ms = try glide_in(words), .again = try number_in(words) },
        .disp => {
            const count = try number_in(words);
            if (count < 1 or count > 4096) return error.BadLine;
            const along = try number_in(words);
            spec.discharge = .{ .passes = @intFromFloat(count), .along = along };
        },
        .form => spec.formants = .{
            try glide_in(words),
            try glide_in(words),
            try glide_in(words),
        },
        .ph => spec.phaser = .{
            .hz = try glide_in(words),
            .octaves = try number_in(words),
            .turn_hz = try number_in(words),
            .again = try number_in(words),
        },
    }
}

fn glide_in(words: *Words) error{BadLine}!Glide {
    return .parse(words.next() orelse return error.BadLine);
}

fn number_in(words: *Words) error{BadLine}!f32 {
    return number(words.next() orelse return error.BadLine);
}

fn number(word: []const u8) error{BadLine}!f32 {
    return std.fmt.parseFloat(f32, word) catch refused(word);
}

fn refused(word: []const u8) error{BadLine} {
    if (!builtin.is_test) std.debug.print("a word no layer knows: {s}\n", .{word});
    return error.BadLine;
}

test "a layer's words: a source with its values, filters in order, its times in ms" {
    const t = std.testing;
    const text = "motor 330>740@100 8 .7 lp 5200 .8 hp 90 1 a 20 h 100 d 110";
    const spec: LayerSpec = try .parse(text, 1);
    try t.expectEqual(330, spec.hz.get(0));
    try t.expectEqual(740, spec.hz.get(0.2));
    try t.expectApproxEqRel(@sqrt(330.0 * 740.0), spec.hz.get(0.05), 1e-4);
    try t.expectEqual(8, spec.source.motor.teeth.get(0));
    try t.expectEqual(2, spec.pass_count);
    try t.expectEqual(5200, spec.passes[0].hz.get(0));
    try t.expectApproxEqAbs(0.23, spec.seconds(), 1e-6);
}

test "struck modes last as long as their longest ring unless the layer says it" {
    const t = std.testing;
    const free: LayerSpec = try .parse("modes 180 1:1:180 2.4:.9:110", 1);
    try t.expectApproxEqAbs(0.18, free.hold, 1e-6);
    try t.expectEqual(2, free.mode_count);
    const cut: LayerSpec = try .parse("modes 180 1:1:180 d 50", 1);
    try t.expectEqual(0, cut.hold);
    const plate: LayerSpec = try .parse("steel 310 20 .9 340", 1);
    try t.expectApproxEqAbs(0.34, plate.hold, 1e-6);
    try t.expectEqual(20, plate.mode_count);
    const other: LayerSpec = try .parse("steel 310 20 .9 340", 2);
    try t.expect(plate.modes[7].ratio != other.modes[7].ratio);
}

test "a layer written as code: its name, its numbers, then the options every layer has" {
    const t = std.testing;
    var free: LayerSpec = try .parse("made sea.jet 1 .08 1300 v .7 at 30", 1);
    try t.expectEqualStrings("sea.jet", free.source.made.name);
    try t.expectEqual(3, free.source.made.count);
    try t.expectEqual(1300, free.source.made.numbers[2]);
    try t.expectEqual(0.7, free.gain);
    free.give(&@as([3200]f32, @splat(0)));
    try t.expectApproxEqAbs(0.1, free.hold, 1e-6);
    var cut: LayerSpec = try .parse("made shot h 0 d 60", 1);
    cut.give(&@as([3200]f32, @splat(0)));
    try t.expectEqual(0, cut.hold);
    try t.expectApproxEqAbs(0.06, cut.fall, 1e-6);
}

test "a layer is refused: an unknown word, a word missing, more than fits" {
    for ([_][]const u8{
        "nois d 20",
        "noise d",
        "noise d twenty",
        "saw 90 3",
        "sine",
        "modes 90 1:1",
        "steel 90 40 .9 200",
        "tri 1>2@1>3@2>4@3>5@4>6@5>7@6",
        "noise lp 1 1 lp 1 1 lp 1 1 lp 1 1 lp 1 1 lp 1 1",
        "noise disp -4 .5",
        "made",
        "made shot 1 2 3 4 5 6 7 8 9 10 11 12 13",
    }) |text| try std.testing.expectError(error.BadLine, parse(text, 1));
}
