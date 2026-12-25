//! the werewolf's claws in the run: where a blow lands, claws left in a foe, the fifth tears

const Claws = @This();

// a claw was struck since the last reset: only then anything here can be live
awake: bool = false,
traces: weapon_marks.Of(.clawfx, 24) = .{},
flung: [flung_most]Flung = @splat(.{}),
next_flung: u8 = 0,
/// ticks until the claws in mob i tear out, 0: they stay in
tearing: [entity_mob.max]u8 = @splat(0),
/// the level of the claws in the foes, from 0
level: u2 = 0,
// the move's tick acted on last: a hit stop holds his tick, not the systems'
seen: ?Seen = null,
din: ClawsDin = .{},

const std = @import("std");
const fresh = @import("fresh.zig");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const combat = @import("../../fight/combat.zig");
const fight_form_wolf_claws = @import("../../fight/form/wolf/claws.zig");
const wolf_pack = @import("../../art/form/wolf/pack.zig");
const entity_mob = @import("../../entity/mob.zig");
const Status = @import("../../entity/Status.zig");
const Player = @import("../../Player.zig");
const fight_hit = @import("../fight/hit.zig");
const system_fx_particle = @import("../fx/particle.zig");
const Scene = @import("../Scene.zig");
const Context = @import("Context.zig");
const Blow = @import("Blow.zig");
const Bite = @import("Bite.zig");
const weapon_marks = @import("marks.zig");
const ClawsDin = @import("Claws/Din.zig");

const Fx = wolf_pack.Of(.clawfx);
const Seen = struct { move: combat.Move, ticks: u32 };

const flung_most = 3 * fight_form_wolf_claws.claws_most;
/// from the fifth claw to the tear: a breath, then they work loose
const tear_ticks = 24;
const loosens_at = 14;
/// the foes a tear shoves, px from it
const shove_px = 26;
/// px ahead of his feet he comes down on
const fall_ahead = 11;
// thrown up by a fall, by its height
const fall_clods = [3]usize{ 5, 9, 13 };

/// a claw torn out: over in the air, then it stands in the turf for a while
pub const Flung = struct {
    at: @Vector(2, i32) = .{ 0, 0 },
    /// px over the ground it came from
    high: i32 = 0,
    nth: u8 = 0,
    level: u2 = 1,
    age: u16 = lasts,

    pub const flies = 26;
    const lasts = 88;
    const blinks_from = 72;
    // px a tick outward, up, and what pulls it down
    const speed = [2]f32{ 1.3, 1.48 };
    const lift = 1.43;
    const falls = 0.0425;

    pub fn live(self: *const Flung) bool {
        return self.age < lasts and (self.age < blinks_from or self.age / 2 % 2 == 0);
    }

    fn way(self: *const Flung) [2]f32 {
        return ways[self.nth];
    }

    /// on the ground under it
    pub fn ground(self: *const Flung) @Vector(2, i32) {
        const out = speed[self.nth % 2] * @as(f32, @floatFromInt(@min(self.age, flies)));
        const x, const y = self.way();
        const near: f32 = if (self.nth % 2 == 1) 5 else 0;
        return self.at + fixed.from_floats(.{ x * out, y * out * 0.22 + near });
    }

    /// px over the ground
    pub fn up(self: *const Flung) f32 {
        if (self.age >= flies) return 0;
        const ticks: f32 = @floatFromInt(self.age);
        const high: f32 = @floatFromInt(self.high);
        return @max(0, high - ticks * lift * self.way()[1] - falls * ticks * ticks);
    }

    /// its strip and the picture of it
    pub fn picture(self: *const Flung) wolf_pack.Strip {
        const claw = self.nth % 3;
        const stands = ([3]Fx.Move{ .stand0, .stand1, .stand2 })[claw];
        const spins = ([3]Fx.Move{ .spin0, .spin1, .spin2 })[claw];
        const in_air = self.age < flies;
        const strip = Fx.strip(if (in_air) spins else stands, self.level, .right);
        const leans: u16 = if (self.way()[0] > 0) 0 else 2;
        const nth = if (in_air) self.age / 3 % 8 else leans;
        return .{ .first = strip.first + nth, .count = 1 };
    }
};

// where each of the five goes, a fan over the foe
const ways = blk: {
    var out: [fight_form_wolf_claws.claws_most][2]f32 = undefined;
    for (&out, 0..) |*way, i| {
        const angle = std.math.degreesToRadians(200.0 + 35.0 * @as(f64, @floatFromInt(i)));
        way.* = .{ @floatCast(trig.cos(angle)), @floatCast(trig.sin(angle)) };
    }
    break :blk out;
};

