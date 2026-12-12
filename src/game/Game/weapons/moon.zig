//! the moon sword's own: the mist its swings leave, the crescent its level 3 heavies shoot

const std = @import("std");
const Game = @import("../../Game.zig");
const Shots = @import("../fight/Shots.zig");
const Status = @import("../fight/Status.zig");
const particles = @import("../world/particles.zig");

/// the blade came out: a cloud of mist over its reach, drifting the way the swing faced; only
/// the mist slows, level 1 a thin one
/// as a blow of the moon first comes out: its mist and its slam
pub fn step(game: *Game, blade: ?[4]f32) void {
    if (game.player.fighter() != .moon or game.blade_was_out) return;
    const box = blade orelse return;
    leave_mist(game, box);
    slam(game, box);
}

pub fn leave_mist(game: *Game, reach: [4]f32) void {
    const kind: Shots.Kind = if (game.blade_gain(.moon) == 0) .mist_thin else .mist;
    const up = Shots.specs.get(kind).up;
    const at = @Vector(2, f32){ reach[0] + reach[2] / 2, reach[1] + reach[3] / 2 - up };
    const dir = game.player.dir.ahead();
    game.shots.spawn(kind, .player, at, dir, 0);

    // the late heavy (a chain's finisher) shoots no crescent: not combat.is_heavy
    const heavy = switch (game.player.move) {
        .heavy, .heavy2, .charged => true,
        else => false,
    };
    if (!heavy or game.blade_gain(.moon) < 2) return;
    const feet = game.player.feet_middle();
    const lift = Shots.specs.get(.moon).up;
    const from: @Vector(2, f32) = .{
        feet[0] + dir[0] * crescent_out,
        feet[1] - lift + dir[1] * crescent_out,
    };
    const damage = game.player.spec().damage + game.blade_gain(.moon);
    Shots.shoot(game, .moon, .player, from, dir, damage);
}

/// the cleave lands: the stone bites the ground ahead, clods fly, the screen jolts
pub fn slam(game: *Game, reach: [4]f32) void {
    if (game.player.spec().motion != .cleave) return;
    const dir = game.player.dir.ahead();
    const at = @Vector(2, f32){ reach[0] + reach[2] / 2, reach[1] + reach[3] / 2 };
    particles.kick_up_ground(game, at, std.math.atan2(dir[1], dir[0]), std.math.pi, 6);
    game.parts.burst(.clod, at, 1, 6, 1.4, 1.4);
    game_sound.play_at(game, .slam, at[0]);
    const jolt: u8 = if (game.player.move == .charged) Game.leap_shake_charged else Game.leap_shake;
    game.shake = @max(game.shake, jolt);
}

// the crescent leaves this far ahead of the feet, past the blade's arc
const crescent_out = 12;

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const game_sound = @import("../sound.zig");

fn swing(g: *Game) void {
    g.step(test_util.press(.attack));
    for (0..90) |_| g.step(.empty);
}

fn slowed(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.mob(0), .slow);
}

test "moon: a level 1 swing leaves thin mist: one stack, once a swing, however long it hangs" {
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 22);
    g.player.weapon = .moon;
    g.step(test_util.press(.attack));
    var most: u3 = 0;
    var clouds: usize = 0;
    for (0..60) |_| {
        g.step(.empty);
        most = @max(most, slowed(&g));
        for (g.shots.kind[0..g.shots.n]) |k| clouds += @intFromBool(k == .mist_thin);
    }
    try t.expect(clouds > 0);
    try t.expectEqual(@as(u3, 1), most);
}

test "moon: from level 2 the mist stacks twice, a swing each" {
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 22);
    g.player.weapon = .moon;
    g.skilltree.set_blade_level(.moon, 2);
    g.mobs.hp[0] = 100;
    swing(&g);
    try t.expectEqual(@as(u3, 1), slowed(&g));
    swing(&g);
    try t.expectEqual(@as(u3, 2), slowed(&g));
}

test "moon: at level 3 the heavy shoots the crescent, a light does not" {
    var g = Game.init_plain(&overworld.baked);
    _ = test_util.mob_target(&g, 60);
    g.player.weapon = .moon;
    g.skilltree.set_blade_level(.moon, 3);
    var crescents: usize = 0;
    g.step(test_util.press(.attack));
    for (0..90) |_| {
        g.step(.empty);
        for (g.shots.kind[0..g.shots.n]) |k| crescents += @intFromBool(k == .moon);
    }
    try t.expectEqual(@as(usize, 0), crescents);
    const hp = g.mobs.hp[0];
    g.step(test_util.press(.heavy));
    for (0..90) |_| {
        g.step(.empty);
        for (g.shots.kind[0..g.shots.n]) |k| crescents += @intFromBool(k == .moon);
    }
    try t.expect(crescents > 0);
    try t.expect(g.mobs.hp[0] < hp);
    try t.expect(slowed(&g) > 0);
}

test "moon: the mist harms nothing, drifts forward slowing down and fades out" {
    var g = Game.init_plain(&overworld.baked);
    const m = test_util.mob_target(&g, 22);
    const hp = g.mobs.hp[0];
    g.shots.spawn(.mist, .player, .{ m[0] - 20, m[1] }, .{ 1, 0 }, 9);
    const life = Shots.specs.get(.mist).speeds.len;
    var x = g.shots.pos[0][0];
    var step_before: f32 = std.math.inf(f32);
    for (0..life / 2) |_| {
        Shots.step(&g);
        const moved = g.shots.pos[0][0] - x;
        try t.expect(moved > 0 and moved <= step_before);
        step_before = moved;
        x = g.shots.pos[0][0];
    }
    for (0..life) |_| Shots.step(&g);
    try t.expectEqual(hp, g.mobs.hp[0]);
    try t.expectEqual(@as(u3, 2), Status.max_of(g.mobs.kind[0], .slow, 2));
    try t.expectEqual(@as(u3, 1), slowed(&g));
    try t.expectEqual(@as(usize, 0), g.shots.n);
}
