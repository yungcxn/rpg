//! Well Chain: the cast's hook, the reel, the leap, the slam
// kb/design/weapons.txt Well Chain moves

const std = @import("std");
const combat = @import("../../fight/combat.zig");
const wellchain = @import("../../fight/weapons/wellchain.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Game = @import("../../Game.zig");
const fight_hits = @import("../fight/hits.zig");
const carry = @import("../fight/carry.zig");
const Dummy = @import("../../entities/Dummy.zig");
const particles = @import("../fx/particles.zig");

const Wellchain = @This();

// what a hooked thing does: a small one is reeled to the feet, a big one draws the player in

// px a reeled mob stops short of the feet, a leap short of what it leaps to (past half
// their bodies), and the ticks a reeled one stays staggered at the feet
const reel_gap = 6;
const leap_gap = 10;
const reeled_stagger = 24;
// px a tick the leap carries the body at most (under half a tile: never past a wall)
const leap_step = 5;

// the line's first thing, px out from the feet's front edge where the hook meets it
target: ?fight_hits.Target = null,
stop: f32 = 0,
// the hook took hold: the reel or the leap runs on it
set: bool = false,
// Wrecking ball (the chain's level 3 perk, kb/design/weapons.txt class perks): the mobs the swung
// catch has struck this round, and the ticks the flung one still flies
struck: Mobs.Set = .empty,
flight: u8 = 0,

/// the cast's line out to where the hook flies this tick, stopped at the first thing on it;
/// every other blow keeps its box
pub fn blade(game: *Game, box: ?[4]f32) ?[4]f32 {
    const p = &game.player;
    const line = box orelse return null;
    if (p.fighter() != .wellchain or p.move != .heavy) return line;
    const s = p.spec();
    if (p.mode_ticks == s.windup) aim(game, line);
    const flown: f32 = @floatFromInt((p.mode_ticks - s.windup + 1) * wellchain.cast_speed);
    var short = s;
    short.reach = @min(flown, game.well.stop);
    return p.reach_box(short);
}

// the nearest mob, the dummy, a pot or a rock the whole line meets; bushes it cuts through
fn aim(game: *Game, line: [4]f32) void {
    const w = &game.well;
    w.* = .{ .stop = game.player.spec().reach };
    for (0..game.mobs.n) |i| {
        const body = game.mobs.body_of(i);
        if (!game.mobs.alive(i) or !engine.vecmath.overlaps(line, body)) continue;
        nearer(game, .{ .mob = @intCast(i) }, body, 1);
    }
    const dummy = Dummy.body(overworld.baked.dummy);
    if (engine.vecmath.overlaps(line, dummy)) nearer(game, .dummy, dummy, 1);
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |at, kind, i| {
        if (kind == .bush or game.progress.gone.isSet(i)) continue;
        const box = fight_hits.object_box(at);
        if (engine.vecmath.overlaps(line, box)) nearer(game, .{ .object = @intCast(i) }, box, -1);
    }
}

// `thing` when its near edge is closer along the facing than the stop so far; `into` px past the
// edge (a mob is struck, an object only touched so the blade never breaks it)
fn nearer(game: *Game, thing: fight_hits.Target, box: [4]f32, into: f32) void {
    const px = out_to(game, box) + into;
    if (px >= game.well.stop) return;
    game.well.target = thing;
    game.well.stop = @max(1, px);
}

/// px from the feet's front edge along the facing to the near edge of `box`
pub fn out_to(game: *const Game, box: [4]f32) f32 {
    const f = game.player.feet();
    return switch (game.player.dir) {
        .right => box[0] - (f[0] + f[2]),
        .left => f[0] - (box[0] + box[2]),
        .down => box[1] - (f[1] + f[3]),
        .up => f[1] - (box[1] + box[3]),
    };
}

/// after the blade's hits: the hook takes hold where it reached, the reel draws its catch
/// in, the leap carries the player, the slam lands
pub fn step(game: *Game, box: ?[4]f32) void {
    const p = &game.player;
    if (game.well.flight > 0) return fly(game);
    if (p.fighter() != .wellchain or p.mode != .attack) {
        game.well = .{};
        return;
    }
    switch (p.move) {
        .heavy => if (box != null) take_hold(game),
        .reel => reel(game),
        .leap => leap(game),
        .heavy2 => if (swinging(game)) |i| swing_round(game, i) else {
            game.well = .{};
        },
        .charged => if (box) |b| if (!game.blade_was_out) slam(game, b),
        else => game.well = .{},
    }
}

// px from the feet the catch swings round at, px a tick it is flung, the ticks it flies and
// the hp each mob it strikes takes (the round's own)
const swing_px = 26;
const fling_px = 4.5;
const fling_ticks = 24;
const fling_stagger = 40;
const most_step = 7;
const swing_steps = 4;

/// Wrecking ball: the reeled catch the round carries, when the perk is owned
fn swinging(game: *const Game) ?u8 {
    if (!game.well.set or !game.skilltree.has_class_art(.wellchain)) return null;
    const hold = game.well.target orelse return null;
    const i = switch (hold) {
        .mob => |i| i,
        else => return null,
    };
    return if (game.mobs.alive(i)) i else null;
}

// the round carries the catch once round the feet from the facing, striking each mob it
// meets; at the end of its swing it lets the catch fly along the facing
fn swing_round(game: *Game, i: u8) void {
    const p = &game.player;
    const s = p.spec();
    const ticks = p.mode_ticks;
    game.swing.mobs.set(i);
    const ahead = p.dir.ahead();
    const start = std.math.atan2(ahead[1], ahead[0]);
    const share: f32 = if (ticks < s.windup) 0 else @as(f32, @floatFromInt(ticks - s.windup + 1)) /
        @as(f32, @floatFromInt(s.active));
    const turn = start + std.math.tau * @min(share, 1);
    const feet = p.feet_middle();
    const to = @Vector(2, f32){ feet[0] + @cos(turn) * swing_px, feet[1] + @sin(turn) * swing_px };
    const r = &game.mobs;
    r.reel_to(i, to, most_step, swing_steps, reeled_stagger, &game.solid);
    strike_near(game, i, s.damage);
    const mid = r.middle(i);
    if (ticks + 1 != s.windup + s.active) return;
    r.aim[i] = .{ ahead[0] * fling_px, ahead[1] * fling_px };
    r.timer[i] = fling_stagger;
    game.well.flight = fling_ticks;
    game_sound.play_at(game, .throw, mid[0]);
}

// the flung catch flies on its stagger push, striking what it meets
fn fly(game: *Game) void {
    const w = &game.well;
    w.flight -= 1;
    const hold = w.target orelse return;
    const i = switch (hold) {
        .mob => |i| i,
        else => return,
    };
    if (game.mobs.alive(i)) strike_near(game, i, combat.spec(.wellchain, .heavy2).damage);
    if (w.flight == 0) w.* = .{};
}

// every other awake mob the catch's body meets takes a mob blow, once a swing
fn strike_near(game: *Game, i: u8, harm: u16) void {
    const r = &game.mobs;
    const body = r.body_of(i);
    for (0..r.n) |j| {
        if (j == i or game.well.struck.isSet(j) or !r.alive(j)) continue;
        if (!engine.vecmath.overlaps(body, r.body_of(j))) continue;
        game.well.struck.set(j);
        fight_hits.mob_blow(game, j, harm, r.middle(i), fight_hits.crack_sparks);
        game_sound.play_at(game, .mob_clash, r.middle(j)[0]);
    }
}

fn take_hold(game: *Game) void {
    const p = &game.player;
    const w = &game.well;
    const s = p.spec();
    const flown: f32 = @floatFromInt((p.mode_ticks - s.windup + 1) * wellchain.cast_speed);
    if (w.set or flown < w.stop) return;
    const hold = w.target orelse return;
    const into: combat.Move = switch (hold) {
        .mob => |i| into: {
            const struck = game.swing.mobs.isSet(i);
            if (!struck or !game.mobs.alive(i)) return;
            break :into switch (game.mobs.row(i).heft) {
                .small => .reel,
                .big => .leap,
            };
        },
        .dummy => if (game.swing.landed) .leap else return,
        .object => |i| if (overworld.baked.obj_kind[i] == .rock) .leap else into: {
            if (!fling_pot(game, i)) return;
            break :into .reel;
        },
    };
    w.set = true;
    p.follow(into);
    game.swing = .{};
    game_sound.play_at(game, .wellchain_hook, hold.middle(game)[0]);
    const feet_x = game.player.feet_middle()[0];
    game_sound.play_at(game, if (into == .reel) .wellchain_reel else .wellchain_leap, feet_x);
}

// the hooked pot flies off its tile to break at the feet over the reel
fn fling_pot(game: *Game, i: u16) bool {
    if (game.carry.shot != null) return false;
    const at = (fight_hits.Target{ .object = i }).middle(game);
    carry.remove_object(game, i);
    const to = game.player.feet_middle();
    const ticks: f32 = @floatFromInt(combat.spec(.wellchain, .reel).active);
    const z = carry.release_height;
    game.carry.shot = .{
        .obj = i,
        .pos = at,
        .vel = .{ (to[0] - at[0]) / ticks, (to[1] - at[1]) / ticks },
        .z = z,
        .vz = (carry.throw_gravity * ticks * (ticks - 1) / 2 - z) / ticks,
    };
    return true;
}

// the middle of what the hook holds
// over the reel's active part the hooked mob comes in to a step past the feet
fn reel(game: *Game) void {
    const p = &game.player;
    const s = p.spec();
    const hold = game.well.target orelse return;
    const i = switch (hold) {
        .mob => |i| i,
        else => return,
    };
    if (!game.mobs.alive(i) or !s.out(p.mode_ticks)) return;
    const feet = p.feet_middle();
    const left = out_to(game, game.mobs.body_of(i)) - reel_gap;
    const ticks_left: f32 = @floatFromInt(s.windup + s.active - p.mode_ticks);
    if (left <= 0) return;
    game.mobs.reel(i, feet, left / ticks_left, reeled_stagger, &game.solid);
}

// over the leap's wind up the body rides the chain to just short of what it hooked
fn leap(game: *Game) void {
    const p = &game.player;
    const s = p.spec();
    if (p.mode_ticks >= s.windup) return;
    const hold = game.well.target orelse return;
    const box = switch (hold) {
        .mob => |i| if (game.mobs.alive(i)) game.mobs.body_of(i) else return,
        .dummy => Dummy.body(overworld.baked.dummy),
        .object => |i| fight_hits.object_box(overworld.baked.obj_pos[i]),
    };
    const left = out_to(game, box) - leap_gap;
    if (left <= 0) return;
    const ticks_left: f32 = @floatFromInt(s.windup - p.mode_ticks);
    const px = @min(left / ticks_left, leap_step);
    const dir = p.dir.ahead();
    p.move_by(.{ dir[0] * px, dir[1] * px }, &game.solid);
}

/// where the game holds the hook, past the move's own frames: the cast's line tip as it flies,
/// the reeled catch, the big thing the leap rides to, the slam's ring; null: the frame's own
pub fn head(game: *const Game) ?@Vector(2, f32) {
    const p = &game.player;
    if (p.fighter() != .wellchain or p.mode != .attack) return null;
    const s = p.spec();
    const ticks = p.mode_ticks;
    return switch (p.move) {
        .heavy => if (s.out(ticks)) line_tip(game) else null,
        .reel => if (game.well.target) |hold| caught_at(game, hold) else null,
        .leap => leap: {
            if (ticks >= s.windup + s.active) break :leap null;
            const hold = game.well.target orelse break :leap null;
            break :leap hold.middle(game);
        },
        .charged => if (ticks >= s.windup) engine.vecmath.middle(p.reach_box(s)) else null,
        .heavy2 => if (swinging(game)) |i| game.mobs.middle(i) else null,
        else => null,
    };
}

// the far end of the cast's line this tick, across its middle
fn line_tip(game: *const Game) @Vector(2, f32) {
    const p = &game.player;
    const s = p.spec();
    const flown: f32 = @floatFromInt((p.mode_ticks - s.windup + 1) * wellchain.cast_speed);
    var short = s;
    short.reach = @min(flown, game.well.stop);
    const b = p.reach_box(short);
    const mid = engine.vecmath.middle(b);
    return switch (p.dir) {
        .right => .{ b[0] + b[2], mid[1] },
        .left => .{ b[0], mid[1] },
        .down => .{ mid[0], b[1] + b[3] },
        .up => .{ mid[0], b[1] },
    };
}

// the reeled catch: a mob where it is dragged, a pot in its flight
fn caught_at(game: *const Game, hold: fight_hits.Target) @Vector(2, f32) {
    return switch (hold) {
        .object => {
            const shot = game.carry.shot orelse return game.player.feet_middle();
            return .{ shot.pos[0], shot.pos[1] - shot.z };
        },
        else => hold.middle(game),
    };
}

// the claw bites the ground past the blow's middle and below it (measured on the drawn hook);
// the dust wave's motes and their speed out, px a tick
const slam_bite_ahead = 2;
const slam_bite_drop = 3;
const slam_motes = 24;
const slam_wave_speed = 2.6;

// the hook lands far ahead: a dust wave rolls out flat round its bite, clods, a jolt
fn slam(game: *Game, box: [4]f32) void {
    const ahead = game.player.dir.ahead();
    const middle = engine.vecmath.middle(box);
    const at = @Vector(2, f32){
        middle[0] + ahead[0] * slam_bite_ahead,
        middle[1] + ahead[1] * slam_bite_ahead + slam_bite_drop,
    };
    particles.kick_up_ground(game, at, 0, std.math.pi * 2, 10);
    particles.dust_wave(game, at, slam_motes, slam_wave_speed);
    game.parts.burst(.clod, at, 1, 8, 1.6, 1.4);
    game_sound.play_at(game, .wellchain_slam_land, at[0]);
    game.shake = @max(game.shake, Game.leap_shake_charged);
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const Player = @import("../../Player.zig");
const engine = @import("engine");
const mob_types = @import("../../entities/mobs/types.zig");
const objects = @import("../../entities/objects.zig");
const game_sound = @import("../audio/sound.zig");

fn wellchain_game(kind: mob_types.Kind, dx: f32) Game {
    var g = Game.init_plain();
    g.mobs.kind[0] = kind;
    _ = test_util.mob_target(&g, dx);
    g.player.weapon = .wellchain;
    return g;
}

fn hold_heavy(g: *Game) void {
    g.step(test_util.press(.heavy));
}

fn run(g: *Game, ticks: usize) void {
    for (0..ticks) |_| g.step(.empty);
}

test "wellchain: the cast reels a small mob in to the feet, staggered" {
    var g = wellchain_game(.grazer, 44);
    const before = g.mobs.middle(0)[0] - g.player.feet_middle()[0];
    hold_heavy(&g);
    var reeled = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.player.move == .reel) reeled = true;
    }
    const after = g.mobs.middle(0)[0] - g.player.feet_middle()[0];
    try t.expect(reeled);
    try t.expect(after < before - 16);
}

