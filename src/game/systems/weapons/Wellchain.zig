//! Well Chain: the cast's hook, the reel, the leap, the slam
// kb/design/weapons.txt Well Chain moves

const std = @import("std");
const FxJuice = @import("../../fx/Juice.zig");
const combat = @import("../../fight/combat.zig");
const wellchain = @import("../../fight/weapons/wellchain.zig");
const Mobs = @import("../../entities/Mobs.zig");
const Skilltree = @import("../../Skilltree.zig");
const fight_carry = @import("../fight/carry.zig");
const Game = @import("../../Game.zig");
const FightScene = @import("../fight/Scene.zig");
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
pub fn blade(self: *Wellchain, scene: FightScene, box: ?[4]f32) ?[4]f32 {
    const player = scene.player;
    const line = box orelse return null;
    if (player.fighter() != .wellchain or player.move != .heavy) return line;
    const spec = player.spec();
    if (player.mode_ticks == spec.windup) self.aim(scene, line);
    const flown: f32 = @floatFromInt((player.mode_ticks - spec.windup + 1) * wellchain.cast_speed);
    var short = spec;
    short.reach = @min(flown, self.stop);
    return player.reach_box(short);
}

// the nearest mob, the dummy, a pot or a rock the whole line meets; bushes it cuts through
fn aim(self: *Wellchain, scene: FightScene, line: [4]f32) void {
    self.* = .{ .stop = scene.player.spec().reach };
    for (0..scene.mobs.n) |i| {
        const body = scene.mobs.body_of(i);
        if (!scene.mobs.alive(i) or !engine.vecmath.overlaps(line, body)) continue;
        self.nearer(scene, .{ .mob = @intCast(i) }, body, 1);
    }
    const dummy = Dummy.body(overworld.baked.dummy);
    if (engine.vecmath.overlaps(line, dummy)) self.nearer(scene, .dummy, dummy, 1);
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |at, kind, i| {
        if (kind == .bush or scene.progress.gone.isSet(i)) continue;
        const box = fight_hits.object_box(at);
        if (engine.vecmath.overlaps(line, box)) self.nearer(
            scene,
            .{ .object = @intCast(i) },
            box,
            -1,
        );
    }
}

// `thing` when its near edge is closer along the facing than the stop so far; `into` px past the
// edge (a mob is struck, an object only touched so the blade never breaks it)
fn nearer(
    self: *Wellchain,
    scene: FightScene,
    thing: fight_hits.Target,
    box: [4]f32,
    into: f32,
) void {
    const out = out_to(scene, box) + into;
    if (out >= self.stop) return;
    self.target = thing;
    self.stop = @max(1, out);
}

/// px from the feet's front edge along the facing to the near edge of `box`
pub fn out_to(scene: FightScene, box: [4]f32) f32 {
    const feet = scene.player.feet();
    return switch (scene.player.dir) {
        .right => box[0] - (feet[0] + feet[2]),
        .left => feet[0] - (box[0] + box[2]),
        .down => box[1] - (feet[1] + feet[3]),
        .up => feet[1] - (box[1] + box[3]),
    };
}

