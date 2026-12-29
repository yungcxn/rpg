//! the saber's wheel out of a dash: he rolls ahead as the saw, over small foes, against a big one

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Shots = @import("../../../entity/Shots.zig");
const fight_form_cyborg_saber = @import("../../../fight/form/cyborg/saber.zig");
const bite_ticks = @import("../../../art/form/cyborg/saber/bite_ticks.zig");
const Context = @import("../Context.zig");
const Staff = @import("../Staff.zig");
const point = @import("../point.zig");
const biting = @import("biting.zig");
const Saber = @import("../Saber.zig");
const LiveWire = @import("LiveWire.zig");
const fight_hit = @import("../../fight/hit.zig");

const SawRoll = @This();

// ticks it has turned, px it has gone
beat: u16 = 0,
gone: f32 = 0,
part: f32 = 0,
// whom it has under its rim, the bites so far, ticks to the next one
prey: ?point.Target = null,
bitten: u8 = 0,
next: u16 = 0,
through: Shots.Struck = .empty,
// ticks since a big one threw it off, how long that takes
off: u16 = 0,
off_ticks: u16 = 0,
// the tick it began to grind on a big one's front, null: it does not
ground_from: ?u32 = null,

/// px it rolls, pressed and held; the first level stays on the first small one it meets
const far_px = [2]f32{ 42, 64 };
const free_step = 1.9;
/// over a small one between two bites, while the world stands for each it does not go on: so fast
const over_step = 3.4;
/// what that costs of its way
const over_costs = 0.9;
const rim_from = -8;
const rim_to = 17;
const rim_side = 10;
/// px it rides over a small one, a big one throws it up: pressed, held, held at the last level
const ride_up = 7;
const off_up = [3]f32{ 13, 18, 36 };
const off_px = [3]i32{ 8, 8, 12 };
const passes_px = 36;
/// ticks before he is down again the wind of it is heard
const drops_ticks = 6;
/// px over the ground its middle turns
pub const middle_px = 14;
/// ticks one he went over is down, or it claws him from behind as he lands
const passed_ticks = 50;
/// px a big one is ground back: a push each so many ticks
const ground_beat = [2]u16{ 5, 3 };
/// px from one cut in the grass to the next where its rim runs
const rut_px = 12;

fn full(saber: *const Saber) usize {
    return @intFromBool(saber.notch == bite_ticks.full_notch);
}

pub fn winds(_: *SawRoll, saber: *Saber, context: Context) void {
    if (context.scene.player.mode_ticks < bite_ticks.winds) return;
    saber.goes_on(context, fight_form_cyborg_saber.rolls);
}

pub fn rolls(self: *SawRoll, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    self.beat += 1;
    // the body's quarters are the ticks of its move
    player.mode_ticks = self.beat / 2 % 4;
    if (self.off_ticks > 0) return self.flies_off(saber, context);
    self.meets(context);
    if (self.prey) |target| {
        self.saws(saber, context, target);
    } else self.goes(saber, context, free_step, free_step);
    const rides = self.prey != null and !point.stops(scene, self.prey.?);
    saber.lift += ((if (rides) @as(f32, ride_up) else 1) - saber.lift) * 0.4;
}

fn meets(self: *SawRoll, context: Context) void {
    if (self.prey != null) return;
    const scene = context.scene;
    const box = Staff.ahead_of(scene.player, rim_from, rim_to, rim_side);
    fight_hit.hit_objects(scene, box, .light);
    self.prey = biting.in_reach(scene, box, scene.player.dir, self.through) orelse return;
    self.bitten = 0;
    self.next = 0;
}

fn goes(self: *SawRoll, saber: *Saber, context: Context, step: f32, costs: f32) void {
    const scene = context.scene;
    const player = scene.player;
    self.part += step;
    const whole = @floor(self.part);
    self.part -= whole;
    if (@divFloor(self.gone, rut_px) != @divFloor(self.gone + costs, rut_px)) {
        biting.marks_feet(saber, scene, .rut);
    }
    self.gone += costs;
    const was = player.pos;
    biting.goes(scene, @intFromFloat(whole));
    const walled = whole > 0 and @reduce(.And, was == player.pos);
    if (walled or self.gone >= far_px[full(saber)]) {
        saber.goes_on(context, fight_form_cyborg_saber.splits);
    }
}

fn saws(self: *SawRoll, saber: *Saber, context: Context, target: point.Target) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    if (target == .mob and !scene.mobs.alive(target.mob)) return self.leaves(target);
    const big = point.stops(scene, target);
    // under the rim it neither rolls up nor away
    if (!big) biting.holds_at(scene, target.mob, scene.mobs.feet(target.mob), 0);
    const own = beat_of(saber, big);
    // held at the first level it stays for twice as many
    const sticks = !big and gain == 0;
    const count: usize = if (sticks and full(saber) == 1) 6 else own.len + 1;
    if (self.next > 0) {
        self.next -= 1;
        if (big) return self.grinds(saber, context, target);
        return if (!sticks and self.bitten > 0) self.goes(saber, context, over_step, over_costs);
    }
    const last = self.bitten + 1 == count;
    const harm = biting.harm_of(saber, &fight_form_cyborg_saber.wheel_harm[gain]);
    const ground = [2]u16{
        fight_form_cyborg_saber.grind_harm.tap, fight_form_cyborg_saber.grind_harm.full,
    };
    const small = if (big) ground[full(saber)] else harm.small;
    biting.strikes(saber, context, target, .{
        // what it throws out behind him has had the chop's share
        .harm = if (last and !big and !sticks) harm.last else small,
        .poise = if (last and big) biting.breaking else 1,
        .weight = if (last) .heavy else .light,
        // a big one throws sparks: its star is the chop's
        .kind = if (last and !big) .last else .bite,
        .tip = rim_to,
    });
    if (last and !big) saber.wire.ends(false) else saber.wire.bites(self.bitten);
    saber.nth = self.bitten;
    saber.fed +|= 1;
    saber.feeds(scene, true, false);
    self.next = own[@min(self.bitten, own.len - 1)];
    self.bitten += 1;
    if (big and self.ground_from == null) self.ground_from = scene.tick;
    if (!last) return;
    if (big) return self.thrown_off(saber, context, target);
    self.leaves(target);
    if (!sticks) {
        // out from under the wheel, behind him
        return biting.throw(saber, context, @intCast(target.mob), .{
            .px = 26,
            .up = 14,
            .ticks = 30,
            .over_him = true,
        });
    }
    biting.keeps_down(scene, target.mob, passed_ticks);
    // held it goes over to the other side, pressed it opens on top of it
    if (full(saber) == 0) return saber.goes_on(context, fight_form_cyborg_saber.splits);
    self.gone = far_px[1] - passes_px;
}

