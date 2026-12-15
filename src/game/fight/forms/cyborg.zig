//! the cyborg's arms: the beam saber at its three levels, the arm cannon, the overdrive punch

const std = @import("std");
const engine_ease = @import("engine:ease.zig");
const combat = @import("../combat.zig");
const recipes = @import("recipes");
const BranchRow = @import("../BranchRow.zig");
const Sounds = @import("../Sounds.zig");
const FxSpray = @import("../../fx/Spray.zig");

// the swap key cycles them in this order (kb/design/forms.txt cyborg 2026-12-04)
pub const Arm = enum(u8) { saber, cannon, punch };
// the level each arm is at (the skill tree's saber, cannon and punch tracks), 0: not owned
pub const Levels = std.enums.EnumArray(Arm, u3);
pub const full: Levels = .init(.{
    .saber = saber_levels,
    .cannon = charge_levels,
    .punch = charge_levels,
});
pub const base: Levels = .init(.{ .saber = 1, .cannon = 1, .punch = 1 });

pub const saber_levels = 3;
pub const beams = [saber_levels]combat.Weapon{ .beam_blue, .beam_red, .beam_green };

// the class an arm fights with at its level (the saber's level is its blade)
pub fn weapon(arm: Arm, levels: Levels) combat.Weapon {
    return switch (arm) {
        .saber => beams[std.math.clamp(levels.get(.saber), 1, saber_levels) - 1],
        .cannon => .cannon,
        .punch => .punch,
    };
}

// the owned arm after `arm` in the order, back round (`arm` itself when it is the only one);
// null when none is owned
pub fn next(arm: Arm, levels: Levels) ?Arm {
    const arm_count = std.enums.values(Arm).len;
    var at = arm;
    for (0..arm_count) |_| {
        at = @fromBackingInt(@intCast((@backingInt(at) + 1) % arm_count));
        if (levels.get(at) > 0) return at;
    }
    return null;
}

// the arm in hand: `arm` when owned, else the next owned one; null: the form is unarmed
pub fn owned(arm: Arm, levels: Levels) ?Arm {
    return if (levels.get(arm) > 0) arm else next(arm, levels);
}

// cannon and punch charge while the attack key is held, in any mode; the release goes off at
// the level the hold reached, capped by the arm's level; ticks of holding each level needs:
// the accepted page (2026-12-04-cyborg-levels-2, 50 ms frames: 0.7, 1.7, 3.0 and 4.6 s)
pub const charge_levels = 5;
pub const charge_at = [charge_levels]u16{ 1, 42, 102, 180, 276 };

pub fn level_of(held: u16, cap: u3) u3 {
    var level: u3 = 0;
    for (charge_at[0..@min(cap, charge_levels)], 1..) |at, k| {
        if (held >= at) level = @intCast(k);
    }
    return level;
}

// the most ticks a hold counts for an arm at `cap`: past it nothing changes
pub fn charge_top(cap: u3) u16 {
    return charge_at[@max(cap, 1) - 1];
}

// release and level_of_move count on level1..level5 standing in a row in Move
comptime {
    for (1..charge_levels + 1) |k| {
        const name = std.fmt.comptimePrint("level{d}", .{k});
        const index = @backingInt(@field(combat.Move, name));
        const in_row = index == @backingInt(combat.Move.level1) + k - 1;
        if (!in_row) @compileError(name ++ " out of its row");
    }
}

pub fn release(level: u3) combat.Move {
    const index: u8 = std.math.clamp(level, 1, charge_levels) - 1;
    return @fromBackingInt(@intCast(@backingInt(combat.Move.level1) + index));
}

pub fn level_of_move(move: combat.Move) ?u3 {
    const index = @backingInt(move) -% @backingInt(combat.Move.level1);
    return if (index < charge_levels) @intCast(index + 1) else null;
}

// the punch breaks rock gates from these levels up: tier 1 at 1, tier 2 at 3, tier 3 at 5
// (kb/design/forms.txt rock gates 2026-12-04)
pub fn rock_tier(level: u3) u2 {
    return switch (level) {
        0 => 0,
        1, 2 => 1,
        3, 4 => 2,
        5...7 => 3,
    };
}

// the saber: the chop is the ribbon, the thrust the lance dash, eased out (plans/forms.txt picks
// of 2026-12-05: 14 px cubic, 22 quartic, 32 expo); quick and good on mobs like the relic
// Light chop then thrust; the heavy key thrusts, a second heavy chops; out of a roll, a run
// and into an open mob the lance; no charge stance (the hold charges only cannon and punch)
const beam_class: combat.Class = .{ .kind = .arm, .lights = 2, .mob_bonus = 10 };