test "wellchain: the cast draws the player to a big mob, which stays put" {
    var g = wellchain_game(.banger, 44);
    const home = g.mobs.middle(0);
    const from = g.player.feet_middle()[0];
    hold_heavy(&g);
    var leapt = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.player.move == .leap) leapt = true;
    }
    try t.expect(leapt);
    try t.expect(g.player.feet_middle()[0] > from + 16);
    try t.expectApproxEqAbs(home[1], g.mobs.middle(0)[1], 4);
}

test "wellchain: a cast that meets nothing takes no hold" {
    var g = wellchain_game(.grazer, 200);
    hold_heavy(&g);
    for (0..60) |_| {
        g.step(.empty);
        try t.expect(g.player.move != .reel and g.player.move != .leap);
    }
}

test "wellchain: lights in a row quicken, a pause drops the momentum" {
    var g = wellchain_game(.grazer, 200);
    g.step(test_util.press(.attack));
    try t.expectEqual(@as(u2, 0), g.player.niche.momentum);
    var steps: [3]u2 = undefined;
    for (&steps) |*m| {
        const at = g.player.move;
        for (0..60) |k| {
            g.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
            if (g.player.move != at) break;
        }
        m.* = g.player.niche.momentum;
    }
    try t.expectEqualSlices(u2, &.{ 1, 2, 3 }, &steps);
    try t.expect(g.player.spec().windup < combat.spec(.wellchain, g.player.move).windup);
    run(&g, 90);
    g.step(test_util.press(.attack));
    g.step(.empty);
    try t.expectEqual(@as(u2, 0), g.player.niche.momentum);
}

