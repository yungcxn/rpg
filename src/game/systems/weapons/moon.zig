//! the moon sword's own: the mist its swings leave, the crescent its level 3 heavies shoot

const std = @import("std");
const Game = @import("../../Game.zig");
const Shots = @import("../fight/Shots.zig");
const Status = @import("../fight/Status.zig");
const combat = @import("../../fight/combat.zig");
const particles = @import("../fx/particles.zig");

/// as a blow of the moon first comes out: its mist or its crescent, and its slam; every tick
/// each crescent in flight sheds its wake
pub fn step(game: *Game, blade: ?[4]f32) void {
    shed_wakes(game);
    if (game.player.fighter() != .moon or game.blade_was_out) return;
    const box = blade orelse return;
    leave_mist(game, box);
    slam(game, box);
}

/// a level 3 heavy shoots the crescent from the middle of its reach (the user 2026-12-13: the
/// tip too far, the feet in the body), its mist trailing as its wake;
/// any other swing leaves a cloud of mist ahead of its reach, drifting the way it faced (level 1
/// a thin one)
pub fn leave_mist(game: *Game, reach: [4]f32) void {
    const dir = game.player.dir.ahead();
    if (shoots_crescent(game)) {
        // the reach is a ground box: a level crescent keeps its own height over the feet
        const level_y = game.player.feet_middle()[1] - Shots.specs.get(.moon).up;
        const from: @Vector(2, f32) = .{
            reach[0] + reach[2] / 2,
            if (dir[1] == 0) level_y else reach[1] + reach[3] / 2,
        };
        const damage = combat.leveled(game.player.spec().damage, game.blade_gain(.moon));
        Shots.shoot(game, .moon, .player, from, dir, damage);
        return;
    }

    const kind: Shots.Kind = if (game.blade_gain(.moon) == 0) .mist_thin else .mist;
    const up = Shots.specs.get(kind).up;
    const at = @Vector(2, f32){
        reach[0] + reach[2] / 2 + dir[0] * mist_out,
        reach[1] + reach[3] / 2 - up + dir[1] * mist_out,
    };
    game.shots.spawn(kind, .player, at, dir, 0);
}

// the late heavy (a chain's finisher) shoots no crescent: not combat.is_heavy
fn shoots_crescent(game: *const Game) bool {
    const heavy = switch (game.player.move) {
        .heavy, .heavy2, .charged => true,
        else => false,
    };
    return heavy and game.blade_gain(.moon) >= 2;
}

// a crescent drops a wake cloud on its own path every few ticks, wholly behind its middle; the
// bodies it struck are struck for its wake too, so the wake slows only what the crescent missed
fn shed_wakes(game: *Game) void {
    const s = &game.shots;
    const n = s.n;
    for (0..n) |i| {
        if (s.kind[i] != .moon or s.age[i] % wake_every != 0) continue;
        const dir = s.dir[i];
        const at = s.pos[i] - dir * @as(@Vector(2, f32), @splat(Shots.specs.get(.wake).along / 2));
        const struck = s.struck[i];
        s.spawn(.wake, .player, at, dir, 0);
        s.struck[s.n - 1] = struck;
    }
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

// a swing's mist sits this far past the middle of its reach (q and a 2026-12-13: further out)
const mist_out = 6;
// ticks between two wake clouds of a flying crescent
const wake_every = 8;

const t = std.testing;
const test_util = @import("../test_util.zig");
const engine = @import("engine");
const game_sound = @import("../audio/sound.zig");

fn swing(g: *Game) void {
    g.step(test_util.press(.attack));
    for (0..90) |_| g.step(.empty);
}

fn slowed(g: *const Game) u3 {
    return g.statuses.stacks(Status.Carrier.mob(0), .slow);
}

test "moon: a level 1 swing leaves thin mist: one stack, once a swing, however long it hangs" {
    var g = Game.init_plain();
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
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 22);
    g.player.weapon = .moon;
    g.skilltree.set_blade_level(.moon, 2);
    g.mobs.hp[0] = 1000;
    swing(&g);
    try t.expectEqual(@as(u3, 1), slowed(&g));
    swing(&g);
    try t.expectEqual(@as(u3, 2), slowed(&g));
}

test "moon: at level 3 the heavy shoots the crescent, a light does not" {
    var g = Game.init_plain();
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
    var g = Game.init_plain();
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

fn count(g: *const Game, kind: Shots.Kind) usize {
    var n: usize = 0;
    for (g.shots.kind[0..g.shots.n]) |k| n += @intFromBool(k == kind);
    return n;
}

test "moon: the crescent heavy leaves no swing mist; its wake slows only what it missed" {
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 100);
    g.solid = @splat(false);
    g.progress.gone = .full;
    g.mobs.hp[0] = 1000;
    g.player.weapon = .moon;
    g.skilltree.set_blade_level(.moon, 3);
    g.step(test_util.press(.heavy));
    var wakes: usize = 0;
    var most: u3 = 0;
    for (0..150) |_| {
        g.step(.empty);
        try t.expectEqual(@as(usize, 0), count(&g, .mist) + count(&g, .mist_thin));
        wakes = @max(wakes, count(&g, .wake));
        most = @max(most, slowed(&g));
    }
    try t.expect(wakes >= 4);
    try t.expectEqual(@as(u3, 1), most);
}

test "moon: a mob stepping into a crescent's wake is slowed" {
    var g = Game.init_plain();
    _ = test_util.mob_target(&g, 60);
    const home = g.mobs.pos[0];
    g.mobs.pos[0] = .{ home[0], home[1] + 200 };
    g.player.weapon = .moon;
    g.skilltree.set_blade_level(.moon, 3);
    g.step(test_util.press(.heavy));
    for (0..90) |_| g.step(.empty);
    try t.expect(count(&g, .wake) > 0);
    try t.expectEqual(@as(u3, 0), slowed(&g));

    g.mobs.pos[0] = home;
    g.step(.empty);
    try t.expectEqual(@as(u3, 1), slowed(&g));
}

test "moon: the crescent leaves from the middle of the swing, past the body, every facing" {
    for ([_]engine.Strip.Dir{ .right, .left, .down, .up }) |facing| {
        var g = Game.init_plain();
        g.solid = @splat(false);
        g.progress.gone = .full;
        g.mobs.n = 0;
        g.player.weapon = .moon;
        g.skilltree.set_blade_level(.moon, 3);
        g.player.dir = facing;
        g.step(test_util.press(.heavy));
        while (count(&g, .moon) == 0) g.step(.empty);
        // the body stands 16 px wide and 32 tall over the feet; the crescent's middle leaves it
        // (going up it leaves from behind the head), and stays within the swing's reach
        const out = g.shots.pos[0] - g.player.feet_middle();
        const past: f32 = switch (facing) {
            .right => out[0] - 8,
            .left => -out[0] - 8,
            .down => out[1],
            .up => -out[1] - 16,
        };
        try t.expect(past > 8 and past < 22);
    }
}