/// after the blade's hits: the hook takes hold where it reached, the reel draws its catch
/// in, the leap carries the player, the slam lands
pub fn step(self: *Wellchain, scene: FightScene, box: ?[4]f32) void {
    const player = scene.player;
    if (self.flight > 0) return self.fly(scene);
    if (player.fighter() != .wellchain or player.mode != .attack) {
        self.* = .{};
        return;
    }
    switch (player.move) {
        .heavy => if (box != null) self.take_hold(scene),
        .reel => self.reel(scene),
        .leap => self.leap(scene),
        .heavy2 => if (self.swinging(
            scene.mobs,
            scene.skilltree,
        )) |i| self.swing_round(scene, i) else {
            self.* = .{};
        },
        .charged => if (box) |blow_box| if (!scene.blade_was_out) slam(scene, blow_box),
        else => self.* = .{},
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
fn swinging(self: *const Wellchain, mobs: *const Mobs, skilltree: *const Skilltree) ?u8 {
    if (!self.set or !skilltree.has_class_art(.wellchain)) return null;
    const hold = self.target orelse return null;
    const i = switch (hold) {
        .mob => |i| i,
        else => return null,
    };
    return if (mobs.alive(i)) i else null;
}

// the round carries the catch once round the feet from the facing, striking each mob it
// meets; at the end of its swing it lets the catch fly along the facing
fn swing_round(self: *Wellchain, scene: FightScene, i: u8) void {
    const player = scene.player;
    const spec = player.spec();
    const ticks = player.mode_ticks;
    scene.swing.mobs.set(i);

    const ahead = player.dir.ahead();
    const start = std.math.atan2(ahead[1], ahead[0]);
    const share: f32 = share: {
        if (ticks < spec.windup) break :share 0;
        const swung: f32 = @floatFromInt(ticks - spec.windup + 1);
        break :share swung / @as(f32, @floatFromInt(spec.active));
    };
    const turn = start + std.math.tau * @min(share, 1);
    const feet = player.feet_middle();
    const to = @Vector(2, f32){ feet[0] + @cos(turn) * swing_px, feet[1] + @sin(turn) * swing_px };
    const mobs = scene.mobs;
    mobs.reel_to(i, to, most_step, swing_steps, reeled_stagger, scene.solid);
    self.strike_near(scene, i, spec.damage);

    const mid = mobs.middle(i);
    if (ticks + 1 != spec.windup + spec.active) return;
    mobs.aim[i] = .{ ahead[0] * fling_px, ahead[1] * fling_px };
    mobs.timer[i] = fling_stagger;
    self.flight = fling_ticks;
    scene.play_at(.throw, mid[0]);
}

// the flung catch flies on its stagger push, striking what it meets
fn fly(self: *Wellchain, scene: FightScene) void {
    self.flight -= 1;
    const hold = self.target orelse return;
    const i = switch (hold) {
        .mob => |i| i,
        else => return,
    };
    if (scene.mobs.alive(i)) self.strike_near(scene, i, combat.spec(.wellchain, .heavy2).damage);
    if (self.flight == 0) self.* = .{};
}

// every other awake mob the catch's body meets takes a mob blow, once a swing
fn strike_near(self: *Wellchain, scene: FightScene, i: u8, harm: u16) void {
    const mobs = scene.mobs;
    const body = mobs.body_of(i);
    for (0..mobs.n) |j| {
        const skip = j == i or self.struck.isSet(j) or !mobs.alive(j);
        if (skip) continue;
        if (!engine.vecmath.overlaps(body, mobs.body_of(j))) continue;
        self.struck.set(j);
        fight_hits.mob_blow(scene, j, harm, mobs.middle(i), fight_hits.crack_sparks);
        scene.play_at(.mob_clash, mobs.middle(j)[0]);
    }
}

fn take_hold(self: *Wellchain, scene: FightScene) void {
    const player = scene.player;
    const spec = player.spec();
    const flown: f32 = @floatFromInt((player.mode_ticks - spec.windup + 1) * wellchain.cast_speed);
    if (self.set or flown < self.stop) return;
    const hold = self.target orelse return;
    const into: combat.Move = switch (hold) {
        .mob => |i| into: {
            const struck = scene.swing.mobs.isSet(i);
            if (!struck or !scene.mobs.alive(i)) return;
            break :into switch (scene.mobs.row(i).heft) {
                .small => .reel,
                .big => .leap,
            };
        },
        .dummy => if (scene.swing.landed) .leap else return,
        .object => |i| if (overworld.baked.obj_kind[i] == .rock) .leap else into: {
            if (!fling_pot(scene, i)) return;
            break :into .reel;
        },
    };
    self.set = true;
    player.follow(into);
    scene.swing.* = .{};
    scene.play_at(.wellchain_hook, hold.middle(scene.mobs)[0]);
    const feet_x = scene.player.feet_middle()[0];
    scene.play_at(if (into == .reel) .wellchain_reel else .wellchain_leap, feet_x);
}

// the hooked pot flies off its tile to break at the feet over the reel
fn fling_pot(scene: FightScene, i: u16) bool {
    if (scene.carrying.shot != null) return false;
    const at = (fight_hits.Target{ .object = i }).middle(scene.mobs);
    carry.remove_object(scene, i);
    const to = scene.player.feet_middle();
    const ticks: f32 = @floatFromInt(combat.spec(.wellchain, .reel).active);
    const height = carry.release_height;
    scene.carrying.shot = .{
        .obj = i,
        .pos = at,
        .vel = .{ (to[0] - at[0]) / ticks, (to[1] - at[1]) / ticks },
        .z = height,
        .vz = (carry.throw_gravity * ticks * (ticks - 1) / 2 - height) / ticks,
    };
    return true;
}

// over the reel's active part the hooked mob comes in to a step past the feet
fn reel(self: *Wellchain, scene: FightScene) void {
    const player = scene.player;
    const spec = player.spec();
    const hold = self.target orelse return;
    const i = switch (hold) {
        .mob => |i| i,
        else => return,
    };
    if (!scene.mobs.alive(i) or !spec.out(player.mode_ticks)) return;
    const feet = player.feet_middle();
    const left = out_to(scene, scene.mobs.body_of(i)) - reel_gap;
    const ticks_left: f32 = @floatFromInt(spec.windup + spec.active - player.mode_ticks);
    if (left <= 0) return;
    scene.mobs.reel(i, feet, left / ticks_left, reeled_stagger, scene.solid);
}

// over the leap's wind up the body rides the chain to just short of what it hooked
fn leap(self: *Wellchain, scene: FightScene) void {
    const player = scene.player;
    const spec = player.spec();
    if (player.mode_ticks >= spec.windup) return;
    const hold = self.target orelse return;
    const box = switch (hold) {
        .mob => |i| if (scene.mobs.alive(i)) scene.mobs.body_of(i) else return,
        .dummy => Dummy.body(overworld.baked.dummy),
        .object => |i| fight_hits.object_box(overworld.baked.obj_pos[i]),
    };
    const left = out_to(scene, box) - leap_gap;
    if (left <= 0) return;
    const ticks_left: f32 = @floatFromInt(spec.windup - player.mode_ticks);
    const stride = @min(left / ticks_left, leap_step);
    const dir = player.dir.ahead();
    player.move_by(.{ dir[0] * stride, dir[1] * stride }, scene.solid);
}

/// where the scene holds the hook, past the move's own frames: the cast's line tip as it flies,
/// the reeled catch, the big thing the leap rides to, the slam's ring; null: the frame's own
/// where the chain's head is this tick, null while it is not out
pub fn head(
    self: *const Wellchain,
    player: *const Player,
    mobs: *const Mobs,
    skilltree: *const Skilltree,
    carrying: *const fight_carry.State,
) ?@Vector(2, f32) {
    if (player.fighter() != .wellchain or player.mode != .attack) return null;
    const spec = player.spec();
    const ticks = player.mode_ticks;
    return switch (player.move) {
        .heavy => if (spec.out(ticks)) self.line_tip(player) else null,
        .reel => if (self.target) |hold| caught_at(player, mobs, carrying, hold) else null,
        .leap => leap: {
            if (ticks >= spec.windup + spec.active) break :leap null;
            const hold = self.target orelse break :leap null;
            break :leap hold.middle(mobs);
        },
        .charged => if (ticks >= spec.windup)
            engine.vecmath.middle(player.reach_box(spec))
        else
            null,
        .heavy2 => if (self.swinging(mobs, skilltree)) |i| mobs.middle(i) else null,
        else => null,
    };
}

// the far end of the cast's line this tick, across its middle
fn line_tip(self: *const Wellchain, player: *const Player) @Vector(2, f32) {
    const spec = player.spec();
    const flown: f32 = @floatFromInt((player.mode_ticks - spec.windup + 1) * wellchain.cast_speed);
    var short = spec;
    short.reach = @min(flown, self.stop);
    const box = player.reach_box(short);
    const mid = engine.vecmath.middle(box);
    return switch (player.dir) {
        .right => .{ box[0] + box[2], mid[1] },
        .left => .{ box[0], mid[1] },
        .down => .{ mid[0], box[1] + box[3] },
        .up => .{ mid[0], box[1] },
    };
}

// the reeled catch: a mob where it is dragged, a pot in its flight
fn caught_at(
    player: *const Player,
    mobs: *const Mobs,
    carrying: *const fight_carry.State,
    hold: fight_hits.Target,
) @Vector(2, f32) {
    return switch (hold) {
        .object => {
            const shot = carrying.shot orelse return player.feet_middle();
            return .{ shot.pos[0], shot.pos[1] - shot.z };
        },
        else => hold.middle(mobs),
    };
}

// the claw bites the ground past the blow's middle and below it (measured on the drawn hook);
// the dust wave's motes and their speed out, px a tick
const slam_bite_ahead = 2;
const slam_bite_drop = 3;
const slam_motes = 24;
const slam_wave_speed = 2.6;

// the hook lands far ahead: a dust wave rolls out flat round its bite, clods, a jolt
fn slam(scene: FightScene, box: [4]f32) void {
    const ahead = scene.player.dir.ahead();
    const middle = engine.vecmath.middle(box);
    const at = @Vector(2, f32){
        middle[0] + ahead[0] * slam_bite_ahead,
        middle[1] + ahead[1] * slam_bite_ahead + slam_bite_drop,
    };
    particles.kick_up_ground(scene.parts, scene.vitals.wetness, at, 0, std.math.pi * 2, 10);
    particles.dust_wave(scene.parts, scene.vitals.wetness, at, slam_motes, slam_wave_speed);
    scene.parts.burst(.clod, at, 1, 8, 1.6, 1.4);
    scene.play_at(.wellchain_slam_land, at[0]);
    scene.juice.shake = @max(scene.juice.shake, FxJuice.leap_shake_charged);
}

const t = std.testing;
const overworld = @import("../../world/overworld.zig");
const test_util = @import("../test_util.zig");
const Player = @import("../../Player.zig");
const engine = @import("engine");
const mob_types = @import("../../entities/mobs/types.zig");
const objects = @import("../../entities/objects.zig");

fn wellchain_game(kind: mob_types.Kind, dx: f32) Game {
    var game = Game.init_plain();
    game.mobs.kind[0] = kind;
    _ = test_util.mob_target(&game, dx);
    game.player.weapon = .wellchain;
    return game;
}

fn hold_heavy(game: *Game) void {
    game.step(test_util.press(.heavy));
}

fn run(game: *Game, ticks: usize) void {
    for (0..ticks) |_| game.step(.empty);
}

test "wellchain: the cast reels a small mob in to the feet, staggered" {
    var game = wellchain_game(.grazer, 44);
    const before = game.mobs.middle(0)[0] - game.player.feet_middle()[0];
    hold_heavy(&game);
    var reeled = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.player.move == .reel) reeled = true;
    }
    const after = game.mobs.middle(0)[0] - game.player.feet_middle()[0];
    try t.expect(reeled);
    try t.expect(after < before - 16);
}