test "wellchain: the whirl hits all around the feet, behind too" {
    var g = wellchain_game(.grazer, -14);
    g.player.dir = .right;
    g.player.move = .whirl;
    g.player.mode = .attack;
    g.player.mode_ticks = combat.spec(.wellchain, .whirl).windup;
    const box = g.player.sword_box().?;
    try t.expect(engine.vecmath.overlaps(box, g.mobs.body_of(0)));
}

test "wellchain: the slam lands far ahead, not at the feet" {
    var g = wellchain_game(.grazer, 14);
    g.player.move = .charged;
    g.player.mode = .attack;
    g.player.mode_ticks = combat.spec(.wellchain, .charged).windup;
    const box = g.player.sword_box().?;
    try t.expect(!engine.vecmath.overlaps(box, g.mobs.body_of(0)));
    try t.expect(box[0] > g.player.feet()[0] + 20);
}

test "wellchain: the slam's dust wave rings the claw's bite, not the blow's middle" {
    var g = wellchain_game(.grazer, 60);
    g.parts.n = 0;
    g.player.move = .charged;
    g.player.mode = .attack;
    g.player.mode_ticks = combat.spec(.wellchain, .charged).windup;
    const middle = engine.vecmath.middle(g.player.sword_box().?);
    step(&g, g.player.sword_box());
    var sum = @Vector(2, f32){ 0, 0 };
    var motes: f32 = 0;
    for (0..g.parts.n) |i| if (g.parts.kind[i] == .dust) {
        sum += g.parts.ground(i);
        motes += 1;
    };
    try t.expect(motes >= slam_motes);
    const ahead = g.player.dir.ahead();
    const bite = middle + @Vector(2, f32){
        ahead[0] * slam_bite_ahead,
        ahead[1] * slam_bite_ahead + slam_bite_drop,
    };
    const centre = sum / @as(@Vector(2, f32), @splat(motes));
    try t.expectApproxEqAbs(bite[0], centre[0], 0.5);
    try t.expectApproxEqAbs(bite[1], centre[1], 0.5);
}

