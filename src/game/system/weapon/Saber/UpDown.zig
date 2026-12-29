//! the saber's rise after the light chain: up with the foe, down on it; back off a big one's guard

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Mixer = @import("engine:audio/Mixer.zig");
const fight_form_cyborg_saber = @import("../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");
const Scene = @import("../../Scene.zig");
const Context = @import("../Context.zig");
const Player = @import("../../../Player.zig");
const Shots = @import("../../../entity/Shots.zig");
const Staff = @import("../Staff.zig");
const foe = @import("../foe.zig");
const point = @import("../point.zig");
const biting = @import("biting.zig");
const Saber = @import("../Saber.zig");
const LiveWire = @import("LiveWire.zig");
const fight_hit = @import("../../fight/hit.zig");

const UpDown = @This();

// whom he met: every bite strikes it as long as the blade is in it
met: ?point.Target = null,
// the small one on the blade, px it is over the ground: only one a hand can hold
carried: ?u8 = null,
carried_up: f32 = 0,
// the big one whose guard he tears up, or the dummy: he goes back from it
wall: ?point.Target = null,
back: bool = false,
// he turned to one that lies a little aside of his way
turned: bool = false,
// somebody lay under him as he fell: only then he goes over it and steps off again
over_one: bool = false,

const Fall = bite_ticks.Fall;
/// px he gets off the ground: pressed, held
const thrown_high = [2]f32{ 5, 11 };
const carried_high = [2]f32{ 11, 19 };
const over_high = 35;
const back_high = [2]f32{ 19, 21 };
const back_px = 14;
const perch: f32 = 12;
/// px the small one is ahead of him on the blade, how far over the fist
const held_px = 21;
const over_fist = 20;
/// px his fist is ahead of his feet from the side, how high one hangs whose middle is on a level
/// blade: beside him, while it still swings up before him lower, his face stays free
const fist_px = 0;
const level_up = 13;
/// he stands taller as he is seen from before
const from_before = 7;
const before_up = 2;
/// px of blade to it: as he lifts it, how much of the point is past it
const hangs_px = 24;
const past_px = 4;
const lunge_px = 9;
/// px to each side he finds whom he lifts, one the lance threw over him
const side_px = [2]i32{ 10, 20 };
/// ticks of his crouch in which he still turns
const turns_until = 16;
const steps_off = 10;
/// px a tick he goes over the one he falls on
const over_step = 2;
/// a big one's foot: px ahead of where he comes down
const foot_far = 40;
const drawn_step = 4 * fixed.one;
// lighter than a shell on its back
const own_feet = Mixer.pitch_of(4);

fn full(saber: *const Saber) usize {
    return @intFromBool(saber.notch == bite_ticks.full_notch);
}

pub fn rises(self: *UpDown, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const own = bite_ticks.rise.of(gain, saber.notch);
    const ticks = player.mode_ticks;
    const tip = biting.reach_of(saber, player);
    if (ticks < own[0]) {
        if (ticks < turns_until and saber.notch == 0 and saber.turns_to_thrown(scene)) {
            self.turned = true;
        }
        if (ticks + 1 == own[0]) {
            biting.steps_in(scene, lunge_px);
        }
        return;
    }
    if (ticks == own[0]) {
        self.meets(scene, tip);
        biting.marks_feet(saber, scene, .leaps);
    }
    self.follows(saber, scene);
    if (saber.nth < own.len) self.bites(saber, context, own);
    const high = if (gain == 0) thrown_high[full(saber)] else carried_high[full(saber)];
    // a big one holds his blade down until its guard gives
    if (self.wall == null and ticks <= bite_ticks.rise.slot + 2) {
        saber.lift += (high - saber.lift) * 0.22;
    } else saber.lift = @max(0, saber.lift - 1.3);
    if (self.carried != null) {
        const swings = saber.nth < own.len;
        const across: f32 = if (swings) before_up else level_up;
        const over = if (upright(player)) across else over_fist;
        self.carried_up += (saber.lift + over - self.carried_up) * 0.4;
    }
    if (saber.nth < own.len) return;
    if (self.back) return saber.goes_on(context, fight_form_cyborg_saber.falls);
    if (gain > 0 and ticks == bite_ticks.rise.slot + 1) {
        saber.goes_on(context, fight_form_cyborg_saber.falls);
    }
}

