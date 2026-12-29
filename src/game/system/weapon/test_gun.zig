//! the pirate's gun in the run: its chain, its loads, the leap eight ways, the ride and its burst

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const combat = @import("../../fight/combat.zig");
const Game = @import("../../Game.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Kind = @import("../../entity/mob.zig").Kind;
const Action = @import("../../input/control.zig").Action;
const Actions = @import("../../input/control.zig").Actions;
const fight_form_pirate_gun = @import("../../fight/form/pirate/gun.zig");
const health = @import("../../player/health.zig");
const hurt = @import("../fight/hurt.zig");
const fight_hit = @import("../fight/hit.zig");
const dump = @import("engine:dump.zig");
const layout = @import("engine:shader/layout.zig");
const game_overworld = @import("../../overworld.zig");
const world_grid = @import("../../world/grid.zig");
const Dir = @import("engine:sheet/Strip.zig").Dir;
const InHands = @import("Gun/InHands.zig");
const test_util = @import("../test_util.zig");
const Marks = @import("Gun/Marks.zig");
const test_wheel = @import("test_wheel.zig");

const t = std.testing;
const attack = test_util.press(.attack);
pub const heavy = test_util.press(.heavy);
const Leap = fight_form_pirate_gun.Leap;
const Ride = fight_form_pirate_gun.Ride;
const dirs = std.enums.values(Dir);

pub fn gunner(level: u2) Game {
    var game = Game.init();
    game.mobs.n = 0;
    game.player.form = .pirate;
    game.player.hats.set = .bicorn;
    game.skilltree.set_blade_level(.gun, level);
    game.player.hats.levels.set(.bicorn, level);
    game.player.gain = level - 1;
    game.player.dir = .right;
    test_util.feet_at(&game, test_wheel.open_ground(&game));
    game.step(.empty);
    return game;
}

// one tick of `actions`, his breath never short
pub fn ticks(game: *Game, actions: Actions, count: usize) void {
    for (0..count) |_| {
        game.vitals.stamina = (health.Vitals{}).stamina;
        game.step(actions);
    }
}

fn stands(game: *Game, comptime kind: Kind, off: [2]i32) void {
    test_wheel.placed(game, kind, 1, .{off});
    test_util.still(game, 0);
    game.mobs.hp[0] = 4000;
}

// a foe whose shield any blow ends
fn frail(game: *Game, comptime kind: Kind, off: [2]i32) void {
    stands(game, kind, off);
    game.mobs.shield[0].heat();
}

// a move of his from its first tick, no key pressed
fn starts(game: *Game, move: combat.Move) void {
    game.player.set_mode(.attack);
    game.player.follow(move);
    game.runs.gun.seen = null;
}

// ticks the world is held in the next `count`
fn frozen(game: *Game, count: usize) usize {
    var out: usize = 0;
    for (0..count) |_| {
        ticks(game, .empty, 1);
        out += @intFromBool(game.juice.hit_stop > 0);
    }
    return out;
}

// a wall `thick` tiles deep and wider than him, as close before him as he can stand
fn against_wall(game: *Game, thick: i32) [2]f32 {
    const tile = layout.tile_px;
    const way = game.player.dir.way();
    const across = @Vector(2, i32){ @intCast(@abs(way[1])), @intCast(@abs(way[0])) };
    const at = fixed.px(game.player.feet_middle());
    for (0..@intCast(thick)) |deep| for (0..5) |wide| {
        const out: @Vector(2, i32) = @splat(tile * (2 + @as(i32, @intCast(deep))));
        const side: @Vector(2, i32) = @splat(tile * (@as(i32, @intCast(wide)) - 2));
        game.solid.set(game_overworld.tile_index(at + way * out + across * side));
    };
    for (0..2 * tile) |_| {
        game.player.move_by(way * @as(@Vector(2, i32), @splat(fixed.one)), &game.solid);
    }
    game.player.place(game.player.pos);
    return game.player.dir.ahead();
}

// pressed on and on, until `move` begins
fn chained_to(game: *Game, move: combat.Move) !void {
    for (0..300) |tick| {
        ticks(game, if (tick % 6 < 2) attack else .empty, 1);
        if (game.player.mode == .attack and game.player.move == move) return;
    }
    return error.NeverCame;
}

fn until(game: *Game, actions: Actions, move: combat.Move, tick: u32) !void {
    for (0..300) |_| {
        const player = &game.player;
        if (player.mode == .attack and player.move == move and player.mode_ticks >= tick) return;
        ticks(game, actions, 1);
    }
    return error.NeverCame;
}

test "gun: shove, turn, stamp, then a volley of as many loads as the level holds" {
    for (1..4) |level| {
        var game = gunner(@intCast(level));
        const gun = &game.runs.gun;
        try chained_to(&game, .light2);
        try chained_to(&game, .light3);
        try until(&game, .empty, .light3, 0);
        // dug in or not: the stamp alone fills it
        try chained_to(&game, .light4);
        try t.expectEqual(level - 1, gun.loads);
        var flew: usize = 0;
        for (0..90) |_| {
            ticks(&game, .empty, 1);
            for (&gun.shots.list) |*shot| flew += @intFromBool(shot.live and shot.age == 1);
        }
        try t.expectEqual(0, gun.loads);
        // the third level's grape is seven shards
        try t.expectEqual(([3]usize{ 1, 2, 9 })[level - 1], flew);
        for (&gun.shots.list) |*shot| try t.expect(!shot.live);
    }
}

test "gun: loads stay till they are shot, a loaded light shoots at once, another hat empties it" {
    var game = gunner(2);
    const gun = &game.runs.gun;
    gun.loads = 2;
    ticks(&game, .empty, 200);
    try t.expectEqual(2, gun.loads);
    gun.loads = 1;
    const from = game.player.pos[0];
    ticks(&game, attack, 1);
    try t.expectEqual(combat.Move.light4, game.player.move);
    try t.expectEqual(0, gun.loads);
    ticks(&game, .empty, 80);
    // the ball throws him back
    try t.expect(from - game.player.pos[0] > 20 * fixed.one);
    gun.loads = 2;
    game.player.hats.set = .tricorn;
    ticks(&game, .empty, 1);
    try t.expectEqual(0, gun.loads);
}

test "gun: held as the stamp ends he digs in, let go he shoots and never leaves the ground" {
    var game = gunner(3);
    try chained_to(&game, .light3);
    try until(&game, attack, fight_form_pirate_gun.digs, 5);
    try t.expectEqual(3, game.runs.gun.loads);
    try until(&game, .empty, fight_form_pirate_gun.braced, 0);
    for (0..60) |_| {
        ticks(&game, .empty, 1);
        try t.expectEqual(0, game.runs.gun.high);
    }
    try t.expectEqual(0, game.runs.gun.loads);
}

test "gun: a shove, a ball, a stamp, a chain hurt a foe once each, a small one flies" {
    const moves = [_]struct { move: combat.Move, loads: u2 }{
        .{ .move = .light1, .loads = 0 },
        .{ .move = .light4, .loads = 1 },
        .{ .move = .light3, .loads = 0 },
        .{ .move = .light4, .loads = 2 },
    };
    for (moves) |one| {
        var game = gunner(2);
        stands(&game, .crab, .{ 30, 0 });
        game.runs.gun.loads = one.loads;
        const before = game.mobs.pos[0][0];
        starts(&game, one.move);
        var hits: usize = 0;
        var highest: f32 = 0;
        for (0..70) |_| {
            const hp = game.mobs.hp[0];
            ticks(&game, .empty, 1);
            hits += @intFromBool(game.mobs.hp[0] < hp);
            highest = @max(highest, game.runs.gun.tosses.height(0, game.tick));
        }
        // the chain's ball follows it
        try t.expectEqual(@max(1, one.loads), hits);
        try t.expect(highest > 1 and game.mobs.pos[0][0] > before);
    }
}

test "gun: the turn takes them one by one as it comes round, on all four sides" {
    for ([_]@TypeOf(gunner(1).player.dir){ .right, .left, .down, .up }) |dir| {
        var game = gunner(2);
        game.player.dir = dir;
        const around = [4][2]i32{ .{ 16, 0 }, .{ 0, 10 }, .{ -16, 0 }, .{ 0, -10 } };
        test_wheel.placed(&game, .crab, 4, around);
        for (0..4) |i| test_util.still(&game, i);
        ticks(&game, attack, 1);
        game.player.move = .light2;
        game.player.mode_ticks = 0;
        var struck_at: [4]u32 = @splat(0);
        var hits: [4]usize = @splat(0);
        for (0..46) |_| {
            const hp = game.mobs.hp;
            ticks(&game, .empty, 1);
            for (0..4) |i| if (game.mobs.hp[i] < hp[i]) {
                // thrown into each other they are hurt again
                if (hits[i] == 0) struck_at[i] = game.player.mode_ticks;
                hits[i] += 1;
            };
        }
        for (hits) |n| try t.expect(n >= 1);
        // the ring lies flat, up and down it reaches less far; clockwise from ahead of him, looking
        // left the other way round
        if (dir == .down) std.mem.swap(u32, &struck_at[1], &struck_at[3]);
        try t.expect(std.sort.isSorted(u32, &struck_at, {}, std.sort.asc(u32)));
        try t.expect(struck_at[0] < struck_at[1] and struck_at[1] < struck_at[2]);
    }
}

test "gun: tapped he leaps the way the stick is held, eight ways and ahead" {
    const Way = struct { held: []const Action, x: i32, y: i32 };
    const ways = [_]Way{
        .{ .held = &.{}, .x = 1, .y = 0 },
        .{ .held = &.{.right}, .x = 1, .y = 0 },
        .{ .held = &.{.left}, .x = -1, .y = 0 },
        .{ .held = &.{.up}, .x = 0, .y = -1 },
        .{ .held = &.{.down}, .x = 0, .y = 1 },
        .{ .held = &.{ .right, .up }, .x = 1, .y = -1 },
        .{ .held = &.{ .right, .down }, .x = 1, .y = 1 },
        .{ .held = &.{ .left, .up }, .x = -1, .y = -1 },
        .{ .held = &.{ .left, .down }, .x = -1, .y = 1 },
    };
    for (1..4) |level| for (ways) |way| {
        var game = gunner(@intCast(level));
        const from = game.player.pos;
        ticks(&game, heavy, 1);
        var held: Actions = .empty;
        for (way.held) |one| held.insert(one);
        ticks(&game, held, 20);
        var highest: f32 = 0;
        for (0..60) |_| {
            if (game.player.mode != .attack) break;
            ticks(&game, .empty, 1);
            highest = @max(highest, game.runs.gun.high);
        }
        const gone = fixed.to_float(game.player.pos - from);
        const far = Leap.far[level - 1];
        const slant: f32 = if (way.x != 0 and way.y != 0) std.math.sqrt1_2 else 1;
        try t.expectApproxEqAbs(@as(f32, @floatFromInt(way.x)) * slant * far, gone[0], 1.5);
        try t.expectApproxEqAbs(@as(f32, @floatFromInt(way.y)) * slant * far, gone[1], 1.5);
        try t.expect(highest > 3);
        try t.expectEqual(0, game.runs.gun.high);
    };
}

test "gun: a wall and a big foe end the leap, a small one is flown through" {
    var walled = gunner(3);
    const by = fixed.px(walled.player.feet_middle()) + @Vector(2, i32){ 40, 0 };
    walled.solid.set(@import("../../overworld.zig").tile_index(by));
    const from = walled.player.pos[0];
    ticks(&walled, heavy, 1);
    try until(&walled, .empty, .heavy, Leap.lands(2));
    // the wall lands him once
    try t.expectEqual(1, marked(&walled, .furrow));
    ticks(&walled, .empty, 8);
    try t.expectEqual(2, marked(&walled, .burning));
    ticks(&walled, .empty, 70);
    try t.expect(walled.player.pos[0] - from < 40 * fixed.one);
    try t.expect(walled.player.mode != .attack);

    for ([_]Kind{ test_util.big, .crab }) |kind| {
        var game = gunner(3);
        const start = game.player.pos[0];
        test_wheel.placed(&game, kind, 1, .{.{ 64, 0 }});
        game.mobs.hp[0] = 4000;
        ticks(&game, heavy, 1);
        ticks(&game, .empty, 90);
        const gone = fixed.float_of(game.player.pos[0] - start);
        try t.expect(game.mobs.hp[0] < 4000);
        if (kind == test_util.big) try t.expect(gone < 50) else try t.expect(gone > 80);
    }
}

test "gun: held he stands on it, a load a stage; let go too soon he waits for the first" {
    for (1..4) |level| {
        var game = gunner(@intCast(level));
        const gun = &game.runs.gun;
        ticks(&game, heavy, 120);
        try t.expectEqual(fight_form_pirate_gun.mounts, game.player.move);
        try t.expectEqual(level, gun.stage);
        try t.expect(gun.high > 10);
        const stood = gun.high;
        ticks(&game, .empty, 1);
        try t.expectEqual(fight_form_pirate_gun.bursts, game.player.move);
        try t.expectEqual(0, gun.loads);
        try t.expectApproxEqAbs(stood, gun.high, 4);
        ticks(&game, .empty, 90);
        try t.expectEqual(0, gun.high);
    }
    var game = gunner(3);
    ticks(&game, heavy, 12);
    var spent: usize = 0;
    for (0..60) |_| {
        ticks(&game, .empty, 1);
        spent += @intFromBool(game.player.events.started == fight_form_pirate_gun.bursts);
    }
    try t.expectEqual(1, spent);
    try t.expectEqual(1, game.runs.gun.stage);
}

test "gun: a higher stage reaches farther and throws them out, a big one breaks" {
    var near: [2]u16 = undefined;
    for (&near, [_]usize{ Ride.least + 4, 120 }) |*left, held| {
        var game = gunner(3);
        stands(&game, .crab, .{ 58, 0 });
        ticks(&game, heavy, held);
        ticks(&game, .empty, 30);
        left.* = game.mobs.hp[0];
    }
    try t.expectEqual(4000, near[0]);
    try t.expect(near[1] < 4000);
    var game = gunner(3);
    stands(&game, test_util.big, .{ 30, 0 });
    ticks(&game, heavy, 120);
    ticks(&game, .empty, 4);
    try t.expect(game.mobs.open(0));
}

test "gun: a blow that takes him off the gun sets it off by its stage" {
    var game = gunner(3);
    ticks(&game, heavy, 120);
    const scene = game.make_scene();
    hurt.take(scene, 2, game.player.feet_middle() + fixed.from_px(.{ 20, 0 }));
    try t.expectEqual(.idle, game.player.mode);
    ticks(&game, .empty, 1);
    try t.expectEqual(fight_form_pirate_gun.bursts, game.player.move);
    try t.expectEqual(3, game.runs.gun.stage);
    ticks(&game, .empty, 90);
    try t.expectEqual(0, game.runs.gun.high);
    try t.expect(game.player.mode != .attack);
}

fn marked(game: *const Game, kind: Marks.Kind) usize {
    var n: usize = 0;
    for (&game.runs.gun.marks.list) |*mark| {
        n += @intFromBool(mark.kind == kind and mark.age(game.tick) != null);
    }
    return n;
}

test "gun: a dug in volley mows, tears and ploughs, its heels as far as he slid" {
    var game = gunner(3);
    try chained_to(&game, .light3);
    try until(&game, attack, fight_form_pirate_gun.digs, 5);
    try t.expectEqual(1, marked(&game, .crown));
    try until(&game, .empty, fight_form_pirate_gun.braced, 13);
    try t.expectEqual(1, marked(&game, .turf));
    try until(&game, .empty, fight_form_pirate_gun.braced, 28);
    try t.expectEqual(0, marked(&game, .plough));
    const from = game.player.pos[0];
    try until(&game, .empty, fight_form_pirate_gun.braced, 51);
    try t.expectEqual(1, marked(&game, .plough));
    try t.expectEqual(1, marked(&game, .scar));
    for (&game.runs.gun.marks.list) |*mark| if (mark.live and mark.kind == .plough) {
        const slid = fixed.float_of(from - game.player.pos[0]);
        try t.expect(mark.braced);
        try t.expectApproxEqAbs(slid, mark.far, 1);
    };
}

test "gun: the leap burns the grass it leaves, up and down its fire is under his body" {
    for ([_]@TypeOf(gunner(1).player.dir){ .right, .left, .down, .up }) |dir| {
        var game = gunner(3);
        game.player.dir = dir;
        ticks(&game, heavy, 1);
        ticks(&game, .empty, Leap.shot + 2);
        const along = fight_form_pirate_gun.upright(dir);
        try t.expectEqual(1, marked(&game, .scorch));
        try t.expectEqual(@intFromBool(along), marked(&game, .leap_fire));
        try t.expectEqual(@intFromBool(!along), marked(&game, .blast));
        ticks(&game, .empty, 50);
        try t.expectEqual(1, marked(&game, .furrow));
        try t.expectEqual(6, marked(&game, .burning));
    }
}

test "gun: a respawn leaves nothing of it" {
    var game = gunner(3);
    frail(&game, .crab, .{ 20, 0 });
    ticks(&game, heavy, 120);
    ticks(&game, .empty, 12);
    try t.expect(game.runs.gun.stand != null and game.mobs.alive(0));
    try t.expect(game.runs.gun.tosses.height(0, game.tick) > 0);
    game.runs.gun.reset(test_util.context(&game));
    const gun = &game.runs.gun;
    try t.expect(!gun.awake and gun.loads == 0 and gun.stage == 0);
    try t.expect(gun.stand == null and gun.high == 0);
    for (&gun.tosses.list) |*toss| try t.expect(!toss.live);
    for (&gun.doomed) |*one| try t.expect(!one.live);
    for (&gun.marks.list) |*mark| try t.expect(!mark.live);
    for (&gun.shots.list) |*shot| try t.expect(!shot.live);
}

test "gun: a rock rings once a blow, a shot beside it holds nothing" {
    const spot = fixed.from_px(game_overworld.built.obj_pos[test_util.first_object(.rock)]);
    const beside = spot + fixed.from_px(.{ -12, 12 });
    for ([_]combat.Move{ .light2, .heavy }) |move| {
        var game = gunner(3);
        test_util.feet_at(&game, beside);
        starts(&game, move);
        try t.expectEqual(2, frozen(&game, 120));
    }
    var game = gunner(1);
    test_util.feet_at(&game, spot + fixed.from_px(.{ -30, 18 }));
    game.runs.gun.loads = 1;
    starts(&game, .light4);
    try t.expectEqual(0, frozen(&game, 40));

    // every pot and bush is gone at one blow, a heavier stop stays
    const world = [4]i32{ 0, 0, world_grid.w * layout.tile_px, world_grid.h * layout.tile_px };
    game.juice.hit_stop = 7;
    fight_hit.hit_objects(game.make_scene(), world, .light);
    try t.expect(game.swing.rang[1] != null and game.juice.hit_stop == 7);
    for (game_overworld.built.obj_kind, 0..) |kind, i| {
        try t.expectEqual(kind != .rock, game.progress.gone.isSet(i));
    }
}

test "gun: slowed he stays up on it on the ticks his attack stands" {
    var game = gunner(3);
    ticks(&game, heavy, 60);
    game.statuses.add(.player, .slow, 600, 2);
    var stood: usize = 0;
    for (0..60) |_| {
        ticks(&game, heavy, 1);
        stood += @intFromBool(game.player.lags);
        try t.expect(game.player.hop_lift() > 20);
    }
    try t.expect(stood > 0);
}

test "gun: let go before the first load slides in, what the stamp left goes off too" {
    for (1..4) |loads| {
        var game = gunner(3);
        game.runs.gun.loads = @intCast(loads);
        ticks(&game, heavy, 12);
        try until(&game, .empty, fight_form_pirate_gun.bursts, 0);
        try t.expectEqual(loads, game.runs.gun.stage);
        try t.expectEqual(0, game.runs.gun.loads);
    }
}

test "gun: against a wall a shot breaks on his side of it, on all four sides" {
    for (dirs) |dir| for (1..4) |loads| {
        var game = gunner(3);
        game.player.dir = dir;
        const look = against_wall(&game, 2);
        const feet = fixed.px_float(game.player.feet_middle());
        // behind the wall, in the way of the shot
        stands(&game, .crab, .{ 62, 0 });
        game.runs.gun.loads = @intCast(loads);
        starts(&game, .light4);
        var crowns: usize = 0;
        for (0..70) |_| {
            ticks(&game, .empty, 1);
            for (&game.runs.gun.shots.list) |*shot| {
                const out = (shot.at[0] - feet[0]) * look[0] + (shot.at[1] - feet[1]) * look[1];
                if (shot.live) try t.expect(out < 20);
            }
            crowns = @max(crowns, marked(&game, .crown));
        }
        try t.expectEqual(1, crowns);
        try t.expectEqual(4000, game.mobs.hp[0]);
        for (&game.runs.gun.marks.list) |*mark| {
            if (mark.live and mark.kind == .turf) try t.expect(mark.life <= 4);
        }
    };
}

// the middle of a tile the high tide closes, open sand all round it
fn open_shore() @Vector(2, i32) {
    const grids = game_overworld.grids;
    const w = world_grid.w;
    for (w..grids.high.len - w) |i| {
        for ([_]usize{ i, i - 1, i + 1, i - w, i + w }) |at| {
            if (grids.solid.isSet(at) or grids.shallow.isSet(at)) break;
            if (@abs(@as(i32, grids.high[at]) - 80) > 4) break;
        } else return Mobs.tile_mid(.{ @intCast(i % w), @intCast(i / w) });
    }
    unreachable;
}

const Off = enum { ledge, tongs, flood };

test "gun: a ledge, the tongs, the flood take him off it, nothing goes off" {
    for (std.enums.values(Off)) |how| {
        var game = gunner(3);
        const player = &game.player;
        if (how == .flood) {
            game.counters.set_tide(0.5);
            test_util.feet_at(&game, open_shore());
        }
        ticks(&game, heavy, 120);
        try t.expectEqual(fight_form_pirate_gun.mounts, player.move);
        // the hook wounds as it takes him, a blow may land as he steps off
        if (how != .flood) hurt.take(game.make_scene(), 2, player.feet_middle());
        switch (how) {
            .ledge => player.start_hop(player.pos[1] + 40 * fixed.one),
            .tongs => {
                player.set_mode(.idle);
                player.grip = .{};
            },
            .flood => game.counters.set_tide(0),
        }
        var high = game.runs.gun.high;
        for (0..200) |tick| {
            ticks(&game, .empty, 1);
            if (tick == 60) player.grip = null;
            try t.expect(player.mode != .attack);
            try t.expectEqual(0, game.runs.gun.loads);
            // he comes down, he does not drop; the tongs hold him where they are
            if (how != .tongs) try t.expect(@abs(high - player.hop_lift()) < 4);
            high = player.hop_lift();
        }
        try t.expectEqual(0, high);
        try t.expectEqual(0, marked(&game, .burst));
    }
}

test "gun: a light pressed up there does not shoot in place of the burst" {
    var game = gunner(3);
    ticks(&game, heavy, 120);
    ticks(&game, heavy.unionWith(attack), 2);
    hurt.take(game.make_scene(), 2, game.player.feet_middle() + fixed.from_px(.{ 20, 0 }));
    ticks(&game, .empty, 1);
    try t.expectEqual(fight_form_pirate_gun.bursts, game.player.move);
    try t.expectEqual(1, marked(&game, .burst));
    try t.expectEqual(0, game.runs.gun.loads);
}

test "gun: a dash off it leaves what the stamp had put in, no more" {
    for (0..3) |stamped| {
        var game = gunner(3);
        game.runs.gun.loads = @intCast(stamped);
        ticks(&game, heavy, 120);
        try t.expectEqual(3, game.runs.gun.loads);
        ticks(&game, test_util.press(.roll), 1);
        try t.expectEqual(.roll, game.player.mode);
        try t.expectEqual(stamped, game.runs.gun.loads);
        ticks(&game, .empty, 60);
        try t.expectEqual(0, marked(&game, .burst));
        try t.expectEqual(stamped, game.runs.gun.loads);
    }
}

test "gun: each stage of the burst carries him the same six px back" {
    for (1..4) |stage| {
        var game = gunner(3);
        game.runs.gun.stage = @intCast(stage);
        starts(&game, fight_form_pirate_gun.bursts);
        const from = game.player.pos[0];
        ticks(&game, .empty, 60);
        try t.expectApproxEqAbs(6, fixed.float_of(from - game.player.pos[0]), 0.1);
    }
}

test "gun: heavy takes over from the top of the kick, a light waits for the skid's end" {
    for (1..4) |level| for ([_]Actions{ heavy, attack }) |key| {
        var game = gunner(@intCast(level));
        game.runs.gun.loads = 1;
        starts(&game, .light4);
        const spec = game.player.spec();
        const begins = if (key.contains(.heavy)) spec.cancel_from else spec.chain_from;
        var high: f32 = 0;
        // pressed as the ball leaves, it waits
        for (0..200) |tick| {
            ticks(&game, if (tick == 1) key else .empty, 1);
            const rose = game.runs.gun.high - high;
            try t.expect(rose > -8);
            high += rose;
            if (game.player.move != .light4) break;
            try t.expect(game.player.mode_ticks <= begins);
            if (key.contains(.heavy)) try t.expect(game.player.mode_ticks < begins);
        } else return error.NeverCame;
        const next: combat.Move = if (key.contains(.heavy)) .heavy else .light1;
        try t.expectEqual(next, game.player.move);
        try t.expectEqual(0, game.player.mode_ticks);
    };
    var game = gunner(3);
    game.runs.gun.loads = 1;
    starts(&game, .light4);
    ticks(&game, heavy, 90);
    // held on it is the ride, as ever
    try t.expectEqual(fight_form_pirate_gun.mounts, game.player.move);
}

test "gun: whom the butt or the burst fells flies, and breaks where it lands" {
    for ([_]combat.Move{ .heavy, fight_form_pirate_gun.bursts }) |move| {
        var game = gunner(3);
        frail(&game, .crab, .{ 40, 0 });
        game.runs.gun.stage = 3;
        const from = game.mobs.pos[0];
        starts(&game, move);
        var highest: f32 = 0;
        var before: f32 = 0;
        for (0..120) |_| {
            before = game.runs.gun.tosses.height(0, game.tick);
            highest = @max(highest, before);
            ticks(&game, .empty, 1);
            if (!game.mobs.alive(0)) break;
        } else return error.NeverCame;
        try t.expect(highest > 15 and before < 4);
        try t.expect(fixed.len(game.mobs.pos[0] - from) > 20 * fixed.one);
    }
    // more of them than it can keep in mind: the rest break as they are struck
    var game = gunner(3);
    for (0..9) |i| {
        const one = game.runs.gun.doom_for(@intCast(i));
        try t.expectEqual(i < 8, one != null);
        if (one) |doomed| doomed.* = .{ .live = true, .mob = @intCast(i) };
    }
    try t.expectEqual(3, game.runs.gun.doom_for(3).?.mob);
}

test "gun: a level lost takes the loads it has no room for" {
    var game = gunner(1);
    game.runs.gun.loads = 3;
    ticks(&game, attack, 1);
    try t.expectEqual(combat.Move.light4, game.player.move);
    ticks(&game, .empty, 2);
    try t.expectEqual(0, game.runs.gun.loads);
}

test "gun: a big foe stops a ball and a shard, the chain goes on" {
    for (1..4) |loads| {
        var game = gunner(3);
        test_wheel.placed(&game, test_util.big, 1, .{.{ 60, 0 }});
        const gun = &game.runs.gun;
        gun.loads = @intCast(loads);
        starts(&game, .light4);
        const feet = fixed.px_float(game.player.feet_middle())[0];
        var farthest: f32 = 0;
        for (0..12) |_| {
            ticks(&game, .empty, 1);
            for (&gun.shots.list) |*shot| {
                const ahead = shot.drift == 0 and shot.live;
                if (ahead) farthest = @max(farthest, shot.at[0] - feet);
            }
        }
        const goes_on = loads == 2;
        try t.expect(game.mobs.hp[0] < 10_000);
        try t.expectEqual(goes_on, farthest > 62);
    }
}

test "gun: another hat: what flies flies on, then it sleeps" {
    var game = gunner(3);
    frail(&game, .crab, .{ 24, 0 });
    const gun = &game.runs.gun;
    gun.stage = 3;
    gun.loads = 1;
    starts(&game, fight_form_pirate_gun.bursts);
    ticks(&game, .empty, 14);
    gun.shots.fire(.chain, .{
        .at = fixed.px_float(game.player.feet_middle()),
        .up = 5,
        .way = .{ -1, 0 },
        .gain = 2,
        .braced = false,
        .seed = 0,
    });
    try t.expect(game.mobs.alive(0) and gun.tosses.height(0, game.tick) > 0);
    game.player.set_mode(.idle);
    game.player.hats.set = .tricorn;
    ticks(&game, .empty, 2);
    try t.expect(gun.awake and gun.loads == 0);
    ticks(&game, .empty, 60);
    try t.expect(!game.mobs.alive(0));
    ticks(&game, .empty, 400);
    try t.expect(!gun.awake);
}

test "gun: one that dies in the air is let go" {
    var game = gunner(3);
    frail(&game, .crab, .{ 24, 0 });
    game.runs.gun.stage = 3;
    starts(&game, fight_form_pirate_gun.bursts);
    ticks(&game, .empty, 16);
    try t.expect(game.mobs.alive(0) and game.runs.gun.tosses.height(0, game.tick) > 0);
    fight_hit.mob_blow(game.make_scene(), 0, 40, game.mobs.middle(0), 0);
    try t.expect(!game.mobs.alive(0));
    ticks(&game, .empty, 60);
    try t.expectEqual(0, game.runs.gun.tosses.height(0, game.tick));
    for (&game.runs.gun.doomed) |*one| try t.expect(!one.live);
}

test "gun: whatever leaves the mouth, his hands hold it, on every side and level" {
    for (dirs) |dir| for (1..4) |level| {
        const lights = [_]combat.Move{ .light1, .light4, fight_form_pirate_gun.braced };
        for (lights ++ [_]combat.Move{.heavy}) |move| {
            var game = gunner(@intCast(level));
            const player = &game.player;
            player.dir = dir;
            starts(&game, move);
            for (0..64) |tick| {
                player.mode_ticks = @intCast(tick);
                const shot = fight_form_pirate_gun.shot_at(player.gain, player.mode_ticks);
                const shoots = switch (fight_form_pirate_gun.deeds.get(move)) {
                    .shove => tick == fight_form_pirate_gun.shoves_at,
                    .leap => tick == Leap.shot and !fight_form_pirate_gun.upright(dir),
                    .volley, .braced => shot != null,
                    .none, .turn, .stamp, .digs, .ride, .burst => false,
                };
                if (shoots) try t.expect(InHands.of(player, &game.runs.gun, game.tick) != null);
            }
        }
    };
}

const Root = struct { game: *Game };
const keys = [_]Action{ .attack, .attack, .attack, .heavy, .heavy, .roll };
const sticks = [_]Action{ .left, .right, .up, .down };

// any keys, a few ticks each
fn mashed(random: std.Random, held: *Actions) Actions {
    if (random.uintLessThan(u8, 14) != 0) return held.*;
    held.* = .empty;
    const key = random.uintLessThan(usize, 2 * keys.len);
    if (key < keys.len) held.insert(keys[key]);
    const way = random.uintLessThan(usize, 2 * sticks.len);
    if (way < sticks.len) held.insert(sticks[way]);
    return held.*;
}

test "gun: any keys, any foes: his loads fit, he comes down; restored halfway it runs on the same" {
    var buf: [dump.size(Root)]u8 = undefined;
    for ([_]Kind{ .crab, test_util.big, .grazer }) |kind| for (0..6) |seed| {
        var random = std.Random.DefaultPrng.init(seed);
        var held: Actions = .empty;
        var game = gunner(@intCast(1 + seed % 3));
        const at = [4][2]i32{ .{ 30, 0 }, .{ 50, 6 }, .{ -30, 0 }, .{ 80, -6 } };
        test_wheel.placed(&game, kind, 4, at);
        for (0..4) |i| {
            game.mobs.timer[i] = 5;
            if (i % 2 == 0) game.mobs.shield[i].heat();
        }
        var restored = Game.init_plain();
        var high: f32 = 0;
        for (0..500) |tick| {
            if (tick == 250) {
                var writer: std.Io.Writer = .fixed(&buf);
                try dump.write(&writer, Root{ .game = &game });
                _ = try dump.read(writer.buffered(), Root{ .game = &restored });
            }
            game.vitals.health = @max(game.vitals.health, 80);
            restored.vitals.health = game.vitals.health;
            const pressed = mashed(random.random(), &held);
            ticks(&game, pressed, 1);
            const gun = &game.runs.gun;
            try t.expect(gun.loads <= seed % 3 + 1 and gun.high >= 0);
            const falls = game.player.mode != .attack and game.player.ledge_hop == null;
            try t.expect(gun.high <= high or !falls);
            high = gun.high;
            if (tick < 250) continue;
            ticks(&restored, pressed, 1);
            try t.expect(std.meta.eql(game.runs.gun, restored.runs.gun));
            try t.expectEqual(game.player.pos, restored.player.pos);
        }
    };
}