fn below(g: *Game, kind: objects.Object, tiles: f32) @Vector(2, f32) {
    g.mobs.n = 0;
    g.player.weapon = .wellchain;
    const i = test_util.first_object(kind);
    const p = overworld.baked.obj_pos[i];
    g.player.place(.{ p[0], p[1] + engine.layout.tile_px * (1 + tiles) - Player.box_y });
    g.player.dir = .up;
    return p;
}

test "wellchain: a hooked pot flies off its tile and breaks at the feet" {
    var g = Game.init_plain();
    const p = below(&g, .pot, 2);
    hold_heavy(&g);
    var flew = false;
    var broke = false;
    for (0..60) |_| {
        g.step(.empty);
        if (g.carry.shot != null) flew = true;
        if (g.sounds.contains(.shatter)) broke = true;
    }
    try t.expect(flew and broke and !g.solid[overworld.tile_index(p)]);
}

test "wellchain: a hooked rock draws the player to it" {
    var g = Game.init_plain();
    _ = below(&g, .rock, 2);
    const from = g.player.feet_middle()[1];
    hold_heavy(&g);
    run(&g, 60);
    try t.expect(g.player.feet_middle()[1] < from - 16);
}

test "wellchain: light held after the third whirls on, the stick walks it, stamina ends it" {
    var g = wellchain_game(.grazer, 200);
    var k: usize = 0;
    while (g.player.move != .light2) : (k += 1) {
        g.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        try t.expect(k < 120);
    }
    while (g.player.mode_ticks <= g.player.spec().windup) g.step(.empty);
    while (g.player.move != .whirl) : (k += 1) {
        g.step(test_util.press(.attack));
        try t.expect(k < 240);
    }
    var walk = test_util.press(.attack);
    walk.insert(.right);
    const from = g.player.feet_middle()[0];
    for (0..30) |_| g.step(walk);
    try t.expect(g.player.move == .whirl and g.player.feet_middle()[0] > from + 8);
    for (0..600) |_| g.step(walk);
    try t.expect(g.player.mode != .attack or g.player.move != .whirl);
}

