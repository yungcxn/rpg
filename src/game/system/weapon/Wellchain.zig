//! Well Chain: the cast's hook, the reel, the leap, the slam (kb/design/weapons.txt)

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const engine_particle = @import("engine:particle.zig");
const Juice = @import("../../fx/Juice.zig");
const combat = @import("../../fight/combat.zig");
const class = @import("../../fight/class.zig");
const fight_weapon_wellchain = @import("../../fight/weapon/wellchain.zig");
const Mobs = @import("../../entity/Mobs.zig");
const Skilltree = @import("../../Skilltree.zig");
const Carry = @import("../../player/Carry.zig");
const Scene = @import("../Scene.zig");
const fight_hit = @import("../fight/hit.zig");
const fight_carry = @import("../fight/carry.zig");
const Dummy = @import("../../entity/Dummy.zig");
const system_fx_particle = @import("../fx/particle.zig");
const game_overworld = @import("../../overworld.zig");
const Player = @import("../../Player.zig");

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

// stop: px out from the feet's front edge where the hook meets `target`
target: ?fight_hit.Target = null,
stop: i32 = 0,
// the reel or the leap runs on it
hooked: bool = false,
// Wrecking ball (level 3 perk, kb/design/weapons.txt class perks): the mobs the swung catch
// has struck this round, and the ticks the flung one still flies
struck: Mobs.Set = .empty,
flight: u8 = 0,

/// the cast's line out to where the hook flies this tick, stopped at the first thing on it;
/// every other blow keeps its box
pub fn blade(self: *Wellchain, context: Context, box: ?[4]i32) ?[4]i32 {
    const scene = context.scene;
    const player = scene.player;
    const line = box orelse return null;
    if (context.held != .wellchain or player.move != .heavy) return line;
    const spec = player.spec();
    if (player.mode_ticks == spec.windup) self.aim(scene, line);
    const flown: i32 =
        @intCast((player.mode_ticks - spec.windup + 1) * fight_weapon_wellchain.cast_speed);
    var short = spec;
    short.reach = @min(flown, self.stop);
    return player.reach_box(short);
}

