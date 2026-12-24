//! sounds of steel, motors and sparks: a line of words a sound, each level and take of it an id

const std = @import("std");
const layered = @import("engine:audio/layered.zig");
const signal = @import("engine:audio/made/signal.zig");
const Line = @import("engine:audio/made/machine/Line.zig");
const LayerSpec = @import("engine:audio/made/machine/LayerSpec.zig");
const Sounding = @import("engine:audio/made/machine/Sounding.zig");
const Shaper = @import("engine:audio/made/machine/Shaper.zig");
const finish = @import("engine:audio/made/machine/finish.zig");

const Gpa = std.mem.Allocator;

/// a line of words and how long it comes out: the seconds of each level (a single one where every
/// level is the same sound), then those of a second take; a hold's loop says its own
pub const Voice = struct { seconds: []const f32 = &.{}, line: []const u8 };

/// `name`: "<weapon>_<label>_<level>", a second take ends in "_b"
pub const Sound = struct { name: []const u8, made: layered.Made };

pub fn sounds(comptime weapon: []const u8, comptime voices: []const Voice) []const Sound {
    comptime {
        @setEvalBranchQuota(1_000_000);
        var lines: [voices.len]Line = undefined;
        for (voices, &lines) |voice, *line| {
            line.* = Line.parse(voice.line) catch @compileError("no sound: " ++ voice.line);
        }
        var out: []const Sound = &.{};
        for (voices, lines) |voice, own| {
            const line = resolved(&lines, own);
            const levels = if (line.varies()) Line.levels else 1;
            const loop: [levels]f32 = @splat(own.loop_ms / 1000);
            const each = if (own.loop_ms > 0) &loop else voice.seconds;
            const takes = each.len / levels;
            if (takes == 0 or each.len % levels != 0) {
                @compileError("not the seconds of every level: " ++ voice.line);
            }
            if (own.tuned and takes > 1) @compileError("a note has one take: " ++ voice.line);
            for (each, 0..) |seconds, i| {
                const level = i % levels;
                const take = i / levels;
                const level_name = if (levels == 1) "" else "_" ++ .{'1' + level};
                const name = weapon ++ "_" ++ own.name() ++ level_name ++ take_names[take];
                var made: layered.Made = .of(seconds, render, .{ line, level, take });
                made.width = layered.width_of(line.wide);
                out = out ++ .{Sound{ .name = name, .made = made }};
            }
        }
        return out;
    }
}

const take_names = [_][]const u8{ "", "_b", "_c" };

// a line of "@other" is that one bent: the other's words and options, its own loudness on top
fn resolved(comptime lines: []const Line, comptime line: Line) Line {
    const named = line.other() catch @compileError("not @other or @other st 3: " ++ line.layers);
    const other = named orelse return line;
    const found = for (lines) |one| {
        if (one.loop_ms == 0 and std.mem.eql(u8, one.label, other.label)) break one;
    } else @compileError("no sound is called " ++ other.label);
    var bent = resolved(lines, found);
    bent.db += line.db;
    bent.semitones += line.semitones;
    bent.semitones += other.semitones;
    bent.wide = line.wide;
    return bent;
}

// `level` and `take` from 0
fn render(gpa: Gpa, line: Line, level: usize, take: usize) layered.Made.Error!signal.Samples {
    const seed = seed_of(line.label, take);
    var specs: std.ArrayList(LayerSpec) = .empty;
    var last: f32 = 0;
    var each: Line.Layers = .init(try line.words_at(gpa, level), level);
    while (each.next()) |words| {
        const spec: LayerSpec = try .parse(words, seed);
        last = @max(last, spec.seconds());
        try specs.append(gpa, spec);
    }

    const loops = line.loop_ms > 0;
    const seconds = if (loops) line.loop_ms * 2 / 1000 else last + finish.tail(line) + 0.005;
    var out = try signal.silence(gpa, seconds);
    for (specs.items, 0..) |*spec, i| {
        if (loops) spec.hold = seconds;
        try add_layer(gpa, spec, seed *% 977 +% @as(u32, @intCast(i)) *% 7919 +% 7, out);
    }
    const semitones = line.bent_by(level);
    if (semitones != 0 and !loops) out = try signal.pitched(gpa, out, semitones);
    try finish.shape(gpa, line, out);
    out = if (loops) finish.looped(out) else finish.trimmed(out);
    finish.stand_at(out, 0.24 * std.math.pow(f32, 10, line.db / 20));
    return out;
}

// any other sum of these picks other takes than the ones judged by ear
fn seed_of(label: []const u8, take: usize) u32 {
    var seed: u32 = @intCast(@as(usize, label[0]) * 37 + label.len * 101 + take * 1009 + 3);
    for (label) |letter| seed = seed *% 33 +% letter;
    return seed;
}

