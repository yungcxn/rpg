//! A Billion Volt's marks: a crackling ring where a strike is called and while the heavy is held

const engine_fixed = @import("engine:fixed.zig");
// a called strike's ring closes in from wider as its beat runs out; the held heavy's ring
// pulses on the mark, growing with the charge
const std = @import("std");
const palette = @import("palette");
const fx_particle = @import("../../fx/particle.zig");
const Game = @import("../../Game.zig");
const Seen = @import("Seen.zig");
const EngineSorted = @import("engine:Sorted.zig");
const zap = @import("zap.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const SystemWeaponThunder = @import("../../system/weapon/Thunder.zig");

// a ring's dots: one every `dot_gap` px of its length, never fewer than `dots_least` (a storm's
// full ring reaches `dots_most`)
const dot_gap = 4;
const dots_least = 24;
const dots_most = 96;
pub const max_sprites = (SystemWeaponThunder.max + 1) * dots_most;
const flicker_ticks = 3;

pub fn add(sorted: *EngineSorted, seen: Seen) void {
    const thunder = &seen.runs.thunder;
    zap.add(sorted, &thunder.zaps);
    for (thunder.strikes.items) |strike| {
        if (strike.left == 0) continue;
        // let go, the ring goes on from where and how wide the charge left it, then tightens
        // toward the beat, flickering faster as it closes
        const wide = SystemWeaponThunder.radius(seen.weather, strike.charge);
        const radius = engine_fixed.float_of(wide);
        const closing = @as(f32, @floatFromInt(strike.left)) / SystemWeaponThunder.delay;
        const beat: u32 = if (strike.left > SystemWeaponThunder.delay / 2) flicker_ticks else 1;
        const shrunk = radius * (tight_share + (1 - tight_share) * closing);
        ring(sorted, engine_fixed.to_float(strike.at), shrunk, lit_at(seen.tick, beat));
    }
    if (thunder.marker(seen.player, seen.weather)) |mark| ring(
        sorted,
        engine_fixed.to_float(mark.at),
        engine_fixed.float_of(mark.radius),
        lit_at(seen.tick, flicker_ticks),
    );
}

pub fn hand(_: *EngineSorted, _: Seen, _: engine_shader_layout.Sprite, _: f32) bool {
    return false;
}

fn lit_at(tick: u32, beat: u32) palette.Color {
    return if (tick / beat % 2 == 0) .snow else .sky;
}

// the closing ring's last size, a share of the strike's reach
const tight_share = 0.45;
// a ring lies on the ground: this much as tall as wide
const flat_ratio = 0.6;

// a ring of dots lying flat on the ground around `at`, as dense at every width
fn ring(sorted: *EngineSorted, at: [2]f32, radius: f32, color: palette.Color) void {
    dotted(sorted, at, .{ radius, radius * flat_ratio }, dots_of(radius), color);
}

/// `dots` dots spread evenly round the ellipse of `radii` lying flat on the ground around `at`
pub fn dotted(
    sorted: *EngineSorted,
    at: [2]f32,
    radii: [2]f32,
    dots: usize,
    color: palette.Color,
) void {
    const cell = fx_particle.shape_cell(.dot, color, true);
    // one sincos for the step, each dot the last one turned by it
    const step = std.math.tau / @as(f32, @floatFromInt(dots));
    const turn = [2]f32{ @cos(step), @sin(step) };
    var way = [2]f32{ 1, 0 };
    for (0..dots) |_| {
        const x = @round(at[0] + way[0] * radii[0]) - fx_particle.origin[0];
        const y = @round(at[1] + way[1] * radii[1]) - fx_particle.origin[1];
        sorted.add_ground(engine_sheet_cell.flat(engine_sheet_cell.sprite(x, y, cell, 1, 1)));
        way = .{ way[0] * turn[0] - way[1] * turn[1], way[0] * turn[1] + way[1] * turn[0] };
    }
}

/// an ellipse's length (ramanujan's)
pub fn perimeter(radii: [2]f32) f32 {
    const a = radii[0];
    const b = radii[1];
    return std.math.pi * (3 * (a + b) - @sqrt((3 * a + b) * (a + 3 * b)));
}

// the dots a ring of radius `r` takes: its length over the gap
fn dots_of(radius: f32) usize {
    const length = perimeter(.{ radius, radius * flat_ratio });
    const dots: usize = @intFromFloat(@round(length / dot_gap));
    return std.math.clamp(dots, dots_least, dots_most);
}

test "a ring keeps its dots about a gap apart at every width, the widest within the cap" {
    try std.testing.expectEqual(@as(usize, dots_least), dots_of(4));
    const wide = dots_of(32);
    try std.testing.expect(wide > dots_least);
    var storm = Game.init();
    storm.weather_forced = .{ .kind = .storm, .strength = 1 };
    const full = SystemWeaponThunder.full;
    const widest = engine_fixed.float_of(SystemWeaponThunder.radius(storm.weather(), full));
    try std.testing.expect(dots_of(widest) < dots_most);
}
