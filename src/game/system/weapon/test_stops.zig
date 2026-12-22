//! tests: how long the vampire's moves hold the world still on a hit, every set and move

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Game = @import("../../Game.zig");
const health = @import("../../player/health.zig");
const weapon_set = @import("../../fight/form/vampire/weapon_set.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");
const fight_hit = @import("../fight/hit.zig");
const view_mob = @import("../../view/mob.zig");

const t = std.testing;

const Felt = struct {
    // ticks held in all, the holds they came in, the longest of them
    ticks: u32 = 0,
    holds: u32 = 0,
    longest: u32 = 0,
    landed: bool = false,
};

const Case = struct {
    set: weapon_set.Id,
    key: input_control.Action,
    held: u16 = 1,
    veined: bool = false,
};

// full level, crabs before him with `hp` each
fn felt(case: Case, hp: u16) Felt {
    var game = Game.init_plain();
    game.player.form = .vampire;
    const held: weapon_set.Held = .{ .set = case.set, .levels = .initFill(1) };
    game.skilltree.set_blade_level(held.weapon(), 3);
    game.player.sets.levels = game.skilltree.vampire_sets();
    game.player.sets.set = case.set;
    game.player.blood.stacks = 5;
    game.vitals.mana = health.in_parts(200);
    const middle = test_util.mob_target(&game, 0);
    const aheads = [_]@Vector(2, i32){ .{ 28, 0 }, .{ 44, 8 }, .{ 60, -8 }, .{ 84, 4 } };
    game.mobs.n = aheads.len;
    for (aheads, 0..) |ahead, i| {
        game.mobs.kind[i] = .crab;
        game.mobs.hp[i] = hp;
        game.mobs.pos[i] = game.mobs.pos[0];
        game.mobs.pos[i] += middle - game.mobs.middle(i) + fixed.from_px(ahead);
        test_util.still(&game, i);
    }
    for (0..aheads.len) |i| {
        _ = game.statuses.inflict(i, .wound, 3, 3);
    }
    if (case.veined) for (0..2) |_| {
        for (0..60) |k| game.step(if (k == 0) test_util.press(.attack) else .empty);
    };
    var out: Felt = .{};
    var run: u32 = 0;
    for (0..@as(u32, case.held) + 160) |tick| {
        for (0..game.mobs.n) |i| if (game.mobs.state[i] == .recover) test_util.still(&game, i);
        game.step(if (tick < case.held) test_util.press(case.key) else .empty);
        for (0..aheads.len) |i| out.landed = out.landed or game.mobs.hp[i] < hp;
        if (game.juice.hit_stop == 0) {
            run = 0;
            continue;
        }
        out.holds += @intFromBool(run == 0);
        run += 1;
        out.ticks += 1;
        out.longest = @max(out.longest, run);
    }
    return out;
}

const cases = [_]Case{
    .{ .set = .slash_drink, .key = .attack },
    .{ .set = .slash_drink, .key = .heavy },
    .{ .set = .slash_drink, .key = .heavy, .held = 120 },
    .{ .set = .batcall, .key = .attack },
    .{ .set = .batcall, .key = .attack, .held = 80 },
    .{ .set = .batcall, .key = .heavy },
    .{ .set = .batcall, .key = .heavy, .held = 120 },
    .{ .set = .veinleash, .key = .attack },
    .{ .set = .veinleash, .key = .heavy },
    .{ .set = .veinleash, .key = .heavy, .held = 100 },
    .{ .set = .veinleash, .key = .heavy, .veined = true },
    .{ .set = .shadow, .key = .attack },
    .{ .set = .shadow, .key = .attack, .held = 120 },
    .{ .set = .shadow, .key = .heavy },
    .{ .set = .shadow, .key = .heavy, .held = 90 },
    .{ .set = .bloodslash, .key = .attack },
    .{ .set = .bloodslash, .key = .attack, .held = 80 },
    .{ .set = .bloodslash, .key = .heavy },
    .{ .set = .bloodslash, .key = .heavy, .held = 110 },
};

// the moves he lands with his own hand, teeth or body: all others only fling something
fn touches(case: Case) bool {
    return switch (case.set) {
        .slash_drink => true,
        .veinleash => case.key == .attack or case.veined,
        .shadow => case.key == .heavy and case.held > 1,
        .batcall, .bloodslash => false,
    };
}

test "stops: what he flings never holds the world, what he touches does once, a tenth of a second" {
    for (cases) |case| for ([_]u16{ 3000, 6 }) |hp| {
        const out = felt(case, hp);
        errdefer std.debug.print("{t} {t} held {d}: {}\n", .{ case.set, case.key, case.held, out });
        try t.expect(out.holds <= @intFromBool(touches(case)));
        try t.expect(out.longest <= weapon_set.stop.most);
        try t.expect(out.landed);
    };
}

test "stops: a foe struck by what flew at it jolts by itself, there and back" {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, 20);
    game.tick = 100;
    game.mobs.hp[0] = 1000;
    _ = fight_hit.hit_mob(game.make_scene(), 0, .flown, 1, 0, .{ 0, 0 }, .clank);
    try t.expectEqual(0, game.juice.hit_stop);
    var most: f32 = 0;
    for (100..120) |tick| most = @max(most, @abs(view_mob.jolt(&game.mobs, 0, @intCast(tick))));
    try t.expect(most > 0);
    try t.expectEqual(0, view_mob.jolt(&game.mobs, 0, 120));
}
