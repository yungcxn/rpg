// bigger tests: scenario files (twice each, against their golden files: runner.check), a
// recorded session replayed, and a seeded random walk, all headless with verifiers
const std = @import("std");
const sim = @import("sim");
const engine = @import("engine");
const runner = @import("runner.zig");
const verify = @import("verify.zig");

// a new scenario needs an empty tests/golden/<name>.txt first, then `zig build test -Dbless`
fn scenario(comptime name: []const u8) !void {
    const script = @embedFile("scenarios/" ++ name ++ ".txt");
    try runner.check(name, script, @embedFile("golden/" ++ name ++ ".txt"));
}

test "scenario walk_run" {
    try scenario("walk_run");
}

test "scenario roll" {
    try scenario("roll");
}

test "scenario collision" {
    try scenario("collision");
}

test "scenario daynight" {
    try scenario("daynight");
}

test "scenario night" {
    try scenario("night");
}

test "scenario talk" {
    try scenario("talk");
}

test "scenario items" {
    try scenario("items");
}

test "scenario combat" {
    try scenario("combat");
}

test "scenario weapons" {
    try scenario("weapons");
}

test "scenario chains" {
    try scenario("chains");
}

test "scenario poise" {
    try scenario("poise");
}

test "scenario wolf" {
    try scenario("wolf");
}

test "scenario stalker" {
    try scenario("stalker");
}

test "scenario ambience" {
    try scenario("ambience");
}

test "scenario tour" {
    try scenario("tour");
}

// the clear places sit within 5 lu of each other (kb/ambience-plan.txt): the 30 s still
// clips of tests/listen by day, at dawn and dusk, and the calm minute under the lone tree
test "clear places sit within 5 lu of each other" {
    const gpa = std.testing.allocator;
    const clips = .{
        "field_noon", "forest_noon", "pond_noon", "cliff_noon",
        "relic_noon", "field_dawn",  "pond_dusk", "field_calm",
    };
    var quietest: f32 = 0;
    var loudest: f32 = -100;
    inline for (clips) |name| {
        const o = try runner.run(gpa, name, @embedFile("listen/" ++ name ++ ".txt"));
        defer gpa.free(o.trace);
        defer gpa.free(o.places);
        const key = "lufs=";
        const at = (std.mem.indexOf(u8, o.places, key) orelse return error.NoLoudness) + key.len;
        const end = std.mem.indexOfScalarPos(u8, o.places, at, '\n') orelse o.places.len;
        const lufs = try std.fmt.parseFloat(f32, o.places[at..end]);
        quietest = @min(quietest, lufs);
        loudest = @max(loudest, lufs);
    }
    try std.testing.expect(loudest - quietest <= 5);
}

// what `rpg --record` writes replays to the same place (its last line expects it)
test "a recorded session replays headless to the same tick and place" {
    const gpa = std.testing.allocator;
    var out: std.Io.Writer.Allocating = .init(gpa);
    defer out.deinit();
    var rec: sim.Recorder = .{ .out = &out.writer };
    try rec.start();
    var prng = std.Random.DefaultPrng.init(7);
    const rand = prng.random();
    var game = sim.Game.init(&sim.world.overworld);
    var held: sim.input.Actions = .empty;
    for (0..3000) |i| {
        if (i % 45 == 0) held = .{ .bits = .{ .mask = rand.int(u6) } };
        if (i == 1000) {
            try rec.command("clock 21");
            game.set_hour(21);
        }
        try rec.tick(held);
        game.step(held);
    }
    try rec.finish(&game);
    const replay = try runner.run(gpa, "recorded", out.written());
    gpa.free(replay.trace);
}

// random held actions for a long time, the verifiers must hold on every tick
test "random walk keeps every invariant" {
    const seeds = [_]u64{ 1, 2, 3, 42, 1337 };
    for (seeds) |seed| {
        var prng = std.Random.DefaultPrng.init(seed);
        const rand = prng.random();
        var game = sim.Game.init(&sim.world.overworld);
        var held: sim.input.Actions = .empty;
        var hold_ticks: u32 = 0;
        for (0..20_000) |_| {
            if (hold_ticks == 0) {
                held = .{ .bits = .{ .mask = rand.int(u6) } };
                hold_ticks = rand.intRangeAtMost(u32, 1, 90);
            }
            hold_ticks -= 1;
            game.step(held);
            try verify.all(&game);
        }
    }
}

