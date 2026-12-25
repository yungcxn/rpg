//! the imps' poses by what each does, the fire over their heads and on its way, their soot

const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_imp = @import("../../entity/mob/imp.zig");
const fight_mob_imp = @import("../../system/fight/mob/imp.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.imp);
const LooseFrame = posed.LooseOf(.imp);
const Stance = posed.Stance(.imp);
const End = fight_mob_imp.End;

pub const eye = [3]f32{ 16, 30, 20 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 10;
// his hands stay out so long after a throw
const reached_ticks = 14;
const leap_high = [entity_mob_imp.leap_ticks]u8{ 1, 3, 5, 6, 6, 5, 4, 2 };
const seat_high = [entity_mob_imp.seat_ticks]u8{ 2, 5, 8, 11, 13, 13, 11, 8, 4 };
const foot_to_foot = [_]u8{ 0, 1, 2, 2, 1, 0 };
const laughs = [_]u8{ 0, 1, 2, 1 };

pub fn stance(seen: MobSeen, i: usize) Stance {
    var stood = stands(seen, i);
    if (!entity_mob_imp.holds_fire(seen.mobs, i)) return stood;
    stood.low = if (seen.mobs.shield[i].hot()) over_great else over_fire;
    return stood;
}

// his bars stand over the fire he holds, not in it
const over_fire = -18;
const over_great = -26;

fn stands(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const lit = entity_mob_imp.holds_fire(mobs, i);
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const empty: Pose = if (steps) .walk2 else .walk1;
    const stood: Pose = if (lit) .wind else empty;
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = stood },
        .windup => .{ .pose = .wind, .dx = shiver },
        .lunge => .{ .pose = .hit },
        .recover => .{ .pose = recovers: {
            const reaches = mobs.timer[i] + reached_ticks > entity_mob_imp.throw.recover;
            break :recovers if (reaches) .hit else stood;
        } },
        .open, .stagger => .{ .pose = .catch_, .dx = shiver },
        .own => moves(seen, i, shiver),
        .down => .{ .pose = .walk1, .loose = ending(mobs, i) },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

fn moves(seen: MobSeen, i: usize, shiver: f32) Stance {
    const timer = seen.mobs.timer[i];
    return switch (entity_mob_imp.phase_of(seen.mobs, i)) {
        .hops => if (timer > 0 and timer <= leap_high.len)
            .{ .pose = .walk2, .high = leap_high[leap_high.len - timer] }
        else
            .{ .pose = .walk1 },
        .holds => .{ .pose = .wind, .high = foot_to_foot[seen.tick / 2 % foot_to_foot.len] },
        .passes => if (timer > entity_mob_imp.pass_after)
            .{ .pose = .wind, .dx = shiver }
        else
            .{ .pose = .hit },
        .waits => .{ .pose = .catch_ },
        .taunts => .{ .pose = .taunt, .high = laughs[seen.tick / 3 % laughs.len] },
        .burnt => sits: {
            const gone = entity_mob_imp.burnt_ticks -| timer;
            if (gone >= seat_high.len) break :sits .{ .pose = .burnt, .low = sits_low };
            break :sits .{ .pose = .catch_, .high = seat_high[gone] };
        },
        .lights => .{ .pose = .catch_, .dx = shiver },
        .bats => .{ .pose = .hit },
    };
}

// px his brow is lower as he sits
const sits_low = 8;
const blinks_from = 32;
const blinks_until = 38;

fn ending(mobs: *const Mobs, i: usize) LooseFrame {
    const gone = End.gone(mobs.timer[i]);
    if (gone >= End.ash) return .ash;
    const shut = gone >= blinks_from and gone < blinks_until;
    if (entity_mob_imp.burnt(mobs, i)) return if (shut) .sits_shut else .sits;
    return if (shut) .stands_shut else .stands;
}

const flames = [_]LooseFrame{ .fire1, .fire2, .fire3, .fire4 };
const greats = [_]LooseFrame{ .big1, .big2, .big3, .big4 };
const coals = [_]LooseFrame{ .coal1, .coal2 };
const flame_ticks = 4;
const over = 2 * key_bias.lit;

fn burning(great: bool, tick: u32) LooseFrame {
    const turning = tick / flame_ticks % flames.len;
    return if (great) greats[turning] else flames[turning];
}

/// the fire over his head, the spark in his hands
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (!mobs.alive(i)) return;
    const feet = posed.feet_at(mobs, i);
    if (entity_mob_imp.does(mobs, i, .lights)) {
        const coal = coals[seen.tick / flame_ticks % coals.len];
        return add_fire(sorted, coal, feet, spark_high);
    }
    if (!entity_mob_imp.holds_fire(mobs, i)) return;
    const stood = stance(seen, i);
    const great = mobs.shield[i].hot();
    const held: f32 = if (great) fight_mob_imp.great_high else fight_mob_imp.held_high;
    const at = [2]f32{ feet[0] + stood.dx, feet[1] };
    add_fire(sorted, burning(great, seen.tick), at, held + @as(f32, @floatFromInt(stood.high)));
}

const spark_high = 26;

fn add_fire(sorted: *Sorted, frame: LooseFrame, at: [2]f32, high: f32) void {
    sorted.add_keyed(cell.unlit(posed.loose(.imp, frame, at, high)), at[1] + over);
}

const flame_color = 0xff9038;
const fire_radius = 34;
const great_radius = 46;
const coal_radius = 12;
const soot_radius = 24;
const soot_high = 16;
const flicker_ticks = 5;

fn flickers(tick: u32) f32 {
    return @floatFromInt(tick / flicker_ticks % 3);
}

/// the fire over his head lights the ground by night
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    if (!mobs.alive(i)) return smoulders(mobs, i, feet, seen.tick);
    if (!entity_mob_imp.holds_fire(mobs, i)) return null;
    const radius: f32 = if (mobs.shield[i].hot()) great_radius else fire_radius;
    return .{
        .x = feet[0],
        .y = feet[1],
        .radius = radius - flickers(seen.tick),
        .color = flame_color,
        .height = fight_mob_imp.held_high,
    };
}

