//! the ogre's poses by what he does, the ground his club broke, his loose things

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const ease = @import("engine:ease.zig");
const fixed = @import("engine:fixed.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const fight_mob_ogre = @import("../../system/fight/mob/ogre.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");
const entity_mob_ogre = @import("../../entity/mob/ogre.zig");

const Stance = posed.Stance(.ogre);

pub const eye = [3]f32{ 16, 30, 32 };
/// the poses his bars stand over
pub const on_feet = [_]posed.PoseOf(.ogre){ .walk1, .walk2 };

const flail_ticks = 18;
// the club lies where it fell so long, then he lifts it
const lies_ticks = 26;
// px of him under the ground: to the belt as it holds him, then the whole of him
const belt = 16;
const whole = 72;
const falls_ticks = entity_mob_ogre.row.death;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const thrown = mobs.strike(i).thrown;
    const lies = timer + lies_ticks > mobs.strike(i).recover;
    const flails: posed.PoseOf(.ogre) = if (timer / flail_ticks % 2 == 0) .wind else .walk1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const step = seen.tick / entity_mob_ogre.step_ticks % 2 == 1;
    const walks: Stance = .{ .pose = if (mobs.walked[i] and step) .walk2 else .walk1 };
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => walks,
        .windup => .{ .pose = if (thrown) .toss else .wind, .dx = shiver },
        .lunge => .{ .pose = if (thrown) .walk1 else .hit },
        .open, .stagger => .{ .pose = .hit },
        .recover => .{ .pose = if (!thrown and lies) .hit else .walk1 },
        .own => if (entity_mob_ogre.sunk(mobs, i))
            .{ .pose = flails, .deep = sinking(timer) }
        else
            walks,
        .down => .{
            .pose = .wind,
            .loose = if (timer == 0) .grave else null,
            .deep = if (timer == 0) 0 else falling(timer, entity_mob_ogre.phase_of(mobs, i)),
        },
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

// quick at first, then the ground closes on him
fn sinking(timer: u16) u8 {
    const gone = entity_mob_ogre.sunk_ticks - timer + 1;
    if (gone >= entity_mob_ogre.sinking_ticks) return belt;
    const share = @as(f32, @floatFromInt(gone)) / entity_mob_ogre.sinking_ticks;
    return @intFromFloat(@round(belt * ease.smoothstep(share)));
}

// slow at first, then he drops away under it
fn falling(timer: u16, phase: entity_mob_ogre.Phase) u8 {
    const from: f32 = if (phase == .sunk) belt else 0;
    const share = 1 - @as(f32, @floatFromInt(timer)) / falls_ticks;
    return @intFromFloat(@round(from + (whole - from) * share * share));
}

const smear_ticks = 4;
const torn_ticks = 2;

/// the club's sweep over him, the ground it broke under the next blow
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const own = mobs.own.of(i);
    if (own.count > 0 and !entity_mob_ogre.sunk(mobs, i) and mobs.alive(i)) {
        const grounds = [_]posed.LooseOf(.ogre){ .broken1, .broken2, .broken3, .broken4 };
        const at = fixed.px_float(own.place);
        sorted.add_ground(cell.flat(posed.loose(.ogre, grounds[@intCast(own.count - 1)], at, 0)));
    }
    if (mobs.state[i] != .lunge or mobs.strike(i).thrown) return;
    const gone = mobs.strike(i).active - mobs.timer[i];
    if (gone >= smear_ticks) return;
    const torn = gone >= smear_ticks - torn_ticks;
    const dir = posed.drawn_way(mobs, i);
    const sweep: posed.LooseOf(.ogre) = switch (dir) {
        .right, .left => if (torn) .torn_r else .smear_r,
        .down => if (torn) .torn_d else .smear_d,
        .up => if (torn) .torn_u else .smear_u,
    };
    const feet = posed.feet_at(mobs, i);
    const drawn = posed.loose(.ogre, sweep, feet, 0);
    const swept = if (dir == .left) posed.mirrored(drawn, feet[0]) else drawn;
    sorted.add_keyed(cell.unlit(swept), feet[1] + key_bias.lit);
}

const Pieces = [fight_mob_ogre.pieces / 2 + 1]posed.LooseOf(.ogre);
const fresh = [_]Pieces{
    .{ .tear1_0, .tear1_1, .tear1_2, .tear1_3, .tear1_4 },
    .{ .tear2_0, .tear2_1, .tear2_2, .tear2_3, .tear2_4 },
};
const closing = [_]Pieces{
    .{ .old1_0, .old1_1, .old1_2, .old1_3, .old1_4 },
    .{ .old2_0, .old2_1, .old2_2, .old2_3, .old2_4 },
};
// the turf closes over a tear from here on
const closes_at = 40;
const turn_ticks = 3;
const stump_from = 40;
const stump_high = 16;
const chip_high = 9;
const chip_flight = 14;

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Ogre,
    at: [2]f32,
) void {
    const age = things.age[k];
    const look = things.look[k];
    switch (kind) {
        .stump => {
            const turns = [_]posed.LooseOf(.ogre){ .stump1, .stump2, .stump3, .stump4 };
            const share = @as(f32, @floatFromInt(age)) / @as(f32, comptime Loose.life.get(.stump));
            const high = stump_from * (1 - share) + stump_high * 4 * share * (1 - share);
            const drawn = posed.loose(.ogre, turns[age / turn_ticks % turns.len], at, high);
            sorted.add_keyed(drawn, at[1] + key_bias.shot);
        },
        .chip => {
            const chips = [_]posed.LooseOf(.ogre){ .chip1, .chip2, .chip3, .chip4 };
            const share = @min(1, @as(f32, @floatFromInt(age)) / chip_flight);
            const drawn = posed.loose(.ogre, chips[look], at, chip_high * 4 * share * (1 - share));
            sorted.add_keyed(drawn, at[1]);
        },
        .rift => {
            const pieces = fight_mob_ogre.pieces;
            const looks = if (age < closes_at) &fresh else &closing;
            const along = look % pieces;
            const mirror = along > pieces / 2;
            const row = &looks[look / pieces];
            const drawn = posed.loose(.ogre, row[if (mirror) pieces - along else along], at, 0);
            sorted.add_ground(cell.flat(if (mirror) posed.mirrored(drawn, at[0]) else drawn));
        },
        .hole => sorted.add_ground(cell.flat(posed.loose(.ogre, .hole, at, 0))),
        // it is what it leaves and the earth it throws up
        .tear => {},
    }
}

test "he goes under px by px, never up again, whole at the end" {
    const t = std.testing;
    var deep: u8 = 0;
    var timer: u16 = entity_mob_ogre.sunk_ticks;
    while (timer > 1) : (timer -= 1) {
        try t.expect(sinking(timer) >= deep and sinking(timer) <= deep + 4);
        deep = sinking(timer);
    }
    try t.expectEqual(belt, deep);
    timer = falls_ticks;
    while (timer > 0) : (timer -= 1) {
        try t.expect(falling(timer, .sunk) >= deep and falling(timer, .sunk) <= deep + 5);
        deep = falling(timer, .sunk);
    }
    try t.expect(deep > whole - 5);
    try t.expectEqual(0, falling(falls_ticks, .strikes));
}