test "wellchain: the cast draws the player to a big mob, which stays put" {
    var game = wellchain_game(.banger, 44);
    const home = game.mobs.middle(0);
    const from = game.player.feet_middle()[0];
    hold_heavy(&game);
    var leapt = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.player.move == .leap) leapt = true;
    }
    try t.expect(leapt);
    try t.expect(game.player.feet_middle()[0] > from + 16);
    try t.expectApproxEqAbs(home[1], game.mobs.middle(0)[1], 4);
}

test "wellchain: a cast that meets nothing takes no hold" {
    var game = wellchain_game(.grazer, 200);
    hold_heavy(&game);
    for (0..60) |_| {
        game.step(.empty);
        try t.expect(game.player.move != .reel and game.player.move != .leap);
    }
}

test "wellchain: lights in a row quicken, a pause drops the momentum" {
    var game = wellchain_game(.grazer, 200);
    game.step(test_util.press(.attack));
    try t.expectEqual(@as(u2, 0), game.player.niche.momentum);
    var steps: [3]u2 = undefined;
    for (&steps) |*momentum| {
        const at = game.player.move;
        for (0..60) |k| {
            game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
            if (game.player.move != at) break;
        }
        momentum.* = game.player.niche.momentum;
    }
    try t.expectEqualSlices(u2, &.{ 1, 2, 3 }, &steps);
    try t.expect(game.player.spec().windup < combat.spec(.wellchain, game.player.move).windup);
    run(&game, 90);
    game.step(test_util.press(.attack));
    game.step(.empty);
    try t.expectEqual(@as(u2, 0), game.player.niche.momentum);
}

