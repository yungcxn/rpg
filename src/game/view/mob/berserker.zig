//! the berserker's poses by what he does and by the arms he has left, his axe's sweep, his arms

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const fight_mob_berserker = @import("../../system/fight/mob/berserker.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");
const entity_mob_berserker = @import("../../entity/mob/berserker.zig");

const Pose = posed.PoseOf(.berserker);
const Stance = posed.Stance(.berserker);

pub const eye = [3]f32{ 16, 30, 38 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

// what he stands in with so many arms gone
const Set = struct { stand: Pose, step: Pose, raised: Pose, down: Pose };
const sets = [entity_mob_berserker.arms_most + 1]Set{
    .{ .stand = .walk1, .step = .walk2, .raised = .wind, .down = .hit },
    .{ .stand = .three1, .step = .three2, .raised = .three_wind, .down = .hack1 },
    .{ .stand = .two1, .step = .two2, .raised = .two_wind, .down = .hack2 },
    .{ .stand = .one, .step = .one2, .raised = .hack3, .down = .hack3 },
};

// the axe stays in what it hit so long, then he takes it up
const holds_ticks = 24;
const tips_ticks = 7;
const lies_low = 24;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const set = sets[entity_mob_berserker.arms_off(mobs, i)];
    const steps = seen.tick / entity_mob_berserker.step_ticks % 2 == 1;
    const walks = mobs.walked[i] and steps;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = if (walks) set.step else set.stand },
        .windup => .{ .pose = set.raised, .dx = shiver },
        .lunge, .open => .{ .pose = set.down },
        .stagger => .{ .pose = set.raised },
        .recover => .{
            .pose = if (timer + holds_ticks > mobs.strike(i).recover) set.down else set.stand,
        },
        .own => switch (entity_mob_berserker.phase_of(mobs, i)) {
            .strikes => .{ .pose = set.stand },
            .hacked => .{
                .pose = if (timer + holds_ticks > entity_mob_berserker.hacked_ticks)
                    set.down
                else
                    set.stand,
                .dx = shiver,
            },
            .lifts => .{ .pose = .hack3, .dx = shiver },
            .lies => tips(mobs, i, entity_mob_berserker.lies_ticks - timer),
        },
        .down => if (entity_mob_berserker.phase_of(mobs, i) == .lies)
            lies(0)
        else
            tips(mobs, i, entity_mob_berserker.row.death - timer),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

// back with the axe, slow then all at once, a small bounce
fn tips(mobs: *const Mobs, i: usize, gone: u16) Stance {
    if (gone >= tips_ticks) return lies(gone - tips_ticks);
    const back: f32 = if (posed.drawn_way(mobs, i) == .left) 1 else -1;
    const far: f32 = @floatFromInt(gone * gone / 6);
    return .{ .pose = .hack3, .dx = back * far, .low = @intCast(gone * 2) };
}

fn lies(since: u16) Stance {
    const bounce = [_]u8{ 0, 2, 3, 3, 2, 1 };
    const high = if (since < bounce.len) bounce[since] else 0;
    return .{ .pose = .hack3, .loose = .lies, .low = lies_low, .high = high };
}

const smear_ticks = 4;
// px the shoulder his axe turns about is further out seen from before or behind
const shoulder_out = 3;

/// the axe's sweep beside him
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const own = mobs.state[i] == .own;
    const hacked = own and entity_mob_berserker.phase_of(mobs, i) == .hacked;
    if (!hacked and mobs.state[i] != .lunge) return;
    const whole = if (hacked) entity_mob_berserker.hacked_ticks else mobs.strike(i).active;
    const gone = whole - mobs.timer[i];
    if (gone >= smear_ticks) return;
    const feet = posed.feet_at(mobs, i);
    const drawn = switch (posed.drawn_way(mobs, i)) {
        .right => posed.loose(.berserker, .smear, feet, 0),
        .left => posed.mirrored(posed.loose(.berserker, .smear, feet, 0), feet[0]),
        .down, .up => posed.loose(.berserker, .smear, .{ feet[0] + shoulder_out, feet[1] }, 0),
    };
    sorted.add_keyed(cell.unlit(drawn), feet[1] + key_bias.lit);
}

const arm_high = 22;
const blinks_from = 90;

/// an arm he hacked off, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Berserker,
    at: [2]f32,
) void {
    const arms = [entity_mob_berserker.arms_most]posed.LooseOf(.berserker){ .claw, .low, .back };
    switch (kind) {
        .arm => {
            const age = things.age[k];
            const left = Loose.life.get(.arm) - age;
            if (left < blinks_from and left / 3 % 2 == 0) return;
            const share = @min(1, @as(f32, @floatFromInt(age)) / fight_mob_berserker.arm_flight);
            const high = arm_high * (1 - share) + arm_high * 2 * share * (1 - share);
            const drawn = posed.loose(.berserker, arms[things.look[k]], at, high);
            const turned = share < 1 and age / 4 % 2 == 1;
            sorted.add_keyed(if (turned) posed.mirrored(drawn, at[0]) else drawn, at[1]);
        },
    }
}

test "an arm less is another set of poses, none of them shared but the axe too heavy to hold" {
    for (sets, 0..) |a, j| for (sets[0..j]) |b| {
        try std.testing.expect(a.stand != b.stand and a.step != b.step);
        try std.testing.expect(a.raised != b.raised and a.down != b.down);
    };
}
