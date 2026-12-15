//! Well Chain: the cast's hook, the reel, the leap, the slam
// kb/design/weapons.txt Well Chain moves

const std = @import("std");
const FxJuice = @import("../../fx/Juice.zig");
const fight_combat = @import("../../fight/combat.zig");
const fight_classes = @import("../../fight/classes.zig");
const fight_weapons_wellchain = @import("../../fight/weapons/wellchain.zig");
const EntitiesMobs = @import("../../entities/Mobs.zig");
const Skilltree = @import("../../Skilltree.zig");
const PlayerCarry = @import("../../player/Carry.zig");
const Scene = @import("../Scene.zig");
const fight_hits = @import("../fight/hits.zig");
const fight_carry = @import("../fight/carry.zig");
const EntitiesDummy = @import("../../entities/Dummy.zig");
const fx_particles = @import("../fx/particles.zig");
const overworld = @import("../../overworld.zig");
const Player = @import("../../Player.zig");
const engine_vecmath = @import("engine:vecmath.zig");

const Bite = @import("Bite.zig");
const Blow = @import("Blow.zig");
const Context = @import("Context.zig");

const Wellchain = @This();

// what a hooked thing does: a small one is reeled to the feet, a big one draws the player in

// px a reeled mob stops short of the feet, a leap short of what it leaps to (past half
// their bodies), and the ticks a reeled one stays staggered at the feet
const reel_gap = 6;
const leap_gap = 10;
pub const reeled_stagger = 24;
// px a tick the leap carries the body at most (under half a tile: never past a wall)
const leap_step = 5;

// the line's first thing, px out from the feet's front edge where the hook meets it
target: ?fight_hits.Target = null,
stop: f32 = 0,
// the hook took hold: the reel or the leap runs on it
set: bool = false,
// Wrecking ball (the chain's level 3 perk, kb/design/weapons.txt class perks): the mobs the swung
// catch has struck this round, and the ticks the flung one still flies
struck: EntitiesMobs.Set = .empty,
flight: u8 = 0,

pub fn bite(_: *Wellchain, _: Context, base: u16, _: ?usize, _: @Vector(2, f32)) Bite {
    return .{ .damage = base };
}
pub fn cut(_: *Wellchain, _: Context, _: Blow) void {}
pub fn landed(_: *Wellchain, _: Context, _: [4]f32) void {}
pub fn after_mobs(_: *Wellchain, _: Context) void {}
pub fn reset(_: *Wellchain, _: Context) void {}

/// the cast's line out to where the hook flies this tick, stopped at the first thing on it;
/// every other blow keeps its box
pub fn blade(self: *Wellchain, context: Context, box: ?[4]f32) ?[4]f32 {
    const scene = context.scene;
    const player = scene.player;
    const line = box orelse return null;
    if (player.fighter() != .wellchain or player.move != .heavy) return line;
    const spec = player.spec();
    if (player.mode_ticks == spec.windup) self.aim(scene, line);
    const flown: f32 =
        @floatFromInt((player.mode_ticks - spec.windup + 1) * fight_weapons_wellchain.cast_speed);
    var short = spec;
    short.reach = @min(flown, self.stop);
    return player.reach_box(short);
}

