//! tests: the werewolf's pack circles him, takes who comes to the rim, goes over him and with him

const std = @import("std");
const Game = @import("../../Game.zig");
const fixed = @import("engine:fixed.zig");
const fight_form_wolf_ring = @import("../../fight/form/wolf/ring.zig");
const entity_mob = @import("../../entity/mob.zig");
const RingHound = @import("Ring/Hound.zig");
const input_control = @import("../../input/control.zig");
const test_util = @import("../test_util.zig");

const t = std.testing;

// a foe `px` before him that takes a lot, the pack round him since `ticks`
fn facing(level: u2, px: i32, kind: entity_mob.Kind, ticks: usize) Game {
    var game = Game.init_plain();
    _ = test_util.mob_target(&game, px);
    const stands = game.mobs.pos[0];
    test_util.arena(&game, &.{fixed.px(stands)}, &.{kind});
    game.mobs.pos[0] = stands;
    test_util.still(&game, 0);
    game.mobs.hp[0] = 1000;
    game.player.form = .wolf;
    game.player.beast.held.set = .ring;
    game.player.beast.held.levels.set(.ring, 1);
    game.skilltree.set_blade_level(.ring, level);
    run(&game, null, ticks);
    return game;
}

fn run(game: *Game, key: ?input_control.Action, ticks: usize) void {
    if (key) |pressed| game.step(test_util.press(pressed));
    for (0..ticks) |_| game.step(.empty);
}

fn off_him(game: *const Game) f32 {
    return fixed.float_of(game.mobs.middle(0)[0] - game.player.feet_middle()[0]);
}

fn biting(game: *const Game) usize {
    var out: usize = 0;
    for (game.runs.ring.hounds()) |*hound| out += @intFromBool(hound.foe != null);
    return out;
}

test "one, three, seven of them come up out of the grass, and go under with his weapon" {
    for (RingHound.count_of, 1..) |count, level| {
        var game = facing(@intCast(level), 300, .grazer, 1);
        const ring = &game.runs.ring;
        try t.expectEqual(count, ring.hounds().len);
        for (ring.hounds()) |*hound| try t.expect(!hound.seen());
        run(&game, null, 60);
        for (ring.hounds()) |*hound| try t.expect(hound.seen());
        game.player.beast.held.set = .claws;
        run(&game, null, 60);
        try t.expectEqual(0, ring.hounds().len);
    }
}

test "a small foe struck out to the rim is taken by one, thrown back, the ring a step closer" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 26, .grazer, 150);
        const ring = &game.runs.ring;
        const hp = game.mobs.hp[0];
        game.step(test_util.press(.attack));
        var furthest: f32 = 0;
        var most: usize = 0;
        for (0..110) |_| {
            game.step(.empty);
            furthest = @max(furthest, off_him(&game));
            most = @max(most, biting(&game));
        }
        const struck = game.player.spec().damage;
        try t.expect(furthest > 50);
        try t.expectEqual(1, most);
        try t.expect(hp - game.mobs.hp[0] > struck);
        try t.expectEqual(1, ring.near);
        try t.expectEqual(1, game.player.beast.how.count);
        try t.expect(off_him(&game) > 0 and off_him(&game) < 48);
        try t.expectEqual(0, ring.height(0));
    }
}

test "his lights reach as far up and down the field, and to both sides" {
    const Way = @TypeOf(@as(Game, undefined).player.dir);
    for (std.enums.values(Way)) |dir| {
        var game = facing(1, 28, .grazer, 1);
        const way = dir.way();
        const off: @Vector(2, i32) = .{ way[0] * 28, way[1] * 24 };
        const foot: @Vector(2, i32) = .{ game.mobs.middle(0)[0], game.mobs.foot_y(0) };
        test_util.feet_at(&game, foot - fixed.from_px(off));
        game.player.dir = dir;
        run(&game, .attack, 30);
        try t.expect(game.mobs.hp[0] < 1000);
    }
}

test "who only stands at the rim is let be" {
    const game = facing(3, 70, .grazer, 200);
    try t.expectEqual(1000, game.mobs.hp[0]);
    try t.expectEqual(0, game.runs.ring.near);
}

test "a big one struck is bitten in the leg and turns to the wolf, it never leaves the ground" {
    var game = facing(2, 34, test_util.big, 150);
    const ring = &game.runs.ring;
    game.step(test_util.press(.attack));
    var turned = false;
    for (0..140) |_| {
        game.step(.empty);
        turned = turned or ring.bitten.gropes(0) != null;
        try t.expectEqual(0, ring.height(0));
    }
    try t.expect(turned);
    try t.expectEqual(0, ring.near);
}

test "flat under them nothing reaches him, after it the ring is wide again" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 40, .grazer, 150);
        const ring = &game.runs.ring;
        ring.near = 2;
        const gain = level - 1;
        const hp = game.mobs.hp[0];
        run(&game, .heavy, fight_form_wolf_ring.drops_at(gain) - 6);
        try t.expect(!game.player.invulnerable());
        run(&game, null, 10);
        try t.expect(game.player.invulnerable());
        try t.expectEqual(2, ring.near);
        while (game.player.invulnerable()) run(&game, null, 1);
        run(&game, null, 1);
        try t.expectEqual(0, ring.near);
        run(&game, null, 80);
        try t.expect(game.mobs.hp[0] < hp);
        for (ring.hounds()) |*hound| try t.expectEqual(.free, hound.act);
    }
}

