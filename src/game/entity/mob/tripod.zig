//! the survey tripod in play: its beam row, count phases, lens, leg steps and sounds

const fixed = @import("engine:fixed.zig");
const std = @import("std");
const Mobs = @import("../Mobs.zig");
const recipe = @import("recipe");

const game_fight_status = @import("../../fight/status.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const cue = @import("cue.zig");
const mob_kind = @import("kind.zig");
const entity_mob = @import("../mob.zig");

pub const row = mob_kind.kind_row(.{
    // three long jointed legs: the mist stiffens them, the grime clogs every knee, a knife finds
    // a tendon on each
    .resist = game_fight_status.resist(.{ .slow = .weak, .gunk = .weak, .hamstrung = .weak }),
    .heft = .big,
    .shies_light = false,
    .sound_falls_off = true,
    .hp = 80,
    .poise = 5,
    .back = 2,
    .senses = .{ .spot = fixed.sub(128), .give_up = fixed.sub(224) },
    .size = 48,
    .body = .{ 16, 6, 16, 38 },
    .base = .{ 17, 39, 14, 6 },
    .feet_dy = 17,
    .attacks = &[_]mob_kind.Attack{kick},
    .flip = 75,
    .death = 45,
    .wreck_sound = .tripod_death,
    .run = fixed.sub(0.6),
    .beam = mob_kind.Beam{
        .range = fixed.sub(144),
        .near = fixed.sub(48),
        .prefer = fixed.sub(96),
        .view = .{ fixed.sub(152), fixed.sub(82) },
        .lens = fixed.sub(36),
        .plant = 8,
        .count = 150,
        .focus = 90,
        .snow = 126,
        .blink = 136,
        .blink_ticks = 2,
        .grace = 8,
        .follow = fixed.sub(2.0),
        .active = 6,
        .cool = 90,
        .length = fixed.sub(160),
        .harm = 30,
        .soft = 2,
        .plan = 12,
        .lead = 30,
        .lead_most = fixed.sub(48),
        .wake = fixed.sub(32),
    },
    .footing = mob_kind.Footing{ .legs = 2, .window = 90 },
});
pub const beam = row.beam.?;

const kick: mob_kind.Attack = .{
    .reach = fixed.sub(24),
    .windup = 16,
    .lock = 10,
    .active = 5,
    .recover = 24,
    .speed = fixed.sub(0.6),
    .harm = 10,
    .claw = fixed.sub(10),
};

comptime {
    const tick = 1.0 / 60.0;
    const rise = @as(f32, beam.blink - beam.snow - 1) * tick;
    const last = @as(f32, beam.count - beam.blink - beam.blink_ticks) * tick;
    const blink = @as(f32, beam.blink_ticks) * tick;
    const rise_off = @abs(recipe.tripod_whine_rise - rise) > 1e-4;
    const blink_off = @abs(recipe.tripod_blink - blink) > 1e-4;
    const last_off = @abs(recipe.tripod_whine_last - last) > 1e-4;
    if (rise_off or blink_off or last_off)
        @compileError("the tripod's whine no longer matches its beam's blink and burst");
}

pub const seek_swing = 10;
pub const wander_swing = 17;
pub const lens_px = std.EnumArray(SheetStrip.Dir, [3]?@Vector(2, f32)).init(.{
    .down = .{ .{ 24, 11 }, .{ 24, 16 }, .{ 24, 9 } },
    .up = .{ null, null, null },
    .right = .{ .{ 31, 8 }, null, .{ 29, 6 } },
    .left = .{ .{ 16, 8 }, null, .{ 18, 6 } },
});
const lens_behind = @Vector(2, f32){ 23, 5 };

pub const Phase = enum { sight, focus, snow, blink, burst };

pub fn phase(mobs: *const Mobs, i: usize) ?Phase {
    if (mobs.state[i] == .burst) return .burst;
    if (mobs.state[i] != .count or mobs.tripods.of(i).count == 0) return null;
    const count = mobs.tripods.of(i).count;
    if (count >= beam.blink and count < beam.blink + beam.blink_ticks) return .blink;
    if (count >= beam.snow) return .snow;
    return if (count >= beam.focus) .focus else .sight;
}

// FIXME wpx: starts from the floored px(pos) while callers subtract it from the subpixel
//   feet (mob_turn shoot, hit.zig zap): smoke and fleck heights wobble 0-1 px as it walks;
//   fix: one basis, the callers take px(feet)
/// in whole px (the view and the beam's draw)
pub fn lens_at(mobs: *const Mobs, i: usize) @Vector(2, f32) {
    const core = lens_px.get(SheetStrip.facing(mobs.face[i]))[0] orelse lens_behind;
    const at: @Vector(2, f32) = @floatFromInt(fixed.px(mobs.pos[i]));
    return at + core;
}

pub fn sound(mobs: *const Mobs, i: usize, event: ?entity_mob.Event, tick: u32) ?cue.Heard {
    if (event) |happened| return .{
        .sound = switch (happened) {
            .alert => .tripod_spot,
            .windup => .tripod_cock,
            .lunge => .tripod_stab,
            .plant => .tripod_plant,
            .burst => .tripod_crack,
            .lost => .tripod_lost,
            .cool => .tripod_cool,
            .fold => .tripod_fold,
            .wake => .tripod_wake,
            .hiss, .bang, .vent, .ring => unreachable,
            .brake, .blind, .slam, .bump, .fetch, .caught, .jammed, .scent => unreachable,
        },
    };
    const count = mobs.tripods.of(i).count;
    const counting = mobs.state[i] == .count and mobs.tripods.of(i).lost == 0;
    if (counting and count > 0) {
        if (count == beam.snow + 1) return .{ .sound = .tripod_whine };
        if (count >= beam.snow) return null;
        const every: u8 = if (count >= beam.focus) 8 else 15;
        if (count % every != 0) return null;
        const up: i32 = @divTrunc(@as(i32, count) * max_pitch, beam.count);
        return .{ .sound = .tripod_tick, .pitch = @intCast(up) };
    }
    const leg = stepped(mobs, i, tick) orelse return null;
    return .{ .sound = if (leg == 1) .tripod_step_b else .tripod_step };
}

pub const feet_px = [3]@Vector(2, f32){ .{ 0, 3 }, .{ 13, -3 }, .{ -13, -3 } };
pub fn stepped(mobs: *const Mobs, i: usize, tick: u32) ?usize {
    if (!mobs.walked[i] or tick == 0) return null;
    const swing: u32 = if (mobs.state[i] == .chase) seek_swing else wander_swing;
    if (tick % swing != 0) return null;
    return (tick / swing + 2) % 3;
}
const max_pitch = 105;

// the beam state, one row each: seen ticks, beam end, seek tile, burst and leg knocks
pub const Row = struct {
    count: u8 = 0,
    lost: u8 = 0,
    // where the beam points, in subpixels
    beam: @Vector(2, i32) = .{ 0, 0 },
    goal: u16 = 0,
    step: u16 = 0,
    spent: bool = false,
    legs: u8 = 0,
    leg_clock: u8 = 0,
};

pub const Tripods = @import("engine:data/slots.zig").Of(Row, entity_mob.max);