/// px from a foe's middle a claw sticks at, by which it is (claws.py Mob.stick)
pub const spots = [fight_form_wolf_claws.claws_most][2]i32{
    .{ -5, 0 }, .{ 3, -4 }, .{ -2, 4 }, .{ 6, 0 }, .{ -7, -4 },
};

pub fn reset(self: *Claws, _: Context) void {
    if (self.awake) fresh.put(self);
}

/// what a blow of his reaches, on its own ticks
pub fn blade(_: *Claws, context: Context, box: ?[4]i32) ?[4]i32 {
    const player = context.scene.player;
    if (context.held != .claws or player.mode != .attack) return box;
    const ticks = player.mode_ticks;
    const blow = fight_form_wolf_claws.blow_at(player.move, ticks, player.gain) orelse return null;
    return reached(player, blow);
}

fn reached(player: *const Player, blow: fight_form_wolf_claws.Blow) [4]i32 {
    const way = player.dir.way();
    const at = fixed.px(player.feet_middle());
    if (blow.round) {
        // a circle on the ground is seen flat
        const low = @divTrunc(blow.reach * 3, 5);
        const middle = at + way * @as(@Vector(2, i32), @splat(fall_ahead));
        return .{ middle[0] - blow.reach, middle[1] - low, 2 * blow.reach, 2 * low };
    }
    // a foe stands up from its feet: up and down the field is seen shorter
    const deep = @divTrunc(blow.reach * 3, 4);
    const side = blow.side;
    return switch (player.dir) {
        .right => .{ at[0], at[1] - side - 4, blow.reach, 2 * side },
        .left => .{ at[0] - blow.reach, at[1] - side - 4, blow.reach, 2 * side },
        .down => .{ at[0] - side, at[1], 2 * side, deep },
        .up => .{ at[0] - side, at[1] - deep, 2 * side, deep },
    };
}

/// from upright, two levels up, a small one under him keeps its last sliver at most
pub fn bite(
    self: *const Claws,
    context: Context,
    base: u16,
    mob: ?usize,
    _: @Vector(2, i32),
) Bite {
    const scene = context.scene;
    const sound = self.din.hit_id(scene.player.move, scene.player.gain);
    const i = mob orelse return .{ .damage = base, .sound = sound };
    const breaks = scene.player.move == fight_form_wolf_claws.high_fall and
        scene.player.gain > 0 and scene.mobs.row(i).heft == .small;
    const damage = if (breaks) @max(base, scene.mobs.hp[i]) else base;
    return .{ .damage = damage, .sound = sound };
}

/// each blow that goes in leaves a claw, from the second level on it slows
pub fn cut(self: *Claws, context: Context, blow: Blow) void {
    const scene = context.scene;
    self.awake = true;
    if (!blow.went_in) return;
    const player = scene.player;
    self.level = player.gain;
    self.traces.gash(scene, blow.mob, cut_of(player.move), player.dir == .left);
    if (!scene.mobs.alive(blow.mob)) return;
    const carrier: Status.Carrier = .mob(blow.mob);
    if (self.tearing[blow.mob] == 0) {
        _ = scene.statuses.inflict(blow.mob, .clawed, fight_form_wolf_claws.claws_most, 1);
        const count = scene.statuses.stacks(carrier, .clawed);
        self.din.stays(count);
        if (count == fight_form_wolf_claws.claws_most) {
            self.tearing[blow.mob] = tear_ticks;
        }
    }
    const slows = Status.max_for(scene.mobs.kind[blow.mob], .slow);
    if (player.gain > 0) _ = scene.statuses.inflict(blow.mob, .slow, slows, player.gain);
}

fn cut_of(move: combat.Move) Fx.Move {
    return switch (fight_form_wolf_claws.act_of(move) orelse .low) {
        .low, .sinks => .cut_low,
        .mid => .cut_mid,
        .top => .cut_top,
        .rakes => .cut_last,
        .rears => .cut_swat,
        .low_fall, .half_fall, .high_fall => .cut_fall,
    };
}

pub fn step(self: *Claws, context: Context, _: ?[4]i32) void {
    const scene = context.scene;
    const player = scene.player;
    const fights = context.held == .claws and player.mode == .attack;
    if (fights) self.acts(scene) else self.seen = null;
    if (context.held == .claws) self.din.step(scene);
    if (!self.awake) return;
    self.traces.step();
    for (&self.flung) |*claw| claw.age +|= 1;
    for (&self.tearing, 0..) |*left, i| if (left.* > 0) self.tear(scene, i, left);
}