// from before and behind the blade lies level across his way
fn upright(player: *const Player) bool {
    return player.dir == .up or player.dir == .down;
}

const Hung = struct { feet: @Vector(2, i32), up: f32 };

// where one hangs so far out on a blade that stands `way`: from the side as high as it points, from
// before and behind it goes to his left, his face stays free
fn hung(player: *const Player, way: [2]f32, long: f32) Hung {
    const level = upright(player);
    const along = way[0] * long + @as(f32, if (level) 0 else fist_px);
    const aside = if (level) -way[1] * long else 0;
    const ahead = player.dir.ahead();
    const off = [2]f32{ ahead[0] * along + aside, ahead[1] * along };
    const over: f32 = switch (player.dir) {
        .right, .left => way[1] * long,
        .down => from_before,
        .up => 0,
    };
    return .{ .feet = player.feet_middle() + fixed.from_floats(off), .up = level_up + over };
}

fn box_of(self: *const UpDown, player: *const Player, tip: i32) [4]i32 {
    return Staff.ahead_of(player, -2, tip, side_px[@intFromBool(self.turned)]);
}

// the one straight before him; a big one is never lifted
fn meets(self: *UpDown, scene: Scene, tip: i32) void {
    const box = self.box_of(scene.player, tip);
    const nearest = biting.in_reach(scene, box, scene.player.dir, .empty) orelse return;
    const target = before_him(scene, box) orelse nearest;
    self.met = target;
    if (point.stops(scene, target)) self.wall = target else self.carried = @intCast(target.mob);
}

// in a crowd one stands at his heels as well: no blade lifts it
fn before_him(scene: Scene, box: [4]i32) ?point.Target {
    var passed: Shots.Struck = .empty;
    while (biting.in_reach(scene, box, scene.player.dir, passed)) |target| {
        if (biting.distance(scene, target) > 0) return target;
        passed.set(point.bit(target));
    }
    return null;
}

// whom the next bite strikes: one no hand holds as long as it is before the blade
fn struck(self: *const UpDown, scene: Scene, tip: i32) ?point.Target {
    const target = self.met orelse return null;
    if (!point.stands(scene, target)) return null;
    if (self.carried != null or self.wall != null) return target;
    const box = self.box_of(scene.player, tip);
    return if (point.meets(scene, target, box)) target else null;
}

// it goes where the blade goes, as long as it can be held at all
fn follows(self: *UpDown, saber: *const Saber, scene: Scene) void {
    const mob = self.carried orelse return;
    if (!scene.mobs.alive(mob)) return self.drops(scene);
    const player = scene.player;
    const turns = &bite_ticks.lifted[@min(1, player.gain)];
    const last = saber.nth >= bite_ticks.rise.of(player.gain, saber.notch).len;
    const way = if (last) bite_ticks.let_out else turns[@min(3, saber.nth -| 1)];
    const to = if (upright(player))
        hung(player, way, hangs_px).feet
    else
        player.feet_middle() + player.dir.way() * @as(@Vector(2, i32), @splat(held_px * fixed.one));
    biting.holds_at(scene, mob, to, drawn_step);
    const off = scene.mobs.feet(mob) - to;
    const near = fixed.within(off, .{ 0, 0 }, 24 * fixed.one);
    if (!scene.mobs.reeling(mob) or !near) self.drops(scene);
}

/// the way the blade took it is over: it drops where it is, it is not flung
pub fn lets_fall(self: *const UpDown, scene: Scene) void {
    const mob = self.carried orelse return;
    if (scene.mobs.alive(mob) and scene.mobs.reeling(mob)) scene.mobs.aim[mob] = .{ 0, 0 };
}