test "wellchain: the hook the game holds flies out along the line, then rides the catch in" {
    var g = wellchain_game(.grazer, 44);
    try t.expectEqual(@as(?@Vector(2, f32), null), head(&g));
    hold_heavy(&g);
    var last: f32 = g.player.feet_middle()[0];
    var flew = false;
    while (g.player.move == .heavy) {
        if (head(&g)) |tip| {
            try t.expect(tip[0] >= last);
            last = tip[0];
            flew = true;
        }
        g.step(.empty);
    }
    try t.expect(flew and g.player.move == .reel);
    try t.expectApproxEqAbs(g.mobs.middle(0)[0], head(&g).?[0], 0.01);
}

test "wellchain: its own sounds: the lash and its clank, the hook taking hold, the slam landing" {
    var g = wellchain_game(.grazer, 30);
    g.mobs.hp[0] = 1000;
    g.step(test_util.press(.attack));
    try t.expect(g.sounds.contains(.wellchain_lash));
    var heard = false;
    for (0..40) |_| {
        g.step(.empty);
        heard = heard or g.sounds.contains(.wellchain_hit);
    }
    try t.expect(heard);
    run(&g, 60);
    hold_heavy(&g);
    var hooked = false;
    var reeled = false;
    for (0..40) |_| {
        g.step(.empty);
        hooked = hooked or g.sounds.contains(.wellchain_hook);
        reeled = reeled or g.sounds.contains(.wellchain_reel);
    }
    try t.expect(hooked and reeled);
    g.player.move = .charged;
    g.player.mode = .attack;
    g.player.mode_ticks = combat.spec(.wellchain, .charged).windup;
    g.blade_was_out = false;
    step(&g, g.player.sword_box());
    try t.expect(g.sounds.contains(.wellchain_slam_land));
}