fn beat_of(saber: *const Saber, big: bool) []const u16 {
    if (!big) return &bite_ticks.teeth;
    return if (full(saber) == 1) &bite_ticks.grind_full else &bite_ticks.grind_tap;
}

fn leaves(self: *SawRoll, target: point.Target) void {
    self.through.set(point.bit(target));
    self.prey = null;
    self.next = 0;
}

fn grinds(self: *SawRoll, saber: *Saber, context: Context, target: point.Target) void {
    const scene = context.scene;
    const beats = if (full(saber) == 1)
        self.beat % ground_beat[1]
    else
        self.beat % ground_beat[0];
    if (target != .mob or beats != 0) return;
    const i = target.mob;
    if (!scene.mobs.reeling(i)) return;
    const way = scene.player.dir.way() * @as(@Vector(2, i32), @splat(fixed.one));
    biting.holds_at(scene, i, scene.mobs.feet(i) + way, fixed.one);
    biting.goes(scene, 1);
}

fn thrown_off(self: *SawRoll, saber: *Saber, context: Context, target: point.Target) void {
    const scene = context.scene;
    self.leaves(target);
    self.off_ticks = bite_ticks.off[self.case(saber, context)];
    const feet = fixed.px_float(scene.player.feet_middle());
    saber.leave(scene, .{
        .kind = .thrown_off,
        .at = .{ feet[0], feet[1] - middle_px },
        .ground = feet[1],
        .size = @floatFromInt(scene.tick - (self.ground_from orelse scene.tick)),
    });
    LiveWire.say(scene, "off", 0);
    self.ground_from = null;
    if (target == .mob) biting.keeps_down(scene, target.mob, self.off_ticks + 24);
}

// pressed, held, held at the last level
fn case(_: *const SawRoll, saber: *const Saber, context: Context) usize {
    if (full(saber) == 0) return 0;
    return if (context.scene.player.gain == 2) 2 else 1;
}

fn flies_off(self: *SawRoll, saber: *Saber, context: Context) void {
    const which = self.case(saber, context);
    self.off += 1;
    const now: i32 = self.off;
    const all: i32 = self.off_ticks;
    const back: f32 = @floatFromInt(off_px[which]);
    const each = 1 / @as(f32, @floatFromInt(all));
    const share = @as(f32, @floatFromInt(now)) * each;
    // a hair over: a share that is a whole px is not cut to the one below
    const gone: i32 = @intFromFloat(back * (share - each) + 0.001);
    const goes_now: i32 = @intFromFloat(back * share + 0.001);
    // never farther than the chop he comes down with reaches
    const gain = context.scene.player.gain;
    const reach = bite_ticks.reach(gain, bite_ticks.chop_grown(gain, saber.notch));
    const near = biting.ahead(context.scene, reach + goes_now) orelse 0;
    if (near + goes_now - gone <= reach) biting.goes(context.scene, gone - goes_now);
    saber.lift = off_up[which] * 4 * share * (1 - share);
    if (self.off_ticks - self.off == drops_ticks) LiveWire.say(context.scene, "fall", 0);
    if (self.off < self.off_ticks) return;
    saber.lift = 0;
    saber.goes_on(context, fight_form_cyborg_saber.splits);
}

/// the wheel opens into a chop; held at the last level a longer one that bites twice
pub fn splits(_: *SawRoll, saber: *Saber, context: Context) void {
    const scene = context.scene;
    const player = scene.player;
    const gain = player.gain;
    saber.lift = @max(0, saber.lift - 3);
    const twice = bite_ticks.bites_twice(gain, saber.notch);
    const ticks = player.mode_ticks;
    const last = !twice or ticks == bite_ticks.again;
    if (ticks != 0 and !(twice and last)) return;
    if (ticks == 0) LiveWire.say(scene, "stop", 0);
    const long = bite_ticks.chop_grown(gain, saber.notch);
    const met = biting.bites(saber, context, .{
        .tip = bite_ticks.reach(gain, long),
        .harm = biting.harm_of(saber, &fight_form_cyborg_saber.wheel_harm[gain]),
        .poise = biting.breaking,
        .weight = .big,
    }, last);
    if (!last) return;
    if (met > 0) saber.wire.ends(full(saber) == 1);
    biting.marks_soil(saber, scene, bite_ticks.sits(gain, long));
    biting.throws(saber, context, .{ .px = 26, .up = 10, .ticks = 28 });
}

test "every way a big one throws it has its own height" {
    for (off_up[0..2], off_up[1..]) |low, high| try std.testing.expect(high > low);
}