test "wellchain: the whirl hits all around the feet, behind too" {
    var game = wellchain_game(.grazer, -14);
    game.player.dir = .right;
    game.player.move = .whirl;
    game.player.mode = .attack;
    game.player.mode_ticks = combat.spec(.wellchain, .whirl).windup;
    const box = game.player.sword_box().?;
    try t.expect(engine.vecmath.overlaps(box, game.mobs.body_of(0)));
}

test "wellchain: the slam lands far ahead, not at the feet" {
    var game = wellchain_game(.grazer, 14);
    game.player.move = .charged;
    game.player.mode = .attack;
    game.player.mode_ticks = combat.spec(.wellchain, .charged).windup;
    const box = game.player.sword_box().?;
    try t.expect(!engine.vecmath.overlaps(box, game.mobs.body_of(0)));
    try t.expect(box[0] > game.player.feet()[0] + 20);
}

test "wellchain: the slam's dust wave rings the claw's bite, not the blow's middle" {
    var game = wellchain_game(.grazer, 60);
    game.parts.n = 0;
    game.player.move = .charged;
    game.player.mode = .attack;
    game.player.mode_ticks = combat.spec(.wellchain, .charged).windup;
    const middle = engine.vecmath.middle(game.player.sword_box().?);
    game.runs.well.step(game.make_scene(), game.player.sword_box());
    var sum = @Vector(2, f32){ 0, 0 };
    var motes: f32 = 0;
    for (0..game.parts.n) |i| if (game.parts.kind[i] == .dust) {
        sum += game.parts.ground(i);
        motes += 1;
    };
    try t.expect(motes >= slam_motes);
    const ahead = game.player.dir.ahead();
    const bite = middle + @Vector(2, f32){
        ahead[0] * slam_bite_ahead,
        ahead[1] * slam_bite_ahead + slam_bite_drop,
    };
    const centre = sum / @as(@Vector(2, f32), @splat(motes));
    try t.expectApproxEqAbs(bite[0], centre[0], 0.5);
    try t.expectApproxEqAbs(bite[1], centre[1], 0.5);
}