// the nearest mob, the dummy, a pot or a rock the whole line meets; bushes it cuts through
fn aim(self: *Wellchain, scene: Scene, line: [4]f32) void {
    self.* = .{ .stop = scene.player.spec().reach };
    for (0..scene.mobs.n) |i| {
        const body = scene.mobs.body_of(i);
        if (!scene.mobs.alive(i) or !engine_vecmath.overlaps(line, body)) continue;
        self.nearer(scene, .{ .mob = @intCast(i) }, body, 1);
    }
    const dummy = EntitiesDummy.body(overworld.baked.dummy);
    if (engine_vecmath.overlaps(line, dummy)) self.nearer(scene, .dummy, dummy, 1);
    for (overworld.baked.obj_pos, overworld.baked.obj_kind, 0..) |at, kind, i| {
        if (kind == .bush or scene.progress.gone.isSet(i)) continue;
        const box = fight_hits.object_box(at);
        if (engine_vecmath.overlaps(line, box)) self.nearer(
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
    scene: Scene,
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
pub fn out_to(scene: Scene, box: [4]f32) f32 {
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
pub fn step(self: *Wellchain, context: Context, box: ?[4]f32) void {
    const scene = context.scene;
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
pub const swing_px = 26;
const fling_px = 4.5;
const fling_ticks = 24;
const fling_stagger = 40;
const most_step = 7;
const swing_steps = 4;

/// Wrecking ball: the reeled catch the round carries, when the perk is owned
fn swinging(
    self: *const Wellchain,
    mobs: *const EntitiesMobs,
    skilltree: *const Skilltree,
) ?u8 {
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
fn swing_round(self: *Wellchain, scene: Scene, i: u8) void {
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
fn fly(self: *Wellchain, scene: Scene) void {
    self.flight -= 1;
    const hold = self.target orelse return;
    const i = switch (hold) {
        .mob => |i| i,
        else => return,
    };
    if (scene.mobs.alive(i)) self.strike_near(
        scene,
        i,
        fight_classes.spec(.wellchain, .heavy2).damage,
    );
    if (self.flight == 0) self.* = .{};
}

// every other awake mob the catch's body meets takes a mob blow, once a swing
fn strike_near(self: *Wellchain, scene: Scene, i: u8, harm: u16) void {
    const mobs = scene.mobs;
    const body = mobs.body_of(i);
    for (0..mobs.n) |j| {
        const skip = j == i or self.struck.isSet(j) or !mobs.alive(j);
        if (skip) continue;
        if (!engine_vecmath.overlaps(body, mobs.body_of(j))) continue;
        self.struck.set(j);
        fight_hits.mob_blow(scene, j, harm, mobs.middle(i), fight_hits.crack_sparks);
        scene.play_at(.mob_clash, mobs.middle(j)[0]);
    }
}

fn take_hold(self: *Wellchain, scene: Scene) void {
    const player = scene.player;
    const spec = player.spec();
    const flown: f32 =
        @floatFromInt((player.mode_ticks - spec.windup + 1) * fight_weapons_wellchain.cast_speed);
    if (self.set or flown < self.stop) return;
    const hold = self.target orelse return;
    const into: fight_combat.Move = switch (hold) {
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
fn fling_pot(scene: Scene, i: u16) bool {
    if (scene.carrying.shot != null) return false;
    const at = (fight_hits.Target{ .object = i }).middle(scene.mobs);
    fight_carry.remove_object(scene, i);
    const to = scene.player.feet_middle();
    const ticks: f32 = @floatFromInt(fight_classes.spec(.wellchain, .reel).active);
    const height = fight_carry.release_height;
    scene.carrying.shot = .{
        .obj = i,
        .pos = at,
        .vel = .{ (to[0] - at[0]) / ticks, (to[1] - at[1]) / ticks },
        .z = height,
        .vz = (fight_carry.throw_gravity * ticks * (ticks - 1) / 2 - height) / ticks,
    };
    return true;
}

// over the reel's active part the hooked mob comes in to a step past the feet
fn reel(self: *Wellchain, scene: Scene) void {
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
fn leap(self: *Wellchain, scene: Scene) void {
    const player = scene.player;
    const spec = player.spec();
    if (player.mode_ticks >= spec.windup) return;
    const hold = self.target orelse return;
    const box = switch (hold) {
        .mob => |i| if (scene.mobs.alive(i)) scene.mobs.body_of(i) else return,
        .dummy => EntitiesDummy.body(overworld.baked.dummy),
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
    mobs: *const EntitiesMobs,
    skilltree: *const Skilltree,
    carrying: *const PlayerCarry,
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
            engine_vecmath.middle(player.reach_box(spec))
        else
            null,
        .heavy2 => if (self.swinging(mobs, skilltree)) |i| mobs.middle(i) else null,
        else => null,
    };
}

// the far end of the cast's line this tick, across its middle
fn line_tip(self: *const Wellchain, player: *const Player) @Vector(2, f32) {
    const spec = player.spec();
    const flown: f32 =
        @floatFromInt((player.mode_ticks - spec.windup + 1) * fight_weapons_wellchain.cast_speed);
    var short = spec;
    short.reach = @min(flown, self.stop);
    const box = player.reach_box(short);
    const mid = engine_vecmath.middle(box);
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
    mobs: *const EntitiesMobs,
    carrying: *const PlayerCarry,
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
pub const slam_bite_ahead = 2;
pub const slam_bite_drop = 3;
pub const slam_motes = 24;
const slam_wave_speed = 2.6;

// the hook lands far ahead: a dust wave rolls out flat round its bite, clods, a jolt
fn slam(scene: Scene, box: [4]f32) void {
    const ahead = scene.player.dir.ahead();
    const middle = engine_vecmath.middle(box);
    const at = @Vector(2, f32){
        middle[0] + ahead[0] * slam_bite_ahead,
        middle[1] + ahead[1] * slam_bite_ahead + slam_bite_drop,
    };
    fx_particles.kick_up_ground(scene.parts, scene.vitals.wetness, at, 0, std.math.pi * 2, 10);
    fx_particles.dust_wave(scene.parts, scene.vitals.wetness, at, slam_motes, slam_wave_speed);
    scene.parts.burst(.clod, at, 1, 8, 1.6, 1.4);
    scene.play_at(.wellchain_slam_land, at[0]);
    scene.juice.shake = @max(scene.juice.shake, FxJuice.leap_shake_charged);
}