fn acts(self: *Claws, scene: Scene) void {
    const player = scene.player;
    const move = player.move;
    const ticks = player.mode_ticks;
    if (self.seen) |last| if (last.move == move and last.ticks == ticks) return;
    self.seen = .{ .move = move, .ticks = ticks };
    ClawsDin.moves(scene, move, ticks);
    if (move == fight_form_wolf_claws.rears) {
        const swat = fight_form_wolf_claws.swat_at(ticks, player.gain) orelse return;
        // each swat may meet everybody anew
        if (swat.tick == 0) scene.swing.* = .{};
        return;
    }
    const blow = fight_form_wolf_claws.blow_at(move, ticks, player.gain) orelse return;
    if (blow.at == ticks) self.lands(scene, move);
}

// what the blow does to the ground, whoever it meets
fn lands(self: *Claws, scene: Scene, move: combat.Move) void {
    self.awake = true;
    const player = scene.player;
    const feet = player.feet_middle();
    if (fight_form_wolf_claws.falls_in(move)) {
        const height = fight_form_wolf_claws.fall_height(move);
        const at = feet + fixed.from_px(
            player.dir.way() * @as(@Vector(2, i32), @splat(fall_ahead)),
        );
        ClawsDin.falls(scene, height);
        const pressed = ([3]Fx.Move{ .pressed0, .pressed1, .pressed2 })[height];
        self.traces.leave(scene, .{ .strip = pressed, .at = at });
        if (height > 0) self.traces.leave(scene, .{
            .strip = if (height == 1) .horns1 else .horns2,
            .at = at,
            .up = 2,
        });
        scene.parts.burst(.clod, at, 1, fall_clods[height], 1.3, 2);
        system_fx_particle.kick_up_ground(
            scene.parts,
            scene.wetness,
            at,
            0,
            std.math.pi,
            4,
        );
        scene.juice.shake = @max(scene.juice.shake, @as(u8, @intCast(6 + 4 * height)));
        return;
    }
    const furrow: Fx.Move = switch (fight_form_wolf_claws.act_of(move) orelse return) {
        .low => .furrow_low,
        .top => .furrow_top,
        .rakes => .furrow_last,
        .mid, .sinks, .rears, .low_fall, .half_fall, .high_fall => return,
    };
    self.traces.lie(scene, furrow, feet, player.dir);
}

// a breath after the fifth they work loose, then all of them are out at once
fn tear(self: *Claws, scene: Scene, i: usize, left: *u8) void {
    if (!scene.mobs.alive(i)) {
        left.* = 0;
        return;
    }
    left.* -= 1;
    scene.mobs.pin(i, left.*);
    const middle = scene.mobs.middle(i);
    const foot = scene.mobs.foot_y(i);
    const high = @divTrunc(foot - middle[1], fixed.one);
    if (left.* > 0) {
        if (left.* == loosens_at) ClawsDin.say_from(scene, "loose", self.level, middle);
        if (left.* <= loosens_at and left.* % 4 == 0) {
            const from = scene.player.feet_middle();
            system_fx_particle.spark_off(scene.parts, middle, foot, from, 2);
        }
        return;
    }
    scene.statuses.drop(.mob(i), .clawed);
    ClawsDin.say_from(scene, "torn", self.level, middle);
    for (0..fight_form_wolf_claws.claws_most) |nth| {
        self.flung[self.next_flung] = .{
            .at = .{ middle[0], foot },
            .high = high,
            .nth = @intCast(nth),
            .level = self.level + 1,
            .age = 0,
        };
        self.next_flung = (self.next_flung + 1) % flung_most;
    }
    self.traces.gash(scene, i, .torn, false);
    self.traces.gash(scene, i, .torn, true);
    if (self.level == 2) self.traces.gash(scene, i, .torn_up, false);
    var near: usize = 0;
    while (near < scene.mobs.n) : (near += 1) {
        if (near == i or !scene.mobs.alive(near)) continue;
        if (fixed.within(scene.mobs.middle(near), middle, shove_px * fixed.one)) {
            _ = scene.mobs.stagger(near, middle);
        }
    }
    const from = scene.player.feet_middle();
    const harm = fight_form_wolf_claws.torn_harm[self.level];
    _ = fight_hit.hit_mob(scene, i, .big, harm, 3, from, null);
}

test {
    _ = @import("test_claws.zig");
}
