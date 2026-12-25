//! the hellhound's poses by what he does, what sits on each of his necks, his heads on their own

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const mob_pack = @import("../../art/mob/pack.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_hellhound = @import("../../entity/mob/hellhound.zig");
const fight_mob_hellhound = @import("../../system/fight/mob/hellhound.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.hellhound);
const LooseFrame = posed.LooseOf(.hellhound);
const Stance = posed.Stance(.hellhound);
const End = fight_mob_hellhound.End;
const necks = entity_mob_hellhound.necks;

pub const eye = [3]f32{ 24, 42, 26 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{.walk1};

// his heads stand so much over the body his bars are put over
const heads_up = -12;
const gait = [_]Pose{ .run1, .run2, .run3 };
const gait_ticks = 4;
const amble_ticks = 14;
const leap_high = 12;
const lands_ticks = 10;
// his necks stay stretched so long after a shot
const recoils_ticks = 10;

pub fn stance(seen: MobSeen, i: usize) Stance {
    var stood = stands(seen, i);
    if (seen.mobs.alive(i)) stood.low = heads_up;
    return stood;
}

fn stands(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const thrown = mobs.strike(i).thrown;
    return switch (mobs.state[i]) {
        .patrol => .{ .pose = ambles: {
            const steps = mobs.walked[i] and seen.tick / amble_ticks % 2 == 1;
            break :ambles if (steps) .run3 else .walk1;
        } },
        .alert => .{ .pose = .walk1 },
        .chase => .{ .pose = runs: {
            if (!mobs.walked[i]) break :runs .walk1;
            break :runs gait[seen.tick / gait_ticks % gait.len];
        } },
        .windup => .{ .pose = .wind, .dx = shiver },
        .lunge => if (thrown) .{ .pose = .shoot } else springs(mobs, i),
        .recover => .{ .pose = recovers: {
            const gone = mobs.strike(i).recover -| mobs.timer[i];
            if (thrown) break :recovers if (gone < recoils_ticks) .shoot else .walk1;
            break :recovers if (gone < lands_ticks) .run3 else .walk1;
        } },
        .open, .stagger => .{ .pose = .wind, .dx = shiver },
        .own => switch (entity_mob_hellhound.phase_of(mobs, i)) {
            .hunts, .leapt => .{ .pose = .walk1 },
            .seared => .{ .pose = .wind, .dx = shiver },
            .swells => .{ .pose = .walk1, .dx = shiver },
        },
        .down => ending(End.gone(mobs.timer[i]), shiver),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

fn springs(mobs: *const Mobs, i: usize) Stance {
    const flight: i32 = entity_mob_hellhound.leap.active;
    const gone = flight - mobs.timer[i];
    const high = @divTrunc(4 * leap_high * gone * (flight - gone), comptime flight * flight);
    return .{ .pose = .run2, .high = @intCast(@max(0, high)) };
}

fn ending(gone: u16, shiver: f32) Stance {
    if (gone < End.bursts) return .{ .pose = .fall, .dx = shiver };
    return .{ .pose = .fall, .loose = .ribs };
}

// where a pose's necks end, px right and down of its feet: the upper, the low, the middle one
const Mounts = [necks][2]i32;
const mounts = std.EnumArray(mob_pack.Facing, [ends_of]Mounts).init(.{
    .right = .{
        .{ .{ 9, -25 }, .{ 15, -13 }, .{ 12, -23 } },
        .{ .{ 8, -26 }, .{ 14, -14 }, .{ 11, -24 } },
        .{ .{ 11, -29 }, .{ 17, -17 }, .{ 14, -27 } },
        .{ .{ 11, -24 }, .{ 17, -12 }, .{ 14, -22 } },
        .{ .{ -1, -26 }, .{ 6, -13 }, .{ 2, -22 } },
        .{ .{ 16, -26 }, .{ 21, -12 }, .{ 20, -20 } },
        .{ .{ 15, -14 }, .{ 19, -4 }, .{ 18, -9 } },
    },
    .down = .{
        .{ .{ 0, -28 }, .{ -10, -21 }, .{ 10, -21 } },
        .{ .{ 0, -29 }, .{ -10, -22 }, .{ 10, -22 } },
        .{ .{ 0, -32 }, .{ -11, -25 }, .{ 11, -25 } },
        .{ .{ 0, -29 }, .{ -10, -22 }, .{ 10, -22 } },
        .{ .{ 0, -29 }, .{ -9, -23 }, .{ 9, -23 } },
        .{ .{ 0, -21 }, .{ -10, -12 }, .{ 10, -12 } },
        .{ .{ 0, -15 }, .{ -12, -4 }, .{ 12, -4 } },
    },
    .up = .{
        .{ .{ 0, -33 }, .{ -10, -27 }, .{ 10, -27 } },
        .{ .{ 0, -34 }, .{ -10, -28 }, .{ 10, -28 } },
        .{ .{ 0, -37 }, .{ -10, -31 }, .{ 10, -31 } },
        .{ .{ 0, -34 }, .{ -10, -28 }, .{ 10, -28 } },
        .{ .{ 0, -29 }, .{ -9, -22 }, .{ 9, -22 } },
        .{ .{ 0, -37 }, .{ -10, -32 }, .{ 10, -32 } },
        .{ .{ 0, -25 }, .{ -11, -19 }, .{ 11, -19 } },
    },
});
// every pose but the last, dead, whose heads are drawn with it
const ends_of = @backingInt(Pose.dead);

// what sits on a neck: its frame, px off the neck's end, seen from the other side
const Worn = struct { frame: LooseFrame, off: [2]i32, flip: bool = false };
const Look = enum { open, shut, bud };

fn head_on(facing: mob_pack.Facing, which: usize, look: Look) Worn {
    return switch (facing) {
        .right => switch (look) {
            .open => .{ .frame = .open_r, .off = aside[which] },
            .shut => .{ .frame = .shut_r, .off = aside[which] },
            .bud => .{ .frame = .bud_r, .off = .{ -2, -5 } },
        },
        .down => switch (look) {
            .open => .{ .frame = .open_d, .off = fore[which] },
            .shut => .{ .frame = .shut_d, .off = fore[which] },
            .bud => .{ .frame = .bud_d, .off = .{ -3, -4 } },
        },
        .up => if (which == 0) switch (look) {
            .open => .{ .frame = .open_u, .off = .{ -4, -8 } },
            .shut => .{ .frame = .shut_u, .off = .{ -4, -8 } },
            .bud => .{ .frame = .bud_u, .off = .{ -3, -4 } },
        } else outer(which, look),
    };
}

const aside = [necks][2]i32{ .{ -3, -12 }, .{ -1, -5 }, .{ -1, -6 } };
const fore = [necks][2]i32{ .{ -5, -8 }, .{ -6, -7 }, .{ -4, -7 } };

// from behind the outer two look aside, in profile
fn outer(which: usize, look: Look) Worn {
    const left = which == 1;
    const x: i32 = if (left) 3 else -2;
    return switch (look) {
        .open => .{ .frame = .open_r, .off = .{ x, -8 }, .flip = left },
        .shut => .{ .frame = .shut_r, .off = .{ x, -8 }, .flip = left },
        .bud => .{ .frame = .bud_r, .off = .{ x, -5 }, .flip = left },
    };
}

const glows = [_]LooseFrame{ .glow1, .glow2 };
const glow_ticks = 4;
// the fire beats against the scars, sooner and sooner
const slow_from = 36;
const fast_from = 16;

fn worn(seen: MobSeen, i: usize, facing: mob_pack.Facing, which: usize) Worn {
    const mobs = seen.mobs;
    const stump: [2]i32 = if (facing == .right) .{ 1, 0 } else .{ 0, 0 };
    const glow = glows[(seen.tick / glow_ticks + which) % glows.len];
    return switch (entity_mob_hellhound.neck(mobs, i, which)) {
        .glows => .{ .frame = glow, .off = stump },
        .buds => head_on(facing, which, .bud),
        .shut => .{ .frame = if (beats(mobs, i, which)) glow else .scar, .off = stump },
        .whole => head_on(facing, which, if (bares_teeth(mobs, i, which)) .open else .shut),
    };
}

fn beats(mobs: *const Mobs, i: usize, which: usize) bool {
    if (!mobs.alive(i)) return true;
    if (!entity_mob_hellhound.does(mobs, i, .swells)) return false;
    const left = mobs.timer[i];
    const turn = left + 2 * which;
    if (left > slow_from) return turn % 16 < 2;
    return if (left > fast_from) turn % 8 < 2 else turn % 4 < 2;
}

fn bares_teeth(mobs: *const Mobs, i: usize, which: usize) bool {
    if (entity_mob_hellhound.aims_with(mobs, i)) |aims| return aims == which;
    return switch (mobs.state[i]) {
        .windup, .lunge => true,
        .chase => mobs.walked[i],
        .patrol, .alert, .recover, .stagger, .open, .own, .down => false,
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

/// his heads, or what is left of them, on his necks
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    const stood = stance(seen, i);
    if (stood.loose != null) return 0;
    const way = posed.drawn_way(mobs, i);
    const facing = posed.facing_of(way);
    const feet = posed.feet_at(mobs, i);
    const ends = mounts.get(facing)[@backingInt(stood.pose)];
    for (ends, out[0..necks], 0..) |end, *slot, which| {
        const has = worn(seen, i, facing, which);
        const x = feet[0] + @as(f32, @floatFromInt(end[0] + has.off[0]));
        const high: f32 = @floatFromInt(@as(i32, stood.high) - end[1] - has.off[1]);
        var drawn = posed.loose(.hellhound, has.frame, .{ x, feet[1] }, high);
        if (has.flip) drawn = posed.mirrored(drawn, x);
        if (way == .left) drawn = posed.mirrored(drawn, feet[0]);
        drawn.x += stood.dx;
        slot.* = if (has.frame == .glow1 or has.frame == .glow2) cell.unlit(drawn) else drawn;
    }
    return necks;
}

const glow_color = 0xff9038;
const glow_radius = 16;
const more_radius = 8;
const swell_radius = 44;
const flicker_ticks = 5;
const light_high = 22;

/// his open necks light the ground by night, the fire that finds no way out all the more
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const dying = !mobs.alive(i) and mobs.timer[i] > 0;
    const glow = entity_mob_hellhound.glowing(mobs, i);
    const swells = dying or entity_mob_hellhound.does(mobs, i, .swells);
    if (glow == 0 and !swells) return null;
    const flicker: f32 = @floatFromInt(seen.tick / flicker_ticks % 3);
    const wider = more_radius * @as(f32, @floatFromInt(glow));
    const radius: f32 = if (swells) swell_radius else glow_radius + wider;
    return .{
        .x = feet[0],
        .y = feet[1],
        .radius = radius - flicker,
        .color = glow_color,
        .height = light_high,
    };
}

const blinks_from = 46;
const shakes_ticks = 3;

/// a head on its own, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Hellhound,
    at: [2]f32,
) void {
    const age = things.age[k];
    const way = fight_mob_hellhound.snout_of(things, k).way;
    const high = fight_mob_hellhound.high_of(kind, age);
    const open = switch (kind) {
        .snout_flies, .snout_snaps => true,
        // up it bares its teeth, down it has them shut
        .snout_hops => age < 4,
        // it chatters before it snaps
        .snout_squats => age / shakes_ticks % 2 == 0,
        .snout_rests => false,
        .snout_dead => {
            if (age >= blinks_from and age / 2 % 2 == 0) return;
            const lies = posed.loose(.hellhound, .rest, at, 0);
            const shown = if (way == .left) posed.mirrored(lies, at[0]) else lies;
            return sorted.add_keyed(shown, at[1]);
        },
        .neck => return,
    };
    const frame: LooseFrame = switch (way) {
        .right, .left => if (open) .loose1_r else .loose2_r,
        .down => if (open) .loose1_d else .loose2_d,
        .up => if (open) .loose1_u else .loose2_u,
    };
    const drawn = posed.loose(.hellhound, frame, at, high);
    const shown = if (way == .left) posed.mirrored(drawn, at[0]) else drawn;
    sorted.add_keyed(shown, at[1] + key_bias.lit);
}