fn drops(self: *UpDown, scene: Scene) void {
    self.lets_fall(scene);
    if (self.carried) |mob| foe.wind(scene, mob, 12);
    self.carried = null;
    self.carried_up = 0;
}

fn bites(self: *UpDown, saber: *Saber, context: Context, own: []const u16) void {
    const scene = context.scene;
    const player = scene.player;
    const end = own.len - 1;
    const last = saber.nth == end;
    const at = if (last) bite_ticks.rise.slot else own[saber.nth];
    if (player.mode_ticks != at) return;
    const harm = biting.harm_of(saber, &fight_form_cyborg_saber.rise_harm[player.gain]);
    const tip = biting.reach_of(saber, player);
    fight_hit.hit_objects(scene, self.box_of(player, tip), .light);
    const target = self.struck(scene, tip);
    if (target) |met| {
        biting.strikes(saber, context, met, .{
            .harm = if (last) harm.last else harm.small,
            .poise = if (last) biting.breaking else 1,
            .weight = if (last) .big else .light,
            .kind = if (last) .last else .bite,
        });
        // the way down goes on with it
        if (last and player.gain == 0) {
            saber.wire.ends(full(saber) == 1);
        } else saber.wire.bites(saber.fed);
        saber.fed +|= 1;
    }
    saber.feeds(scene, target != null, last);
    saber.nth += 1;
    if (saber.nth == end) player.mode_ticks += bite_ticks.rise.slot - own[end];
    if (!last) return;
    if (self.wall) |wall| {
        self.back = true;
        if (wall == .mob) biting.stands_open(scene, wall.mob, Fall.lands + 20);
        const feet = fixed.px_float(point.ground(scene, wall));
        saber.leave(scene, .{ .kind = .rip, .at = .{ feet[0], feet[1] - 24 }, .ground = feet[1] });
        LiveWire.say(scene, "rip", 0);
    }
    if (player.gain > 0) return;
    const thrown = self.carried orelse return;
    const up = self.carried_up;
    self.carried = null;
    self.carried_up = 0;
    biting.throw(saber, context, thrown, .{
        .px = 72,
        .from = up,
        .up = 8,
        .ticks = 34,
        .harm = harm.last / 2,
    });
}

pub fn falls(self: *UpDown, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const ticks = player.mode_ticks;
    if (ticks == 0) self.over_one = self.carried != null;
    if (self.back) {
        // never farther than its foot can be nailed from
        const near = biting.distance(scene, self.wall.?) + 2 <= foot_far;
        const leaps = ticks > 0 and ticks <= Fall.over;
        if (leaps and near) goes_shared(scene, -back_px, ticks, Fall.over);
    } else if (ticks > 0 and ticks <= Fall.over) self.over_it(scene);
    const top: f32 = if (self.back) back_high[full(saber)] else over_high;
    if (ticks <= Fall.over) {
        saber.lift += (top - saber.lift) * 0.35;
    } else if (ticks < Fall.lands) {
        const share = @as(f32, @floatFromInt(ticks - Fall.over)) / (Fall.lands - Fall.over);
        const low = if (self.back) 0 else self.perched(ticks);
        saber.lift = low + (top - low) * (1 - share * share);
    } else saber.lift = if (self.back) 0 else self.perched(ticks);
    if (ticks == 1 and self.back) biting.marks_feet(saber, scene, .leaps);
    if (ticks == Fall.over) LiveWire.say(scene, "fall", 0);
    if (ticks == Fall.lands) biting.marks_feet(saber, scene, .lands);
    // no blade goes down with him: his own feet
    if (ticks == Fall.lands and player.gain == 0) {
        LiveWire.heard(scene, "thud", fixed.px_float(player.feet_middle()), own_feet);
    }
    self.lies(scene, ticks);
    if (ticks >= Fall.lands) self.nails(saber, context);
    if (self.back or ticks < Fall.levers) return;
    if (ticks == Fall.levers and self.carried != null and saber.notch == bite_ticks.full_notch and
        player.gain == 2) return saber.goes_on(context, fight_form_cyborg_saber.hammers);
    const lever = Fall.torn - Fall.levers;
    if (ticks < Fall.torn) {
        if (self.over_one) goes_shared(scene, -steps_off, ticks + 1 - Fall.levers, lever);
        return;
    }
    if (ticks == Fall.torn) {
        self.drops(scene);
        biting.marks_feet(saber, scene, .torn);
        if (saber.fed > 0) LiveWire.say(scene, "tear", 0) else LiveWire.say(scene, "soil", 1);
    }
}