// each layer comes to the same loudness before its gain: `v` says how loud it stands
fn add_layer(gpa: Gpa, spec: *const LayerSpec, seed: u32, whole: signal.Samples) !void {
    const start = signal.samples_in(spec.at);
    if (start >= whole.len) return;
    const long = signal.samples_in(spec.attack + spec.hold + spec.fall);
    const out = try gpa.alloc(f32, @min(long, whole.len - start));
    var source: Sounding = .init(spec.source, seed);
    var shaper: Shaper = try .init(gpa, spec, seed);
    for (out, 0..) |*sample, i| {
        const now = signal.seconds_at(i);
        const value = shaper.next(spec, source.next(spec, now), now);
        // a layer cut off by the end of the sound
        const left = signal.seconds_at(out.len - 1 - i) / 0.004;
        sample.* = value * risen(spec, now) * fallen(spec, now) * @min(left, 1);
    }
    if (spec.backwards) std.mem.reverse(f32, out);
    stand_even(out);
    for (whole[start..][0..out.len], out) |*to, from| to.* += from * spec.gain;
}

fn risen(spec: *const LayerSpec, now: f32) f32 {
    const share = @min(now / spec.attack, 1);
    return if (spec.swells) (@exp(4 * share) - 1) / (@exp(@as(f32, 4)) - 1) else share;
}

fn fallen(spec: *const LayerSpec, now: f32) f32 {
    const over = now - spec.attack - spec.hold;
    return if (over <= 0) 1 else signal.decay(over, spec.fall);
}

// as heard (the loudest 12 ms over 80 hz), not by their peaks: a spark is as loud as a sine
fn stand_even(out: signal.Samples) void {
    var bass: signal.Filter = .{};
    var mean: f32 = 0;
    var most: f32 = 1e-9;
    for (out) |sample| {
        const heard = bass.next(sample, 80, 0.7).high;
        mean += (heard * heard - mean) / (0.012 * @as(f32, signal.rate));
        most = @max(most, mean);
    }
    const gain = 0.5 / @sqrt(most);
    for (out) |*sample| sample.* *= gain;
}

const set = sounds("test", &.{
    .{
        .seconds = &.{ 0.05, 0.05, 0.05, 0.05, 0.05, 0.05 },
        .line = "hit1 db 0 = noise lp 900 .7 d 60 + tri 180>60@40 d 60",
    },
    .{ .seconds = &.{ 0.05, 0.05, 0.05 }, .line = "hit! db 3 wide .2 = @hit1 st 2" },
    .{ .seconds = &.{0.05}, .line = "load2 size 0 tuned = sine 440 d 60" },
    .{ .line = "hold load2 until let loop 200 = saw 110 3 9" },
});

fn made_of(gpa: Gpa, name: []const u8) !signal.Samples {
    for (set) |sound| if (std.mem.eql(u8, sound.name, name)) return sound.made.make(gpa);
    return error.NoSuchSound;
}

test "each level and take of a line is a sound by its id, one id where levels are the same" {
    const t = std.testing;
    const names = [_][]const u8{
        "test_hit1_1",      "test_hit1_2",   "test_hit1_3",      "test_hit1_1_b",
        "test_hit1_2_b",    "test_hit1_3_b", "test_hit_great_1", "test_hit_great_2",
        "test_hit_great_3", "test_load2",    "test_load2_hold",
    };
    try t.expectEqual(names.len, set.len);
    for (names, set) |name, sound| try t.expectEqualStrings(name, sound.name);
    try t.expectEqual(0.2, set[10].made.seconds);
    try t.expectEqual(layered.width_of(0.2), set[6].made.width);
}

test "a level is deeper and longer, a take another draw, the same every time, bent it is shorter" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const gpa = arena.allocator();
    const first = try made_of(gpa, "test_hit1_1");
    try t.expectEqualSlices(f32, first, try made_of(gpa, "test_hit1_1"));
    try t.expect(!std.mem.eql(f32, first, try made_of(gpa, "test_hit1_1_b")));
    try t.expect((try made_of(gpa, "test_hit1_3")).len > first.len);
    try t.expect((try made_of(gpa, "test_hit_great_1")).len < first.len);
}

test "a hold's loop is as long as it says and steps over its seam as within" {
    const t = std.testing;
    var arena: std.heap.ArenaAllocator = .init(t.allocator);
    defer arena.deinit();
    const loop = try made_of(arena.allocator(), "test_load2_hold");
    try t.expectEqual(signal.samples_in(0.2), loop.len);
    var widest: f32 = 0;
    for (loop[0 .. loop.len - 1], loop[1..]) |one, after| widest = @max(widest, @abs(after - one));
    try t.expect(@abs(loop[0] - loop[loop.len - 1]) <= widest);
}
