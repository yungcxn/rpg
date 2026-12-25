//! the headless man's poses by what he does and whether he has his head, the axe's sweep, the head

const cell = @import("engine:sheet/cell.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const key_bias = @import("../key_bias.zig");
const Loose = @import("../../entity/Loose.zig");
const entity_mob_headless = @import("../../entity/mob/headless.zig");
const fight_mob_headless = @import("../../system/fight/mob/headless.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.headless);
const LooseFrame = posed.LooseOf(.headless);
const Stance = posed.Stance(.headless);
const End = fight_mob_headless.End;

pub const eye = [3]f32{ 16, 30, 38 };
/// the poses his bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

// what he does it in, with his head in his hand and without
const Set = struct { stand: Pose, step: Pose, up: Pose, hit: Pose };
const whole: Set = .{ .stand = .walk1, .step = .walk2, .up = .up_head, .hit = .hit_head };
const bereft: Set = .{ .stand = .blind, .step = .blind2, .up = .up, .hit = .hit };

const step_ticks = 14;
// the axe stays in the ground so long
const holds_ticks = 20;
const smear_ticks = 4;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const set = if (entity_mob_headless.head_off(mobs, i)) bereft else whole;
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    const thrown = mobs.strike(i).thrown;
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase, .own => .{ .pose = if (steps) set.step else set.stand },
        .windup => .{ .pose = if (thrown) .wind else set.up, .dx = shiver },
        .lunge => .{ .pose = if (thrown) .blind else set.hit },
        .recover => .{ .pose = recovers: {
            if (thrown) break :recovers set.stand;
            const held = mobs.timer[i] + holds_ticks > entity_mob_headless.chop.recover;
            break :recovers if (held) set.hit else set.stand;
        } },
        .open, .stagger => .{ .pose = set.stand, .dx = shiver },
        .down => ending(End.gone(mobs.timer[i]), shiver),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const feels_every = 9;
const lies_low = 24;

fn ending(gone: u16, shiver: f32) Stance {
    if (gone >= End.lies) {
        const bounce = [_]u8{ 0, 1, 2, 2, 1, 1 };
        const since = gone - End.lies;
        const high = if (since < bounce.len) bounce[since] else 0;
        return .{ .pose = .blind, .loose = .lies, .low = lies_low, .high = high };
    }
    if (gone >= End.falls) return .{ .pose = .blind, .loose = .falls2, .low = 12 };
    if (gone >= End.tips) return .{ .pose = .blind, .loose = .falls1 };
    // his hand goes about for what is not there
    const feels: Pose = if (gone / feels_every % 2 == 0) .blind else .blind2;
    return .{ .pose = feels, .dx = shiver };
}

/// the axe's sweep beside him
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (mobs.state[i] != .lunge or mobs.strike(i).thrown) return;
    if (mobs.strike(i).active - mobs.timer[i] >= smear_ticks) return;
    const feet = posed.feet_at(mobs, i);
    const way = posed.drawn_way(mobs, i);
    const drawn = posed.loose(.headless, switch (way) {
        .right, .left => .smear_side,
        .down => .smear_down,
        .up => .smear_back,
    }, feet, 0);
    const shown = if (way == .left) posed.mirrored(drawn, feet[0]) else drawn;
    const bias = if (way == .up) key_bias.sword_behind else key_bias.lit;
    sorted.add_keyed(cell.unlit(shown), feet[1] + bias);
}

const tumble = [_]LooseFrame{ .head1, .head2, .head3, .head4 };
const tumble_ticks = 2;
const rings = [_]LooseFrame{ .ring1, .ring2, .ring3, .ring4, .ring5 };
const ring_ticks = Loose.life.get(.noise) / rings.len;
// px a lying head is drawn lower: its frames turn about its middle
const lies_down = 5;
const blinks_from = 90;

/// one of his things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Headless,
    at: [2]f32,
) void {
    const age = things.age[k];
    const high = fight_mob_headless.high_of(kind, age);
    const turned = tumble[age / tumble_ticks % tumble.len];
    const shown: struct { frame: LooseFrame, high: f32 } = switch (kind) {
        .head, .head_hops, .head_sent => .{ .frame = turned, .high = high },
        // it snaps at the turf
        .head_lies => .{ .frame = .head1, .high = if (age / 3 % 2 == 0) 1 else -lies_down },
        .head_rid => rid: {
            const left = Loose.life.get(.head_rid) - age;
            if (left < blinks_from and left / 3 % 2 == 0) return;
            const flight = fight_mob_headless.rid_flight;
            if (age < flight) break :rid .{ .frame = turned, .high = high };
            break :rid .{ .frame = .head2, .high = -lies_down };
        },
        .noise => {
            const ring = rings[@min(age / ring_ticks, rings.len - 1)];
            return sorted.add_ground(cell.flat(cell.unlit(posed.loose(.headless, ring, at, 0))));
        },
    };
    const drawn = posed.loose(.headless, shown.frame, at, shown.high);
    const left = things.step[k][0] < 0;
    sorted.add_keyed(if (left) posed.mirrored(drawn, at[0]) else drawn, at[1] + key_bias.lit);
}