test "wellchain: a catch knocked blind stays blind on the reel, a standing one staggers" {
    var g = wellchain_game(.grazer, 44);
    const feet = g.player.feet_middle();
    g.mobs.reel(0, feet, 2, reeled_stagger, &g.solid);
    try t.expectEqual(mob_types.State.stagger, g.mobs.state[0]);
    g.mobs.state[0] = .blind;
    g.mobs.reel(0, feet, 2, reeled_stagger, &g.solid);
    try t.expectEqual(mob_types.State.blind, g.mobs.state[0]);
}

// a reeled grazer, then the heavy pressed in the reel: the round
fn reel_then_round(g: *Game) !void {
    hold_heavy(g);
    for (0..60) |_| if (g.player.move != .reel) g.step(.empty);
    try t.expectEqual(combat.Move.reel, g.player.move);
    g.step(test_util.press(.heavy));
    for (0..30) |_| if (g.player.move != .heavy2) g.step(.empty);
    try t.expectEqual(combat.Move.heavy2, g.player.move);
}

fn second_mob_above(g: *Game) void {
    const r = &g.mobs;
    r.n = 2;
    r.kind[1] = .crab;
    r.state[1] = .recover;
    r.timer[1] = 60_000;
    r.hp[1] = 2000;
    const feet = g.player.feet_middle();
    const m = r.middle(1);
    r.pos[1] = .{ r.pos[1][0] + feet[0] - m[0], r.pos[1][1] + feet[1] - swing_px - m[1] };
}

test "wrecking ball: the round swings the reeled catch into a mob, then flings it" {
    var g = wellchain_game(.grazer, 44);
    g.mobs.hp[0] = 2000;
    g.skilltree.set_blade_level(.wellchain, 3);
    try reel_then_round(&g);
    second_mob_above(&g);
    var clashed = false;
    var angles: u32 = 0;
    var last = g.mobs.middle(0);
    const round = combat.spec(.wellchain, .heavy2);
    var released: ?f32 = null;
    for (0..60) |_| {
        if (g.player.move != .heavy2 or g.player.mode != .attack) break;
        if (g.player.mode_ticks == round.windup + round.active) {
            released = g.mobs.middle(0)[0] - g.player.feet_middle()[0];
        }
        g.step(.empty);
        clashed = clashed or g.sounds.contains(.mob_clash);
        const now = g.mobs.middle(0);
        if (@abs(now[0] - last[0]) + @abs(now[1] - last[1]) > 4) angles += 1;
        last = now;
    }
    try t.expect(clashed and g.well.struck.isSet(1));
    try t.expect(angles >= 4);
    run(&g, 20);
    try t.expect(g.mobs.middle(0)[0] - g.player.feet_middle()[0] > released.? + 8);
}

test "wrecking ball: without the perk the round leaves the catch where the reel put it" {
    var g = wellchain_game(.grazer, 44);
    g.mobs.hp[0] = 2000;
    try reel_then_round(&g);
    const at = g.mobs.middle(0);
    run(&g, 20);
    const now = g.mobs.middle(0);
    try t.expect(@abs(now[1] - at[1]) < 6);
}

test "wellchain: a heavy pressed as the hook bites swings the round after the reel" {
    var g = wellchain_game(.grazer, 44);
    g.mobs.hp[0] = 2000;
    hold_heavy(&g);
    for (0..60) |_| if (g.player.move != .reel) g.step(.empty);
    g.step(test_util.press(.heavy));
    var rounded = false;
    for (0..40) |_| {
        g.step(.empty);
        rounded = rounded or g.player.move == .heavy2;
    }
    try t.expect(rounded);
}