fn below(game: *Game, kind: objects.Object, tiles: f32) @Vector(2, f32) {
    game.mobs.n = 0;
    game.player.weapon = .wellchain;
    const i = test_util.first_object(kind);
    const spot = overworld.baked.obj_pos[i];
    game.player.place(.{ spot[0], spot[1] + engine.layout.tile_px * (1 + tiles) - Player.box_y });
    game.player.dir = .up;
    return spot;
}

test "wellchain: a hooked pot flies off its tile and breaks at the feet" {
    var game = Game.init_plain();
    const spot = below(&game, .pot, 2);
    hold_heavy(&game);
    var flew = false;
    var broke = false;
    for (0..60) |_| {
        game.step(.empty);
        if (game.carry.shot != null) flew = true;
        if (game.sounds.contains(.shatter)) broke = true;
    }
    try t.expect(flew);
    try t.expect(broke);
    try t.expect(!game.solid[overworld.tile_index(spot)]);
}

test "wellchain: a hooked rock draws the player to it" {
    var game = Game.init_plain();
    _ = below(&game, .rock, 2);
    const from = game.player.feet_middle()[1];
    hold_heavy(&game);
    run(&game, 60);
    try t.expect(game.player.feet_middle()[1] < from - 16);
}

test "wellchain: light held after the third whirls on, the stick walks it, stamina ends it" {
    var game = wellchain_game(.grazer, 200);
    var k: usize = 0;
    while (game.player.move != .light2) : (k += 1) {
        game.step(if (k % 2 == 0) test_util.press(.attack) else .empty);
        try t.expect(k < 120);
    }
    while (game.player.mode_ticks <= game.player.spec().windup) game.step(.empty);
    while (game.player.move != .whirl) : (k += 1) {
        game.step(test_util.press(.attack));
        try t.expect(k < 240);
    }
    var walk = test_util.press(.attack);
    walk.insert(.right);
    const from = game.player.feet_middle()[0];
    for (0..30) |_| game.step(walk);
    try t.expect(game.player.move == .whirl and game.player.feet_middle()[0] > from + 8);
    for (0..600) |_| game.step(walk);
    try t.expect(game.player.mode != .attack or game.player.move != .whirl);
}

test "wellchain: the hook the game holds flies out along the line, then rides the catch in" {
    var game = wellchain_game(.grazer, 44);
    try t.expectEqual(
        @as(?@Vector(2, f32), null),
        head(&game.runs.well, &game.player, &game.mobs, &game.skilltree, &game.carry),
    );
    hold_heavy(&game);
    var last: f32 = game.player.feet_middle()[0];
    var flew = false;
    while (game.player.move == .heavy) {
        if (head(&game.runs.well, &game.player, &game.mobs, &game.skilltree, &game.carry)) |tip| {
            try t.expect(tip[0] >= last);
            last = tip[0];
            flew = true;
        }
        game.step(.empty);
    }
    try t.expect(flew and game.player.move == .reel);
    try t.expectApproxEqAbs(
        game.mobs.middle(0)[0],
        head(&game.runs.well, &game.player, &game.mobs, &game.skilltree, &game.carry).?[0],
        0.01,
    );
}

