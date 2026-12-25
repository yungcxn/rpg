//! the vultures' poses by what each does, their shadows on the ground while they are up high

const std = @import("std");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const Sorted = @import("engine:Sorted.zig");
const timing = @import("../timing.zig");
const Mobs = @import("../../entity/Mobs.zig");
const entity_mob_vultures = @import("../../entity/mob/vultures.zig");
const fight_mob_vultures = @import("../../system/fight/mob/vultures.zig");
const posed = @import("posed.zig");
const MobSeen = @import("Seen.zig");

const Pose = posed.PoseOf(.vultures);
const LooseFrame = posed.LooseOf(.vultures);
const Stance = posed.Stance(.vultures);

pub const eye = [3]f32{ 16, 28, 26 };
/// the poses its bars stand over
pub const on_feet = [_]Pose{ .walk1, .walk2 };

const step_ticks = 8;
const beat_ticks = 5;
const shade_ticks = 14;
const shivers_for = 13;
const landed_ticks = 10;
const highest = 96;
// its shield comes down over its shadow while it is up
const shield_low = 32;
const fall_high = [fight_mob_vultures.falls_ticks]u8{ 5, 8, 10, 10, 9, 7, 5, 3, 1 };

// px up by the share of a way done: slow at the top, fast at the ground
fn rising(comptime ticks: u16) [ticks + 1]u8 {
    var out: [ticks + 1]u8 = undefined;
    for (&out, 0..) |*high, gone| {
        const share = @as(f32, @floatFromInt(gone)) / ticks;
        high.* = @intFromFloat(@round(highest * share * (2 - share)));
    }
    return out;
}

const lift_high = rising(entity_mob_vultures.lift_ticks);
const land_high = rising(entity_mob_vultures.fall_ticks);
// out of the sky over the first of its ticks, then low through him
const dive_down = 11;
const dive_high = rising(dive_down);

const up_high: Stance = .{ .pose = .walk1, .gone = true, .low = shield_low };

pub fn stance(seen: MobSeen, i: usize) Stance {
    const mobs = seen.mobs;
    if (seen_aloft(mobs, i)) return up_high;
    const timer = mobs.timer[i];
    const steps = mobs.walked[i] and seen.tick / step_ticks % 2 == 1;
    const walks: Pose = if (steps) .walk2 else .walk1;
    const wings: Pose = if (seen.tick / beat_ticks % 2 == 0) .land else .flap;
    const shiver: f32 = @floatFromInt(seen.tick / timing.shiver_ticks % 2);
    return switch (mobs.state[i]) {
        .patrol, .alert, .chase => .{ .pose = walks },
        .windup => .{ .pose = .wind, .dx = if (timer <= shivers_for) shiver else 0 },
        .lunge => if (entity_mob_vultures.stoops(mobs, i)) .{
            .pose = .dive,
            .high = dive_high[@min(dive_down, timer -| (dived - dive_down))],
        } else .{ .pose = .hit },
        .recover => recovers(mobs, i, walks),
        .open, .stagger => .{ .pose = .flap, .dx = shiver },
        .own => switch (entity_mob_vultures.phase_of(mobs, i)) {
            .rounds => up_high,
            .lifts => .{
                .pose = wings,
                .high = lift_high[entity_mob_vultures.lift_ticks -| timer],
            },
            .lands => .{ .pose = wings, .high = land_high[@min(timer, land_high.len - 1)] },
            .walks => .{ .pose = walks },
        },
        .down => falls(entity_mob_vultures.row.death - timer),
        .gap, .again, .guard, .flipped, .brace, .hiss, .bang, .vent, .turn => unreachable,
        .plant, .count, .burst, .cool, .fold, .blind, .roll, .fetch, .file => unreachable,
    };
}

const dived = entity_mob_vultures.stoop.active;

// no body to see: high over the view or still falling out of the sun
fn seen_aloft(mobs: *const Mobs, i: usize) bool {
    if (!mobs.aloft(i)) return false;
    return switch (entity_mob_vultures.phase_of(mobs, i)) {
        .lifts => mobs.state[i] != .own,
        .lands => mobs.state[i] != .own or mobs.timer[i] > entity_mob_vultures.fall_ticks,
        .rounds, .walks => true,
    };
}