// px his feet are on the belly of the small one under him, till he steps off
fn perched(self: *const UpDown, ticks: u32) f32 {
    if (self.carried == null or ticks >= Fall.torn) return 0;
    if (ticks <= Fall.levers) return perch;
    return perch * @as(f32, @floatFromInt(Fall.torn - ticks)) / (Fall.torn - Fall.levers);
}

// `px` of his way over `ticks`, the tick `nth` of it from 1
fn goes_shared(scene: Scene, px: i32, nth: u32, comptime ticks: u32) void {
    const now: i32 = @intCast(nth);
    const all = @as(i32, ticks);
    biting.goes(scene, @divTrunc(px * now, all) - @divTrunc(px * (now - 1), all));
}

// until he is over the one that lies there; nobody: he falls where he stands
fn over_it(self: *const UpDown, scene: Scene) void {
    const far = biting.distance(scene, .{ .mob = self.carried orelse return });
    if (far > 0) biting.goes(scene, @min(over_step, far));
}

// it falls off the blade on its back, before his feet, and stays under him
fn lies(self: *UpDown, scene: Scene, ticks: u32) void {
    const mob = self.carried orelse return;
    const falls_on = self.carried_up > 0;
    self.carried_up = @max(0, self.carried_up - 3);
    if (!scene.mobs.alive(mob)) return self.drops(scene);
    if (falls_on and self.carried_up == 0) LiveWire.say(scene, "thud", 0);
    // as far ahead as he still goes
    const goes: i32 = @intCast(over_step * (Fall.over -| ticks));
    const far = std.math.clamp(biting.distance(scene, .{ .mob = mob }), 0, goes);
    const under = scene.player.feet_middle() + scene.player.dir.way() *
        @as(@Vector(2, i32), @splat(far * fixed.one));
    const slips = upright(scene.player) and ticks <= Fall.over;
    biting.holds_at(
        scene,
        mob,
        if (slips) under else scene.mobs.feet(mob),
        if (slips) drawn_step else 0,
    );
    if (!scene.mobs.reeling(mob)) return self.drops(scene);
    if (ticks == 0) foe.wind(scene, mob, Fall.total);
}

fn nails(self: *UpDown, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    const own = self.nail_ticks(saber);
    // the first level has no way down on a foe: he only comes to stand again
    if (gain == 0 or saber.nth >= own.len or player.mode_ticks != own[saber.nth]) return;
    const last = saber.nth + 1 == own.len;
    const harm = biting.harm_of(saber, &fight_form_cyborg_saber.nail_harm[gain]);
    const how: biting.Strike = .{
        .harm = if (last) harm.last else harm.small,
        .poise = if (last) biting.breaking else 1,
        .weight = if (last) .big else .light,
        .kind = if (last) .last else .bite,
    };
    if (saber.nth == 0) biting.marks_feet(saber, scene, .soil);
    var met = false;
    if (self.back) {
        const wall = self.wall.?;
        if (point.stands(scene, wall) and biting.distance(scene, wall) <= foot_far) {
            met = true;
            biting.strikes(saber, context, wall, how);
            const ticks = bite_ticks.pinned[full(saber)];
            if (wall == .mob) {
                biting.stands_open(scene, wall.mob, ticks);
                if (last) saber.pins.nail(saber, scene, wall.mob, ticks);
            }
        }
    } else {
        const box = Staff.ahead_of(player, -10, 16, 10);
        var passed: @TypeOf(saber.struck) = .empty;
        while (biting.in_reach(scene, box, player.dir, passed)) |target| {
            passed.set(point.bit(target));
            met = true;
            biting.strikes(saber, context, target, how);
        }
    }
    const lies_there = self.carried != null and scene.mobs.alive(self.carried.?);
    const hammers_on = lies_there and gain == 2;
    if (met and last) {
        saber.wire.ends(full(saber) == 1 and !hammers_on);
    } else if (met) {
        saber.wire.bites(saber.fed);
    } else if (saber.nth == 0) LiveWire.say(scene, "soil", 0);
    saber.feeds(scene, met, last);
    saber.fed +|= @intFromBool(met);
    saber.nth += 1;
}