test "wellchain: its own sounds: the lash and its clank, the hook taking hold, the slam landing" {
    var game = wellchain_game(.grazer, 30);
    game.mobs.hp[0] = 1000;
    game.step(test_util.press(.attack));
    try t.expect(game.sounds.contains(.wellchain_lash));
    var heard = false;
    for (0..40) |_| {
        game.step(.empty);
        heard = heard or game.sounds.contains(.wellchain_hit);
    }
    try t.expect(heard);
    run(&game, 60);
    hold_heavy(&game);
    var hooked = false;
    var reeled = false;
    for (0..40) |_| {
        game.step(.empty);
        hooked = hooked or game.sounds.contains(.wellchain_hook);
        reeled = reeled or game.sounds.contains(.wellchain_reel);
    }
    try t.expect(hooked and reeled);
    game.player.move = .charged;
    game.player.mode = .attack;
    game.player.mode_ticks = combat.spec(.wellchain, .charged).windup;
    game.blade_was_out = false;
    game.runs.well.step(game.make_scene(), game.player.sword_box());
    try t.expect(game.sounds.contains(.wellchain_slam_land));
}

test "wellchain: a catch knocked blind stays blind on the reel, a standing one staggers" {
    var game = wellchain_game(.grazer, 44);
    const feet = game.player.feet_middle();
    game.mobs.reel(0, feet, 2, reeled_stagger, &game.solid);
    try t.expectEqual(mob_types.State.stagger, game.mobs.state[0]);
    game.mobs.state[0] = .blind;
    game.mobs.reel(0, feet, 2, reeled_stagger, &game.solid);
    try t.expectEqual(mob_types.State.blind, game.mobs.state[0]);
}

// a reeled grazer, then the heavy pressed in the reel: the round
fn reel_then_round(game: *Game) !void {
    hold_heavy(game);
    for (0..60) |_| if (game.player.move != .reel) game.step(.empty);
    try t.expectEqual(combat.Move.reel, game.player.move);
    game.step(test_util.press(.heavy));
    for (0..30) |_| if (game.player.move != .heavy2) game.step(.empty);
    try t.expectEqual(combat.Move.heavy2, game.player.move);
}

fn second_mob_above(game: *Game) void {
    const mobs = &game.mobs;
    mobs.n = 2;
    mobs.kind[1] = .crab;
    mobs.state[1] = .recover;
    mobs.timer[1] = 60_000;
    mobs.hp[1] = 2000;
    const feet = game.player.feet_middle();
    const middle = mobs.middle(1);
    mobs.pos[1] = .{
        mobs.pos[1][0] + feet[0] - middle[0],
        mobs.pos[1][1] + feet[1] - swing_px - middle[1],
    };
}

test "wrecking ball: the round swings the reeled catch into a mob, then flings it" {
    var game = wellchain_game(.grazer, 44);
    game.mobs.hp[0] = 2000;
    game.skilltree.set_blade_level(.wellchain, 3);
    try reel_then_round(&game);
    second_mob_above(&game);
    var clashed = false;
    var angles: u32 = 0;
    var last = game.mobs.middle(0);
    const round = combat.spec(.wellchain, .heavy2);
    var released: ?f32 = null;
    for (0..60) |_| {
        if (game.player.move != .heavy2 or game.player.mode != .attack) break;
        if (game.player.mode_ticks == round.windup + round.active) {
            released = game.mobs.middle(0)[0] - game.player.feet_middle()[0];
        }
        game.step(.empty);
        clashed = clashed or game.sounds.contains(.mob_clash);
        const now = game.mobs.middle(0);
        if (@abs(now[0] - last[0]) + @abs(now[1] - last[1]) > 4) angles += 1;
        last = now;
    }
    try t.expect(clashed and game.runs.well.struck.isSet(1));
    try t.expect(angles >= 4);
    run(&game, 20);
    try t.expect(game.mobs.middle(0)[0] - game.player.feet_middle()[0] > released.? + 8);
}

test "wrecking ball: without the perk the round leaves the catch where the reel put it" {
    var game = wellchain_game(.grazer, 44);
    game.mobs.hp[0] = 2000;
    try reel_then_round(&game);
    const at = game.mobs.middle(0);
    run(&game, 20);
    const now = game.mobs.middle(0);
    try t.expect(@abs(now[1] - at[1]) < 6);
}

test "wellchain: a heavy pressed as the hook bites swings the round after the reel" {
    var game = wellchain_game(.grazer, 44);
    game.mobs.hp[0] = 2000;
    hold_heavy(&game);
    for (0..60) |_| if (game.player.move != .reel) game.step(.empty);
    game.step(test_util.press(.heavy));
    var rounded = false;
    for (0..40) |_| {
        game.step(.empty);
        rounded = rounded or game.player.move == .heavy2;
    }
    try t.expect(rounded);
}
