// bigger tests: scenario files (twice each, against their golden files: runner.check), a
// recorded session replayed, and a seeded random walk, all headless with verifiers
const std = @import("std");
const sim = @import("sim");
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

test "scenario wolf" {
    try scenario("wolf");
}

test "scenario ambience" {
    try scenario("ambience");
}

test "scenario tour" {
    try scenario("tour");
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