fn recovers(mobs: *const Mobs, i: usize, walks: Pose) Stance {
    const gone = mobs.strike(i).recover -| mobs.timer[i];
    if (gone < landed_ticks) return .{ .pose = if (entity_mob_vultures.stoop.recover ==
        mobs.strike(i).recover) .flap else .hit };
    return .{ .pose = walks };
}

fn falls(gone: u16) Stance {
    if (gone >= fall_high.len) return .{ .pose = .hit, .loose = .heap };
    return .{ .pose = .hit, .high = fall_high[gone] };
}

// folded as it comes, spread and beating else
fn shade_of(seen: MobSeen, i: usize) LooseFrame {
    const mobs = seen.mobs;
    if (!entity_mob_vultures.stoops(mobs, i)) {
        const beat = (seen.tick + 5 * @as(u32, @intCast(i))) / shade_ticks % 2;
        return if (beat == 0) .shade1 else .shade2;
    }
    return switch (posed.drawn_way(mobs, i)) {
        .right, .left => .fold_r,
        .down => .fold_d,
        .up => .fold_u,
    };
}

const Eyes = std.EnumArray(Pose, [3]?LooseFrame);

// by pose and way (right, down, up)
const eyes = Eyes.init(.{
    .walk1 = .{ .eyes_walk1_r, .eyes_walk1_d, .eyes_walk1_u },
    .walk2 = .{ .eyes_walk2_r, .eyes_walk2_d, .eyes_walk2_u },
    .wind = .{ .eyes_wind_r, .eyes_wind_d, .eyes_wind_u },
    .hit = .{ .eyes_hit_r, .eyes_hit_d, null },
    .dive = .{ .eyes_dive_r, .eyes_dive_d, null },
    .land = .{ .eyes_land_r, .eyes_land_d, .eyes_land_u },
    .flap = .{ .eyes_flap_r, .eyes_flap_d, .eyes_flap_u },
});

/// by night its eyes, on the bird or gliding along with its shadow
pub fn skins(seen: MobSeen, i: usize, out: *[posed.most_skins]layout.Sprite) usize {
    const mobs = seen.mobs;
    if (!mobs.quiet or !mobs.alive(i)) return 0;
    const stood = stance(seen, i);
    const way = posed.drawn_way(mobs, i);
    const worn = if (stood.gone) .gleam else eyes.get(stood.pose)[
        switch (way) {
            .right, .left => 0,
            .down => 1,
            .up => 2,
        }
    ] orelse return 0;
    const feet = posed.feet_at(mobs, i);
    var drawn = posed.loose(.vultures, worn, feet, @floatFromInt(stood.high));
    if (way == .left) drawn = posed.mirrored(drawn, feet[0]);
    drawn.x += stood.dx;
    out[0] = cell.unlit(drawn);
    return 1;
}

// lower than this the body's own cast shadow says where it comes down
const own_shadow_from = 32;

/// the shadow of one high off the ground
pub fn add(sorted: *Sorted, seen: MobSeen, i: usize) void {
    const mobs = seen.mobs;
    const stood = stance(seen, i);
    if (!mobs.alive(i) or (!stood.gone and stood.high < own_shadow_from)) return;
    const feet = posed.feet_at(mobs, i);
    const shade = posed.loose(.vultures, shade_of(seen, i), feet, 0);
    const left = posed.drawn_way(mobs, i) == SheetStrip.Dir.left;
    sorted.add_ground(cell.flat(if (left) posed.mirrored(shade, feet[0]) else shade));
}

test "up high it is a shadow and no body, on the ground a body and no shadow" {
    const t = std.testing;
    const Game = @import("../../Game.zig");
    var game = Game.init_plain();
    game.mobs = .init(&.{.{ 640, 480 }}, &.{.vultures});
    const seen: MobSeen = .{
        .mobs = &game.mobs,
        .statuses = &game.statuses,
        .tick = 0,
        .player = &game.player,
        .grip = null,
    };
    for ([_]@TypeOf(game.mobs.state[0]){ .patrol, .recover, .stagger, .down }) |state| {
        game.mobs.state[0] = state;
        try t.expectEqual(game.mobs.aloft(0), stance(seen, 0).gone);
        var buffers: Sorted.Buffers(4, 4) = .{};
        var sorted = buffers.sorted();
        add(&sorted, seen, 0);
        try t.expectEqual(@intFromBool(game.mobs.aloft(0)), sorted.n_ground);
    }
}