const Beam = struct {
    windup: u16,
    active: u16,
    recover: u16,
    damage: u16,
    poise: u8,
    reach: f32,
    sweep: f32,
    lance: f32,
    ease: engine_ease.Curve,
    stamina: f32,
};

const blue: Beam = .{
    .windup = 4,
    .active = 6,
    .recover = 10,
    .damage = 10,
    .poise = 1,
    .reach = 22,
    .sweep = 28,
    .lance = 14,
    .ease = .cubic,
    .stamina = 4,
};
const red: Beam = .{
    .windup = 5,
    .active = 7,
    .recover = 11,
    .damage = 20,
    .poise = 2,
    .reach = 26,
    .sweep = 32,
    .lance = 22,
    .ease = .quart,
    .stamina = 4,
};
const green: Beam = .{
    .windup = 6,
    .active = 8,
    .recover = 12,
    .damage = 30,
    .poise = 3,
    .reach = 30,
    .sweep = 36,
    .lance = 32,
    .ease = .expo,
    .stamina = 5,
};

pub const beam_blue = Saber(blue, .cyborg_saber_1);
pub const beam_red = Saber(red, .cyborg_saber_2);
pub const beam_green = Saber(green, .cyborg_saber_3);

// a saber level's class (fight/classes.zig files)
fn Saber(comptime beam: Beam, comptime swing: recipes.Id) type {
    return struct {
        pub const class = beam_class;
        pub const moves = beam_moves(beam);
        pub const finish = combat.Class.as_built;
        pub const branches: []const BranchRow = &.{};
        pub const sounds: Sounds = .{ .swing = swing, .hit = .sizzle_hit };
        pub const hit_sprays = FxSpray.none;
    };
}

fn chop(beam: Beam, more: u8) combat.Spec {
    return .{
        .windup = beam.windup + more * 4,
        .active = beam.active,
        .recover = beam.recover + more * 4,
        .motion = .chop,
        .damage = beam.damage + 10 * @as(u16, more),
        .poise = beam.poise * (1 + 2 * more),
        .reach = beam.reach,
        .sweep = beam.sweep,
        .step = 0.6,
        .stamina = beam.stamina + @as(f32, @floatFromInt(more)) * 12,
        .chain_from = beam.windup + more * 4 + beam.active + 2,
        .cancel_from = beam.windup + more * 4 + beam.active + 4,
    };
}

// the lance: the blade out the whole dash, the body eased forward `lance` px over it
fn thrust(beam: Beam, more: u8) combat.Spec {
    const windup = beam.windup + 1 + more * 4;
    const active = beam.active + 2 + more * 2;
    const more_levels: f32 = @floatFromInt(more);
    return .{
        .windup = windup,
        .active = active,
        .recover = beam.recover + 4 + more * 4,
        .motion = .thrust,
        .damage = beam.damage + 10 + 10 * @as(u16, more),
        .poise = beam.poise * (1 + 2 * more),
        .reach = beam.reach + 2,
        .sweep = 16,
        .step = 0,
        .stamina = beam.stamina + 6 + more_levels * 12,
        .chain_from = windup + active + 2,
        .cancel_from = windup + active + 5,
        .niche = .{ .lance = beam.lance * (1 + 0.25 * more_levels), .ease = beam.ease },
    };
}

fn beam_moves(comptime beam: Beam) struct {
    light1: combat.Spec,
    light2: combat.Spec,
    heavy: combat.Spec,
    heavy2: combat.Spec,
    roll_attack: combat.Spec,
    sprint_attack: combat.Spec,
    riposte: combat.Spec,
} {
    var heavy = thrust(beam, 1);
    heavy.chain = .light1;
    heavy.chain_heavy = .heavy2;
    var heavy2 = chop(beam, 1);
    heavy2.chain = .light1;
    heavy2.chain_heavy = .heavy;
    var roll = thrust(beam, 0);
    roll.chain = .light1;
    var sprint = thrust(beam, 0);
    sprint.niche.lance += 6;
    sprint.chain = .light1;
    var riposte = thrust(beam, 1);
    riposte.invulnerable = true;
    riposte.stamina = 0;
    riposte.chain_from = std.math.maxInt(u16);
    riposte.cancel_from = std.math.maxInt(u16);
    return .{
        .light1 = chop(beam, 0),
        .light2 = thrust(beam, 0),
        .heavy = heavy,
        .heavy2 = heavy2,
        .roll_attack = roll,
        .sprint_attack = sprint,
        .riposte = riposte,
    };
}