test "his shoulder takes a small one along to the rim, there it is over though the key is held" {
    var game = facing(1, 30, .grazer, 150);
    const from = game.player.pos[0];
    for (0..34) |_| game.step(test_util.press(.attack));
    try t.expectEqual(fight_form_wolf_ring.shoves, game.player.move);
    try t.expect(game.runs.ring.shoved.isSet(0));
    try t.expect(game.player.pos[0] > from);
    const most = for (0..70) |tick| {
        if (game.player.move == fight_form_wolf_ring.flings) break tick;
        game.step(test_util.press(.attack));
    } else return error.NeverFlung;
    try t.expect(most > 0);
    run(&game, null, 40);
    try t.expect(game.mobs.hp[0] < 1000);
}

test "a big one stops his shoulder, is rocked and bitten in the leg" {
    var game = facing(2, 50, .ogre, 150);
    const foot: @Vector(2, i32) = .{ game.mobs.middle(0)[0], game.mobs.foot_y(0) };
    test_util.feet_at(&game, foot - fixed.from_px(.{ 50, 0 }));
    for (0..90) |_| {
        if (game.player.move == fight_form_wolf_ring.flings) break;
        game.step(test_util.press(.attack));
    } else return error.NeverStopped;
    const struck = 1000 - game.mobs.hp[0];
    try t.expect(struck > 0);
    try t.expect(game.player.feet_middle()[0] < game.mobs.middle(0)[0]);
    run(&game, null, 60);
    try t.expect(1000 - game.mobs.hp[0] > struck);
}

test "he runs on the ring by stages, herds who is in it and breaks out through its middle" {
    for (1..4) |level| {
        var game = facing(@intCast(level), 30, .grazer, 150);
        const ring = &game.runs.ring;
        const middle = ring.middle;
        for (0..90) |_| game.step(test_util.press(.heavy));
        try t.expectEqual(fight_form_wolf_ring.joins, game.player.move);
        try t.expectEqual(level, ring.stage);
        try t.expect(ring.near >= ring.stage);
        const him = fixed.to_float(game.player.feet_middle());
        try t.expect(@abs(RingHound.length((him - ring.middle) / ring.half) - 1) < 0.25);
        try t.expect(RingHound.length(ring.middle - middle) < 2);
        run(&game, null, 2);
        try t.expectEqual(fight_form_wolf_ring.breaks, game.player.move);
        run(&game, null, 20);
        const now = fixed.to_float(game.player.feet_middle());
        try t.expect(@reduce(.Add, (now - ring.middle) * (him - ring.middle)) <
            @reduce(.Add, (him - ring.middle) * (him - ring.middle)));
        run(&game, null, 60);
        try t.expectEqual(0, ring.near);
        try t.expect(game.mobs.hp[0] < 1000);
    }
}

test "from the second stage on his way out breaks a small one, not a big one" {
    for ([_]entity_mob.Kind{ .grazer, test_util.big }) |kind| {
        var game = facing(3, 60, kind, 100);
        for (0..90) |_| game.step(test_util.press(.heavy));
        const scene = game.make_scene();
        const context: @import("Context.zig") = .of(scene, &game.runs.knocks);
        game.player.move = fight_form_wolf_ring.breaks;
        const bite = game.runs.ring.bite(context, 20, 0, .{ 0, 0 });
        try t.expectEqual(kind == .grazer, bite.damage >= game.mobs.hp[0]);
    }
}

test "he runs off and they go along with him, a wall hides them" {
    var game = facing(3, 300, .grazer, 100);
    for (0..90) |_| game.step(test_util.press(.right));
    const him = fixed.to_float(game.player.feet_middle());
    for (game.runs.ring.hounds()) |*hound| {
        try t.expect(RingHound.length(hound.at - him) < 130);
        const ground = RingHound.ground_at(&game.solid, .of(&game.counters), hound.at);
        if (ground == .none) try t.expect(hound.sink > 10);
    }
}

test "far off all at once, circling or not, they are with him again" {
    for ([_]i32{ 40, 300 }) |px| {
        var game = facing(2, px, .grazer, 100);
        const him = game.player.feet_middle() - fixed.from_px(.{ 600, 0 });
        test_util.feet_at(&game, him);
        run(&game, null, 60);
        for (game.runs.ring.hounds()) |*hound| {
            const off = RingHound.length(hound.at - fixed.to_float(game.player.feet_middle()));
            try t.expect(off < 130);
        }
    }
}

test "a leap over him breaks a small one once the ring was close, on the first level never" {
    for ([_]struct { u2, u2, bool }{ .{ 3, 2, true }, .{ 1, 3, false } }) |case| {
        const level, const near, const broken = case;
        var game = facing(level, 26, .grazer, 150);
        test_util.feet_at(&game, game.mobs.middle(0) + fixed.from_px(.{ -10, 10 }));
        game.runs.ring.near = near;
        run(&game, .heavy, 150);
        // whose shield no one cracked keeps its last hp whatever strikes it
        try t.expect(game.mobs.hp[0] < 1000);
        try t.expectEqual(broken, game.mobs.hp[0] <= 1);
    }
}

test "a grazer flung over its lawn's edge reels blind and flies on as far as any" {
    var game = facing(1, 26, .grazer, 150);
    game.mobs.home[0] -= fixed.from_px(.{ 40, 0 });
    var furthest: f32 = 0;
    var blind = false;
    game.step(test_util.press(.attack));
    for (0..45) |_| {
        game.step(.empty);
        blind = blind or game.mobs.state[0] == .blind;
        furthest = @max(furthest, off_him(&game));
    }
    try t.expect(blind);
    try t.expect(furthest > 50);
}
