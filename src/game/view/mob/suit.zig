//! the suit's poses by what he does, his cloud before and behind who stands in it, his end

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const mob_pack = @import("../../art/mob/pack.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const Loose = @import("../../entity/Loose.zig");
const Mobs = @import("../../entity/Mobs.zig");
const fight_mob_suit = @import("../../system/fight/mob/suit.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");
const entity_mob_suit = @import("../../entity/mob/suit.zig");

const Stance = posed.Stance(.suit);
const End = entity_mob_suit.End;

pub const eye = [3]f32{ 16, 30, 30 };
/// the poses its bars stand over
pub const on_feet = [_]posed.PoseOf(.suit){ .walk1, .walk2 };

const step_ticks = 12;
// the bite stays shut so long, then he stands up again
const bitten_ticks = 14;
// the case is shut in his hands so long before his go to the collar
const shut_ticks = 14;
// he shakes in fits
const fit_ticks = 28;
const fit_from = 18;

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    const timer = mobs.timer[i];
    const step = seen.tick / step_ticks % 2 == 1;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = if (mobs.walked[i] and step) .walk2 else .walk1 },
        .windup => .{ .pose = .gape, .dx = shiver },
        .lunge, .open => .{ .pose = .bite },
        .recover => .{
            .pose = if (timer + bitten_ticks > mobs.strike(i).recover) .bite else .walk1,
        },
        .stagger => .{ .pose = .walk2 },
        .own => switch (entity_mob_suit.phase_of(mobs, i)) {
            .opens => .{ .pose = .open, .dx = shiver },
            .breathes, .wants => .{ .pose = .open },
            .chokes => chokes(mobs, i, shiver),
            .springs => springs(mobs, i),
        },
        .down => ends(entity_mob_suit.ended(mobs, i), fight_mob_suit.back_of(mobs, i)),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const spring_high = 14;

// bent as for a bite, then up and back over the ground
fn springs(mobs: *const Mobs, i: usize) Stance {
    const share = entity_mob_suit.in_air(mobs, i) orelse return .{ .pose = .bite };
    return .{ .pose = .walk2, .high = @intFromFloat(spring_high * 4 * share * (1 - share)) };
}

fn chokes(mobs: *const Mobs, i: usize, shiver: f32) Stance {
    const gone = entity_mob_suit.choked(mobs, i);
    if (entity_mob_suit.shut(mobs, i) and gone < shut_ticks)
        return .{ .pose = .walk1, .dx = shiver };
    return .{ .pose = .choke, .dx = if (gone % fit_ticks >= fit_from) shiver else 0 };
}

// he himself until the case lies there, then it stands for him and he is drawn beside it
fn ends(gone: u16, side: i32) Stance {
    const now = End.at(gone);
    if (now.move == .stands) return .{ .pose = .choke, .dx = @floatFromInt(gone / 2 % 2) };
    const way: f32 = @floatFromInt(side);
    if (flying(gone) < 1)
        return .{ .pose = .choke, .loose = body(now.move), .dx = way * now.along };
    return .{ .pose = .choke, .loose = .open, .dx = way * fight_mob_suit.case_at };
}

// how much of its way the case has flown
fn flying(gone: u16) f32 {
    const flown: f32 = @floatFromInt(gone -| fight_mob_suit.case_from);
    return @min(1, flown / fight_mob_suit.case_ticks);
}

fn body(move: End.Move) posed.LooseOf(.suit) {
    return switch (move) {
        .stands, .falls => .falls,
        .lies => .gasps,
        .curls => .curls,
        .leaps => .leaps,
        .dark => .dead,
    };
}

const case_high = 26;

/// his end: the case on its way out of his hand, then he himself
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    if (mobs.state[i] != .down) return;
    const gone = entity_mob_suit.ended(mobs, i);
    const now = End.at(gone);
    if (now.move == .stands) return;
    const feet = posed.feet_at(mobs, i);
    const side = fight_mob_suit.back_of(mobs, i);
    const way: f32 = @floatFromInt(side);
    const share = flying(gone);
    const what: posed.LooseOf(.suit) = if (share < 1) .case else body(now.move);
    const along: f32 = if (share < 1) fight_mob_suit.case_at * share else now.along;
    const high: f32 = if (share < 1) case_high * 4 * share * (1 - share) else now.high;
    const at = [2]f32{ @floor(feet[0] + way * along), feet[1] };
    const drawn = posed.loose(.suit, what, at, high);
    sorted.add_keyed(if (side > 0) posed.mirrored(drawn, at[0]) else drawn, at[1]);
}