// what is left of him glows while the soot stands, so his eyes are seen by night
fn smoulders(mobs: *const Mobs, i: usize, feet: [2]f32, tick: u32) ?layout.Light {
    if (mobs.timer[i] == 0 or End.gone(mobs.timer[i]) >= End.ash) return null;
    return .{
        .x = feet[0],
        .y = feet[1],
        .radius = soot_radius - flickers(tick),
        .color = flame_color,
        .height = soot_high,
    };
}

/// the light of one of their things
pub fn light_of(
    things: *const Loose,
    k: usize,
    kind: Loose.Imp,
    tick: u32,
    at: [2]f32,
) ?layout.Light {
    const radius: f32 = switch (kind) {
        .passed, .hurled, .sent => fire_radius,
        .coal => coal_radius,
        // the first of the five lights for all
        .tongue => if (things.look[k] == 0) great_radius else return null,
    };
    return .{
        .x = at[0],
        .y = at[1],
        .radius = radius - flickers(tick),
        .color = flame_color,
        .height = 6 + fight_mob_imp.high_of(kind, things.age[k]),
    };
}

// a tongue of the blaze starts so much after the one before
const tongue_apart = 2;
const tongue_burns = 16;

/// one of their things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Imp,
    at: [2]f32,
) void {
    const age = things.age[k];
    const frame: LooseFrame = switch (kind) {
        .passed, .hurled, .sent => burning(false, age),
        .coal => coals[age / flame_ticks % coals.len],
        .tongue => tongue: {
            const from = tongue_apart * @as(u16, things.look[k]);
            if (age < from or age >= from + tongue_burns) return;
            const dies = age >= from + tongue_burns - flame_ticks;
            break :tongue burning(!dies, age + things.look[k]);
        },
    };
    add_fire(sorted, frame, at, fight_mob_imp.high_of(kind, age));
}
