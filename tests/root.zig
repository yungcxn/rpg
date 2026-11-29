// bigger tests: scenario files and a seeded random walk, all headless with verifiers
const std = @import("std");
const sim = @import("sim");
const runner = @import("runner.zig");
const verify = @import("verify.zig");

test "scenario walk_run" {
    try runner.run("walk_run", @embedFile("scenarios/walk_run.txt"));
}

test "scenario roll" {
    try runner.run("roll", @embedFile("scenarios/roll.txt"));
}

test "scenario collision" {
    try runner.run("collision", @embedFile("scenarios/collision.txt"));
}

test "scenario daynight" {
    try runner.run("daynight", @embedFile("scenarios/daynight.txt"));
}

test "scenario night" {
    try runner.run("night", @embedFile("scenarios/night.txt"));
}

test "scenario talk" {
    try runner.run("talk", @embedFile("scenarios/talk.txt"));
}

test "scenario items" {
    try runner.run("items", @embedFile("scenarios/items.txt"));
}

test "scenario combat" {
    try runner.run("combat", @embedFile("scenarios/combat.txt"));
}

test "scenario weapons" {
    try runner.run("weapons", @embedFile("scenarios/weapons.txt"));
}

test "scenario wolf" {
    try runner.run("wolf", @embedFile("scenarios/wolf.txt"));
}

test "scenario tour" {
    try runner.run("tour", @embedFile("scenarios/tour.txt"));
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