// px from his feet to the lamp on his brow, right way, up is negative
const lamps = std.EnumArray(mob_pack.Facing, std.EnumArray(posed.PoseOf(.suit), [2]f32)).init(.{
    .right = .init(.{
        .walk1 = .{ 18, -41 },
        .walk2 = .{ 19, -43 },
        .open = .{ 17, -41 },
        .gape = .{ 13, -46 },
        .bite = .{ 28, -38 },
        .choke = .{ 20, -33 },
    }),
    .down = .init(.{
        .walk1 = .{ 15, -44 },
        .walk2 = .{ 17, -45 },
        .open = .{ 15, -45 },
        .gape = .{ 14, -47 },
        .bite = .{ 15, -31 },
        .choke = .{ 20, -31 },
    }),
    .up = .init(.{
        .walk1 = .{ 15, -44 },
        .walk2 = .{ 17, -46 },
        .open = .{ 14, -44 },
        .gape = .{ 15, -44 },
        .bite = .{ 18, -49 },
        .choke = .{ 19, -28 },
    }),
});
const lamp_color = 0xffc070;
const lamp_radius = 30;
// without air it burns low and jumps
const choking_radius = 18;
const jumps_every = 7;
const fallen_high = 10;

/// what his lamp lights by night: with his last twitch it is out
pub fn light(seen: MobSeen, i: usize) ?layout.Light {
    const mobs = seen.mobs;
    const feet = posed.feet_at(mobs, i);
    const jumps: f32 = @floatFromInt(seen.tick / jumps_every % 3);
    if (mobs.state[i] == .down) {
        const now = End.at(entity_mob_suit.ended(mobs, i));
        if (mobs.timer[i] == 0 or now.move == .dark) return null;
        const way: f32 = @floatFromInt(fight_mob_suit.back_of(mobs, i));
        return .{
            .x = feet[0] + way * now.along,
            .y = feet[1],
            .radius = choking_radius - jumps,
            .color = lamp_color,
            .height = fallen_high + now.high,
        };
    }
    const chokes_now = mobs.state[i] == .own and entity_mob_suit.phase_of(mobs, i) == .chokes;
    const way = posed.drawn_way(mobs, i);
    const stood = stance(seen, i);
    const spot = lamps.get(posed.facing_of(way)).get(stood.pose);
    return .{
        .x = feet[0] + if (way == .left) -spot[0] else spot[0],
        .y = feet[1],
        .radius = if (chokes_now) choking_radius - 2 * jumps else lamp_radius,
        .color = lamp_color,
        .height = -spot[1] + @as(f32, @floatFromInt(stood.high)),
    };
}

const grows = 3;
const billow_ticks = 36;
// px behind and before its middle its two halves stand
const behind = 3;
const before = 9;

/// one of its things, `at` the px of ground it is over
pub fn add_loose(
    sorted: *Sorted,
    things: *const Loose,
    k: usize,
    kind: Loose.Suit,
    at: [2]f32,
) void {
    switch (kind) {
        .cloud => {
            const far = [_]posed.LooseOf(.suit){ .far1, .far2, .far3, .far4, .far5 };
            const near = [_]posed.LooseOf(.suit){ .near1, .near2, .near3, .near4, .near5 };
            const wisp = things.look[k] == @backingInt(fight_mob_suit.Look.wisp);
            const look = if (wisp) 0 else look_of(things.age[k]);
            // the half before him heaves, close under the other
            const heave: f32 = @floatFromInt(1 + things.age[k] / (billow_ticks / 2) % 2);
            const back = [2]f32{ at[0], at[1] - behind };
            const low: f32 = if (wisp) 2 else before;
            const front = [2]f32{ at[0], at[1] + low };
            // poison keeps its purple in shade and by night
            const far_half = cell.unlit(cell.flat(posed.loose(.suit, far[look], back, 0)));
            const near_half = cell.unlit(cell.flat(posed.loose(.suit, near[look], front, heave)));
            sorted.add_keyed(far_half, back[1]);
            sorted.add_keyed(near_half, front[1]);
        },
    }
}

// it swells, billows and thins out as it came
fn look_of(age: u16) usize {
    const left = Loose.life.get(.cloud) - @min(age, Loose.life.get(.cloud));
    const swells = @as(usize, age) * grows / fight_mob_suit.grow_ticks;
    const thins = @as(usize, left) * grows / fight_mob_suit.thin_ticks;
    const small = @min(swells, thins);
    return if (small < grows) small else grows + age / billow_ticks % 2;
}

test "the cloud swells frame by frame, billows, thins out again" {
    const t = std.testing;
    var before_it: usize = 0;
    for (0..fight_mob_suit.grow_ticks) |age| {
        const look = look_of(@intCast(age));
        try t.expect(look == before_it or look == before_it + 1);
        before_it = look;
    }
    try t.expectEqual(grows - 1, before_it);
    try t.expect(look_of(300) >= grows);
    try t.expectEqual(0, look_of(Loose.life.get(.cloud) - 1));
}

test "his end is never without him: he and the case, one of each, on every tick" {
    const t = std.testing;
    for (0..End.ticks + 1) |gone| {
        const now = End.at(@intCast(gone));
        const drawn = ends(@intCast(gone), -1);
        if (now.move == .stands) {
            try t.expect(drawn.loose == null);
        } else {
            const case_lies = flying(@intCast(gone)) == 1;
            try t.expectEqual(case_lies, drawn.loose == .open);
            try t.expect(case_lies or drawn.loose == body(now.move));
        }
    }
}