// every voice through the game's mixer as it types its pages (a press turns each page 20
// ticks after it is done): no clicks, no clipping, at most two blips of one speaker sounding
// at once, the same mix twice; people a fifth lower and a third higher than the princess
// (longer and shorter blips) on two sign texts too
test "voices: click free, under clipping, never piling up, the same every time" {
    const t = std.testing;
    const d = sim.dialogue;
    var all: [d.signs.len + 6]d.Speech = undefined;
    for (d.signs ++ [_]d.Speech{ d.princess, d.vending_empty }, 0..) |s, i| all[i] = s;
    var n: usize = d.signs.len + 2;
    var people = [2]sim.voice.Row{ sim.voice.person, sim.voice.person };
    people[0].semis = -7;
    people[1].semis = 4;
    for (&people) |*who| {
        for (d.signs[0..2]) |s| {
            all[n] = s;
            all[n].speaker = who;
            n += 1;
        }
    }
    for (all[0..n]) |*sp| {
        const a = voiced(sp);
        const b = voiced(sp);
        try t.expectEqual(a.hash, b.hash);
        try t.expectEqual(@as(u64, 0), a.sound.clicks);
        try t.expectEqual(@as(u64, 0), a.sound.clipped);
        try t.expect(a.sound.peak_db < -3);
        try t.expect(a.most <= 2);
    }
}

const Voiced = struct { hash: u64, sound: engine.Meter.Stretch, most: u32 };

fn voiced(sp: *const sim.dialogue.Speech) Voiced {
    const rate = engine.synth.rate;
    const channels = engine.Mixer.channels;
    const tps = sim.Game.ticks_per_second;
    const unit = sim.sfx.pitch_unit;
    var g = sim.Game.init(&sim.world.overworld);
    g.talk = .{ .speech = sp, .wait = 0 };
    var mixer: engine.Mixer = .{};
    var meter: engine.Meter = .init(rate, channels);
    var hash: std.hash.Wyhash = .init(0);
    var pcm: [(rate / tps + 1) * channels]i16 = undefined;
    // where the latest blips end, in samples
    var ends: [8]u64 = @splat(0);
    var at: u64 = 0;
    var most: u32 = 0;
    var k: usize = 0;
    var idle: u32 = 0;
    var tail: u32 = 0;
    while (tail < tps / 2) {
        if (g.talk) |talk| {
            idle = if (talk.done()) idle + 1 else 0;
        } else tail += 1;
        g.step(if (idle == 20) .initOne(.interact) else .empty);
        var it = g.sounds.intersectWith(sim.voice.sounds).iterator();
        while (it.next()) |s| {
            const x = sim.sfx.samples.get(s);
            const pitch: i32 = g.pitch.get(s);
            mixer.play(x, g.gain.get(s), 0, g.pitch.get(s));
            var live: u32 = 1;
            for (ends) |e| live += @intFromBool(e > at);
            most = @max(most, live);
            ends[k % ends.len] = at + @as(u64, x.len) * unit / @as(u64, @intCast(unit + pitch));
            k += 1;
        }
        const frames: usize = @intCast(g.tick * rate / tps - (g.tick - 1) * rate / tps);
        const out = pcm[0 .. frames * channels];
        mixer.mix(out);
        meter.add(out);
        hash.update(std.mem.sliceAsBytes(out));
        at += frames;
    }
    return .{ .hash = hash.final(), .sound = meter.result(), .most = most };
}

test {
    _ = verify;
    _ = @import("vectors.zig");
    _ = @import("grades.zig");
}

// fuzz (opt-in, bounded: `zig build test --fuzz=100K`; a plain `zig build test` runs only
// the empty input): held action sets for a few ticks each, every invariant on every tick
test "fuzz: any held actions keep every invariant" {
    try std.testing.fuzz({}, struct {
        fn one(_: void, s: *std.testing.Smith) !void {
            var game = sim.Game.init(&sim.world.overworld);
            const all_bits = std.math.maxInt(@FieldType(sim.input.Actions, "bits").MaskInt);
            while (!s.eosWeightedSimple(15, 1)) {
                const mask = s.valueRangeAtMost(u32, 0, all_bits);
                const held: sim.input.Actions = .{ .bits = .{ .mask = @intCast(mask) } };
                for (0..s.valueRangeAtMost(u8, 1, 120)) |_| {
                    game.step(held);
                    try verify.all(&game);
                }
            }
        }
    }.one, .{});
}

// any control line gets a reply or a pending step, never a crash
test "fuzz: control lines never crash" {
    try std.testing.fuzz({}, struct {
        fn one(_: void, s: *std.testing.Smith) !void {
            var game = sim.Game.init(&sim.world.overworld);
            var ctl: sim.control.Control = .{};
            var line: [96]u8 = undefined;
            var reply: [512]u8 = undefined;
            const v: sim.control.View = .{ .cam = .{ 0, 0 }, .view = runner.view };
            while (!s.eosWeightedSimple(7, 1)) {
                const n = s.slice(&line);
                _ = ctl.command(line[0..n], &game, v, &reply);
                ctl.steps_left = @min(ctl.steps_left, 5);
                while (ctl.may_tick() and ctl.steps_left > 0) {
                    game.step(ctl.actions());
                    _ = ctl.ticked();
                }
            }
        }
    }.one, .{});
}
