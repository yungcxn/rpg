//! the survey tripod in play: its beam row, count phases, lens, leg steps and sounds

const std = @import("std");
const Mobs = @import("../Mobs.zig");
const sfx = @import("../../audio/sfx.zig");
const recipes = @import("recipes");

const engine = @import("engine");
const kinds = @import("kinds.zig");
const types = @import("types.zig");
pub const row = kinds.table.get(.tripod);
pub const beam = row.beam.?;

comptime {
    const tick = 1.0 / 60.0;
    const rise = @as(f32, beam.blink - beam.snow - 1) * tick;
    const last = @as(f32, beam.count - beam.blink - beam.blink_ticks) * tick;
    if (@abs(recipes.tripod_whine_rise - rise) > 1e-4 or
        @abs(recipes.tripod_blink - @as(f32, beam.blink_ticks) * tick) > 1e-4 or
        @abs(recipes.tripod_whine_last - last) > 1e-4)
        @compileError("the tripod's whine no longer matches its beam's blink and burst");
}

pub const seek_swing = 10;
pub const wander_swing = 17;
pub const lens_px = std.EnumArray(engine.Strip.Dir, [3]?@Vector(2, f32)).init(.{
    .down = .{ .{ 24, 11 }, .{ 24, 16 }, .{ 24, 9 } },
    .up = .{ null, null, null },
    .right = .{ .{ 31, 8 }, null, .{ 29, 6 } },
    .left = .{ .{ 16, 8 }, null, .{ 18, 6 } },
});
const lens_behind = @Vector(2, f32){ 23, 5 };

pub const Phase = enum { sight, focus, snow, blink, burst };

pub fn phase(r: *const Mobs, i: usize) ?Phase {
    if (r.state[i] == .burst) return .burst;
    if (r.state[i] != .count or r.tripods.of(i).count == 0) return null;
    const c = r.tripods.of(i).count;
    if (c >= beam.blink and c < beam.blink + beam.blink_ticks) return .blink;
    if (c >= beam.snow) return .snow;
    return if (c >= beam.focus) .focus else .sight;
}

pub fn lens_at(r: *const Mobs, i: usize) @Vector(2, f32) {
    const core = lens_px.get(engine.Strip.facing(r.face[i]))[0] orelse lens_behind;
    return r.pos[i] + core;
}

pub const Heard = struct { s: recipes.Id, pitch: i8 = 0 };
pub fn sound(r: *const Mobs, i: usize, e: ?types.Event, tick: u32) ?Heard {
    if (e) |ev| return .{
        .s = switch (ev) {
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
    const c = r.tripods.of(i).count;
    if (r.state[i] == .count and r.tripods.of(i).lost == 0 and c > 0) {
        if (c == beam.snow + 1) return .{ .s = .tripod_whine };
        if (c >= beam.snow) return null;
        const every: u8 = if (c >= beam.focus) 8 else 15;
        if (c % every != 0) return null;
        const up: i32 = @divTrunc(@as(i32, c) * max_pitch, beam.count);
        return .{ .s = .tripod_tick, .pitch = @intCast(up) };
    }
    const leg = stepped(r, i, tick) orelse return null;
    return .{ .s = if (leg == 1) .tripod_step_b else .tripod_step };
}

pub const feet_px = [3]@Vector(2, f32){ .{ 0, 3 }, .{ 13, -3 }, .{ -13, -3 } };
pub fn stepped(r: *const Mobs, i: usize, tick: u32) ?usize {
    if (!r.walked[i] or tick == 0) return null;
    const swing: u32 = if (r.state[i] == .chase) seek_swing else wander_swing;
    if (tick % swing != 0) return null;
    return (tick / swing + 2) % 3;
}
const max_pitch = 105;

// the beam state, one row each: seen ticks, beam end, seek tile, burst and leg knocks
pub const Row = struct {
    count: u8 = 0,
    lost: u8 = 0,
    beam: @Vector(2, f32) = .{ 0, 0 },
    goal: u16 = 0,
    step: u16 = 0,
    spent: bool = false,
    legs: u8 = 0,
    leg_clock: u8 = 0,
};

pub const Tripods = engine.Slots(Row, types.max);