fn nail_ticks(self: *const UpDown, saber: *const Saber) []const u16 {
    if (!self.back) return &bite_ticks.nails;
    return if (full(saber) == 1) &bite_ticks.foot_full else &bite_ticks.foot_tap;
}

/// px a tick it goes with the point at most, ticks until it hangs there
const heave_step = 20 * fixed.one;
const heaves = 6;
const hammer_far = 46;
const hammer_side = 14;
const ring_far = 80;
const ring_side = 20;

/// held full at the last level: the nailed one goes over his head and down on the next
pub fn hammers(self: *UpDown, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const ticks = player.mode_ticks;
    if (ticks == 0) LiveWire.say(scene, "heave", 0);
    if (self.carried) |mob| if (ticks < bite_ticks.slam) {
        const long = bite_ticks.blades[player.gain] * biting.long_of(saber, player);
        const on = hung(player, bite_ticks.heaved[ticks], @floatCast(long - past_px));
        biting.holds_at(scene, mob, on.feet, heave_step);
        self.carried_up += (on.up - self.carried_up) * @as(f32, if (ticks < heaves) 0.5 else 1);
        if (!scene.mobs.reeling(mob)) self.drops(scene);
    };
    if (ticks == bite_ticks.slam) {
        self.lets_fall(scene);
        self.carried = null;
        self.carried_up = 0;
        const met = biting.bites(saber, context, .{
            .from = 2,
            .tip = hammer_far,
            .side = hammer_side,
            .harm = .{ .small = 0, .last = fight_form_cyborg_saber.slam_harm },
            .poise = biting.breaking,
            .weight = .big,
        }, true);
        if (met > 0) saber.wire.ends(true);
        biting.marks_soil(saber, scene, hammer_far);
        biting.throws(saber, context, .{ .px = 28, .up = 10, .ticks = 28 });
    }
    if (ticks == bite_ticks.ring) rings(saber, context);
}

// through the ground: small ones are thrown up, the big ones stand nailed
fn rings(saber: *Saber, context: Context) void {
    const scene = context.scene;
    const feet = fixed.px_float(scene.player.feet_middle());
    saber.leave(scene, .{ .kind = .ring, .at = feet, .ground = feet[1], .size = ring_far });
    LiveWire.say(scene, "ring", 0);
    const box = Staff.ahead_of(scene.player, 2, ring_far, ring_side);
    var hit: @TypeOf(saber.struck) = .empty;
    while (biting.in_reach(scene, box, scene.player.dir, hit)) |target| {
        hit.set(point.bit(target));
        const big = point.stops(scene, target);
        biting.hits(saber, context, target, .{
            .harm = fight_form_cyborg_saber.ring_harm,
            .poise = if (big) biting.breaking else 2,
            .weight = .light,
            .from = scene.player.feet_middle(),
        });
        switch (target) {
            .mob => |i| if (big) {
                saber.pins.nail(saber, scene, i, bite_ticks.pinned[1]);
                saber.wire.soon(scene, .rip, fixed.px_float(scene.mobs.feet(i)));
            } else biting.throw(saber, context, @intCast(i), .{ .px = 8, .up = 14, .ticks = 28 }),
            .dummy, .object => {},
        }
    }
}