// the nearest mob, the dummy, a pot or a rock the whole line meets; bushes it cuts through
fn aim(self: *Wellchain, scene: Scene, line: [4]i32) void {
    self.* = .{ .stop = scene.player.spec().reach };
    for (0..scene.mobs.n) |i| {
        const body = scene.mobs.body_of(i);
        if (!scene.mobs.alive(i) or !fixed.overlaps(line, body)) continue;
        self.nearer(scene, .{ .mob = @intCast(i) }, body, 1);
    }
    const dummy = Dummy.body(game_overworld.built.dummy);
    if (fixed.overlaps(line, dummy)) self.nearer(scene, .dummy, dummy, 1);
    for (game_overworld.built.obj_pos, game_overworld.built.obj_kind, 0..) |at, kind, i| {
        if (kind == .bush or scene.progress.gone.isSet(i)) continue;
        const box = fight_hit.object_box(at);
        if (fixed.overlaps(line, box)) self.nearer(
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
    thing: fight_hit.Target,
    box: [4]i32,
    into: i32,
) void {
    const out = out_to(scene, box) + into;
    if (out >= self.stop) return;
    self.target = thing;
    self.stop = @max(1, out);
}

/// px from the feet's front edge along the facing to the near edge of `box`
pub fn out_to(scene: Scene, box: [4]i32) i32 {
    const feet = scene.player.feet();
    return switch (scene.player.dir) {
        .right => box[0] - (feet[0] + feet[2]),
        .left => feet[0] - (box[0] + box[2]),
        .down => box[1] - (feet[1] + feet[3]),
        .up => feet[1] - (box[1] + box[3]),
    };
}

/// runs after the blade's hits
pub fn step(self: *Wellchain, context: Context, box: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    if (self.flight > 0) return self.fly(scene);
    if (context.held != .wellchain or player.mode != .attack) {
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
const fling = fixed.sub(4.5);
const fling_ticks = 24;
const fling_stagger = 40;
const most_step = fixed.sub(7);
const swing_steps = 4;
// the round's turn from the facing after each of its active ticks, a whole turn at the last
const swing_turns = turns: {
    const active = class.spec(.wellchain, .heavy2).active;
    var turns: [active]@Vector(2, i32) = undefined;
    for (&turns, 1..) |*turn, swung| {
        const share = @as(f32, @floatFromInt(swung)) / active;
        turn.* = fixed.turn_of(std.math.tau * share);
    }
    break :turns turns;
};

/// Wrecking ball: the reeled catch, when the perk is owned
fn swinging(
    self: *const Wellchain,
    mobs: *const Mobs,
    skilltree: *const Skilltree,
) ?u8 {
    if (!self.hooked or !skilltree.has_class_art(.wellchain)) return null;
    const hold = self.target orelse return null;
    const i = switch (hold) {
        .mob => |i| i,
        .dummy, .object => return null,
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

    const way = player.dir.way();
    const arm = fixed.from_px(way * @as(@Vector(2, i32), @splat(swing_px)));
    const swung = if (ticks < spec.windup) arm else turned: {
        const last = swing_turns.len - 1;
        const turn = swing_turns[@min(ticks - spec.windup, last)];
        break :turned fixed.rotate(arm, turn);
    };
    const mobs = scene.mobs;
    const to_at = player.feet_middle() + swung;
    mobs.reel_to(i, to_at, most_step, swing_steps, reeled_stagger, scene.solid);
    self.strike_near(scene, i, spec.damage);

    const mid = mobs.middle(i);
    if (ticks + 1 != spec.windup + spec.active) return;
    mobs.aim[i] = way * @as(@Vector(2, i32), @splat(fling));
    mobs.timer[i] = fling_stagger;
    self.flight = fling_ticks;
    scene.play_at(.throw, mid[0]);
}

// on its stagger push
fn fly(self: *Wellchain, scene: Scene) void {
    self.flight -= 1;
    const hold = self.target orelse return;
    const i = switch (hold) {
        .mob => |i| i,
        .dummy, .object => return,
    };
    if (scene.mobs.alive(i)) self.strike_near(
        scene,
        i,
        class.spec(.wellchain, .heavy2).damage,
    );
    if (self.flight == 0) self.* = .{};
}

// once a swing
fn strike_near(self: *Wellchain, scene: Scene, i: u8, harm: u16) void {
    const mobs = scene.mobs;
    const body = mobs.body_of(i);
    for (0..mobs.n) |j| {
        const skip = j == i or self.struck.isSet(j) or !mobs.alive(j);
        if (skip) continue;
        if (!fixed.overlaps(body, mobs.body_of(j))) continue;
        self.struck.set(j);
        fight_hit.mob_blow(scene, j, harm, mobs.middle(i), fight_hit.crack_sparks);
        scene.play_at(.mob_clash, mobs.middle(j)[0]);
    }
}

fn take_hold(self: *Wellchain, scene: Scene) void {
    const player = scene.player;
    const spec = player.spec();
    const flown: i32 =
        @intCast((player.mode_ticks - spec.windup + 1) * fight_weapon_wellchain.cast_speed);
    if (self.hooked or flown < self.stop) return;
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
        .object => |i| if (game_overworld.built.obj_kind[i] == .rock) .leap else into: {
            if (!fling_pot(scene, i)) return;
            break :into .reel;
        },
    };
    self.hooked = true;
    player.follow(into);
    scene.swing.* = .{};
    scene.play_at(.wellchain_hook, hold.middle(scene.mobs)[0]);
    const feet_x = scene.player.feet_middle()[0];
    scene.play_at(if (into == .reel) .wellchain_reel else .wellchain_leap, feet_x);
}

// FIXME wpx: the last runtime split (way over the reel's 7 ticks, vz per throw): a
//   ballistic throw; fix: a fixed fling speed with the last step clamped, or the exception
//   noted in kb/design/game.txt
// the hooked pot flies off its tile to break at the feet over the reel
fn fling_pot(scene: Scene, i: u16) bool {
    if (scene.carrying.shot != null) return false;
    const from = (fight_hit.Target{ .object = i }).middle(scene.mobs);
    fight_carry.remove_object(scene, i);
    const to = scene.player.feet_middle();
    const ticks: i32 = class.spec(.wellchain, .reel).active;
    const height = fight_carry.release_height;
    // the gravity's ticks summed over the reel: its fall when it lands on the player
    const fallen_ticks = @divExact(ticks * (ticks - 1), 2);
    scene.carrying.shot = .{
        .obj = i,
        .pos = from,
        .vel = @divTrunc(to - from, @as(@Vector(2, i32), @splat(ticks))),
        .z = height,
        .vz = @divTrunc(fight_carry.throw_gravity * fallen_ticks - height, ticks),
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
        .dummy, .object => return,
    };
    if (!scene.mobs.alive(i) or !spec.out(player.mode_ticks)) return;
    const feet = player.feet_middle();
    const left = out_to(scene, scene.mobs.body_of(i)) - reel_gap;
    if (left <= 0) return;
    const length = @min(left, fight_weapon_wellchain.cast_speed) * fixed.one;
    scene.mobs.reel(i, feet, length, reeled_stagger, scene.solid);
}

// over the leap's wind up the body rides the chain to just short of what it hooked
fn leap(self: *Wellchain, scene: Scene) void {
    const player = scene.player;
    const spec = player.spec();
    if (player.mode_ticks >= spec.windup) return;
    const hold = self.target orelse return;
    const box = switch (hold) {
        .mob => |i| if (scene.mobs.alive(i)) scene.mobs.body_of(i) else return,
        .dummy => Dummy.body(game_overworld.built.dummy),
        .object => |i| fight_hit.object_box(game_overworld.built.obj_pos[i]),
    };
    const left = out_to(scene, box) - leap_gap;
    if (left <= 0) return;
    const stride = @min(left, leap_step) * fixed.one;
    player.move_by(player.dir.way() * @as(@Vector(2, i32), @splat(stride)), scene.solid);
}

/// where the hook is past the move's own frames: the cast's line tip, the reeled catch, the big
/// thing the leap rides to, the slam's ring, the swung catch; null: the frame's own
pub fn head(
    self: *const Wellchain,
    player: *const Player,
    mobs: *const Mobs,
    skilltree: *const Skilltree,
    carrying: *const Carry,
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
            break :leap fixed.to_float(hold.middle(mobs));
        },
        .charged => if (ticks >= spec.windup)
            fixed.to_float(fixed.middle(player.reach_box(spec)))
        else
            null,
        .heavy2 => if (self.swinging(mobs, skilltree)) |i|
            fixed.to_float(mobs.middle(i))
        else
            null,
        else => null,
    };
}

// the far end of the cast's line this tick, across its middle
fn line_tip(self: *const Wellchain, player: *const Player) @Vector(2, f32) {
    const spec = player.spec();
    const flown: i32 =
        @intCast((player.mode_ticks - spec.windup + 1) * fight_weapon_wellchain.cast_speed);
    var short = spec;
    short.reach = @min(flown, self.stop);
    const reach = player.reach_box(short);
    const box = fixed.box_to_float(reach);
    const mid = fixed.to_float(fixed.middle(reach));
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
    carrying: *const Carry,
    hold: fight_hit.Target,
) @Vector(2, f32) {
    return switch (hold) {
        .object => {
            const feet = fixed.middle(player.feet());
            const shot = carrying.shot orelse return fixed.to_float(feet);
            return fixed.to_float(shot.pos - @Vector(2, i32){ 0, shot.z });
        },
        .dummy, .mob => fixed.to_float(hold.middle(mobs)),
    };
}

// the claw bites the ground past the blow's middle and below it (measured on the drawn hook);
// the dust wave's motes and their speed out, px a tick
pub const slam_bite_ahead = 2;
pub const slam_bite_drop = 3;
pub const slam_motes = 24;
const slam_wave_speed = 2.6;

// FIXME wpx: float ahead times whole px then shifted; fix: fixed.from_px of dir.way()
//   times the bite ahead plus the drop
fn slam(scene: Scene, box: [4]i32) void {
    const ahead = scene.player.dir.ahead();
    const bite = @Vector(2, f32){
        ahead[0] * slam_bite_ahead,
        ahead[1] * slam_bite_ahead + slam_bite_drop,
    };
    const at = engine_particle.shifted(fixed.middle(box), bite);
    system_fx_particle.kick_up_ground(
        scene.parts,
        scene.vitals.wetness,
        at,
        0,
        std.math.pi * 2,
        10,
    );
    system_fx_particle.dust_wave(
        scene.parts,
        scene.vitals.wetness,
        at,
        slam_motes,
        slam_wave_speed,
    );
    scene.parts.burst(.clod, at, 1, 8, 1.6, 1.4);
    scene.play_at(.wellchain_slam_land, at[0]);
    scene.juice.shake = @max(scene.juice.shake, Juice.leap_shake_charged);
}