// the cannon: the shot leaves as the muzzle has opened (the page's open frames at 50 ms:
// 2, 2, 3, 3, 4), the recoil holds longer each level; free (no stamina, no mana), it
// costs the form's gauge only by time
// each release its level's own sound (systems/forms/cyborg.zig), not a swing
pub const cannon = struct {
    pub const class: combat.Class = .{ .kind = .arm, .released = true };
    pub const moves = cannon_moves;
    pub const finish = combat.Class.as_built;
    pub const branches: []const BranchRow = &.{};
    pub const sounds: Sounds = .{ .swing = .cyborg_cannon_1, .hit = .clank_heavy };
    pub const hit_sprays = FxSpray.none;
};
const cannon_moves = blk: {
    var out: struct {
        level1: combat.Spec,
        level2: combat.Spec,
        level3: combat.Spec,
        level4: combat.Spec,
        level5: combat.Spec,
    } = undefined;
    const open = [charge_levels]u16{ 6, 6, 9, 9, 12 };
    const recoil = [charge_levels]u16{ 10, 12, 16, 22, 30 };
    const damage = [charge_levels]u16{ 10, 20, 30, 40, 60 };
    const poise = [charge_levels]u8{ 1, 2, 4, 6, 10 };
    for (0..charge_levels) |k| {
        @field(out, std.fmt.comptimePrint("level{d}", .{k + 1})) = .{
            .windup = open[k],
            .active = 2,
            .recover = recoil[k],
            .motion = .shoot,
            .damage = damage[k],
            .poise = poise[k],
            .cast = .shot,
            .cancel_from = open[k] + 2 + recoil[k] / 2,
        };
    }
    break :blk out;
};

// the punch: a wind up, then the fist lunges `lance` px (the page's lunge 10 to 54 px over 2
// to 6 frames at 50 ms), eased out; it hits harder and reaches further each level
pub const punch = struct {
    pub const class: combat.Class = .{ .kind = .arm, .released = true };
    pub const moves = punch_moves;
    pub const finish = combat.Class.as_built;
    pub const branches: []const BranchRow = &.{};
    pub const sounds: Sounds = .{ .swing = .cyborg_punch_1, .hit = .clank_heavy };
    pub const hit_sprays = FxSpray.none;
};
const punch_moves = blk: {
    var out: @TypeOf(cannon_moves) = undefined;
    const lunge = [charge_levels]f32{ 10, 18, 28, 40, 54 };
    const lunge_ticks = [charge_levels]u16{ 6, 9, 12, 15, 18 };
    const windup = [charge_levels]u16{ 3, 4, 5, 6, 8 };
    const recover = [charge_levels]u16{ 12, 14, 18, 22, 28 };
    const damage = [charge_levels]u16{ 20, 30, 40, 50, 70 };
    const poise = [charge_levels]u8{ 2, 4, 6, 8, 12 };
    const stamina = [charge_levels]f32{ 3, 4, 5, 6, 8 };
    for (0..charge_levels) |k| {
        @field(out, std.fmt.comptimePrint("level{d}", .{k + 1})) = .{
            .windup = windup[k],
            .active = lunge_ticks[k],
            .recover = recover[k],
            .motion = .punch,
            .damage = damage[k],
            .poise = poise[k],
            .reach = 16 + 2 * @as(f32, @floatFromInt(k)),
            .sweep = 18 + 2 * @as(f32, @floatFromInt(k)),
            .step = 0,
            .stamina = stamina[k],
            .cancel_from = windup[k] + lunge_ticks[k] + recover[k] / 2,
            .niche = .{ .lance = lunge[k], .ease = .quart },
        };
    }
    break :blk out;
};

test "a hold reaches each level at its tick and never past the arm's level" {
    const t = std.testing;
    try t.expectEqual(@as(u3, 0), level_of(0, 5));
    for (charge_at, 1..) |at, k| {
        try t.expectEqual(@as(u3, @intCast(k)), level_of(at, 5));
        if (k > 1) try t.expectEqual(@as(u3, @intCast(k - 1)), level_of(at - 1, 5));
    }
    for (1..6) |cap| try t.expectEqual(@as(u3, @intCast(cap)), level_of(10_000, @intCast(cap)));
    for (1..6) |n| {
        const cap: u3 = @intCast(n);
        try t.expectEqual(cap, level_of(charge_top(cap), cap));
    }
}

test "each level needs far longer than the one before" {
    for (charge_at[1 .. charge_levels - 1], charge_at[2..], 1..) |at, next_at, k| {
        try std.testing.expect(next_at - at > at - charge_at[k - 1]);
    }
}

test "the release moves map to their levels and back" {
    for (1..6) |k| {
        const move = release(@intCast(k));
        try std.testing.expectEqual(@as(?u3, @intCast(k)), level_of_move(move));
    }
    try std.testing.expectEqual(@as(?u3, null), level_of_move(.light1));
    try std.testing.expectEqual(@as(?u3, null), level_of_move(.finisher));
}

test "the cycle, every owned set walked whole: each owned arm once in order, then the start" {
    for (0..saber_levels + 1) |saber_level| {
        for (0..charge_levels + 1) |cannon_level| {
            for (0..charge_levels + 1) |punch_level| {
                var levels = base;
                levels.set(.saber, @intCast(saber_level));
                levels.set(.cannon, @intCast(cannon_level));
                levels.set(.punch, @intCast(punch_level));
                var want: usize = 0;
                for (levels.values) |level| want += @intFromBool(level > 0);
                for (std.enums.values(Arm)) |from| {
                    const start = owned(from, levels) orelse {
                        try std.testing.expectEqual(@as(usize, 0), want);
                        try std.testing.expectEqual(@as(?Arm, null), next(from, levels));
                        continue;
                    };
                    var at = start;
                    var seen: std.EnumSet(Arm) = .empty;
                    for (0..want) |_| {
                        try std.testing.expect(levels.get(at) > 0 and !seen.contains(at));
                        seen.insert(at);
                        const after = next(at, levels).?;
                        try std.testing.expect(@backingInt(after) > @backingInt(at) or
                            after == first_owned(levels));
                        at = after;
                    }
                    try std.testing.expectEqual(start, at);
                    try std.testing.expectEqual(want, seen.count());
                }
            }
        }
    }
}

fn first_owned(levels: Levels) Arm {
    for (std.enums.values(Arm)) |arm| if (levels.get(arm) > 0) return arm;
    unreachable;
}

test "the saber's level picks its blade; levels differ in far more than color" {
    const classes = @import("../classes.zig");
    const t = std.testing;
    try t.expectEqual(combat.Weapon.beam_blue, weapon(.saber, base));
    try t.expectEqual(combat.Weapon.beam_green, weapon(.saber, full));
    for (beams[0 .. beams.len - 1], beams[1..]) |weaker, stronger| {
        for ([_]combat.Move{ .light1, .light2, .heavy }) |move| {
            const weaker_spec = classes.spec(weaker, move);
            const stronger_spec = classes.spec(stronger, move);
            try t.expect(stronger_spec.damage > weaker_spec.damage);
            try t.expect(stronger_spec.poise > weaker_spec.poise);
            try t.expect(stronger_spec.reach > weaker_spec.reach);
        }
        const lance = classes.spec(stronger, .light2).niche.lance;
        try t.expect(lance > classes.spec(weaker, .light2).niche.lance);
    }
}

test "cannon and punch: each level hits harder; the punch lunges, the cannon recoils longer" {
    const classes = @import("../classes.zig");
    const t = std.testing;
    for (1..charge_levels) |k| {
        const weaker = release(@intCast(k));
        const stronger = release(@intCast(k + 1));
        for ([_]combat.Weapon{ .cannon, .punch }) |arm_class| {
            const stronger_spec = classes.spec(arm_class, stronger);
            const weaker_spec = classes.spec(arm_class, weaker);
            try t.expect(stronger_spec.damage > weaker_spec.damage);
            try t.expect(stronger_spec.poise > weaker_spec.poise);
        }
        const lance = classes.spec(.punch, stronger).niche.lance;
        try t.expect(lance > classes.spec(.punch, weaker).niche.lance);
        try t.expect(
            classes.spec(.cannon, stronger).recover > classes.spec(.cannon, weaker).recover,
        );
    }
    for (1..6) |k| {
        const shot = classes.spec(.cannon, release(@intCast(k)));
        try t.expect(shot.cast == .shot and !shot.blade());
        try t.expect(shot.stamina == 0 and shot.mana == 0);
        try t.expect(classes.spec(.punch, release(@intCast(k))).blade());
    }
}

test "the punch breaks rock tier 1 from level 1, tier 2 from 3, tier 3 from 5" {
    const want = [_]u2{ 0, 1, 1, 2, 2, 3 };
    for (want, 0..) |tier, level| try std.testing.expectEqual(tier, rock_tier(@intCast(level)));
}
