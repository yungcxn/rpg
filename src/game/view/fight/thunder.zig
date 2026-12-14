//! A Billion Volt's marks: a crackling ring where a strike is called and while the heavy is held

// a called strike's ring closes in from wider as its beat runs out; the held heavy's ring
// pulses on the mark, growing with the charge
const std = @import("std");
const palette = @import("palette");
const particles = @import("../../fx/particles.zig");
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const engine = @import("engine");
const Thunder = @import("../../systems/scrolls/Thunder.zig");

// a ring's dots: one every `dot_gap` px of its length, never fewer than `dots_least` (a storm's
// full ring reaches `dots_most`)
const dot_gap = 4;
const dots_least = 24;
const dots_most = 96;
pub const max_sprites = (Thunder.max + 1) * dots_most;
const flicker_ticks = 3;

pub fn add(sorted: *Sorted, game: *const Game) void {
    for (game.thunder.strikes.items) |s| {
        if (s.left == 0) continue;
        // let go, the ring goes on from where and how wide the charge left it, then tightens
        // toward the beat, flickering faster as it closes
        const r = Thunder.radius(game, s.charge);
        const closing = @as(f32, @floatFromInt(s.left)) / Thunder.delay;
        const beat: u32 = if (s.left > Thunder.delay / 2) flicker_ticks else 1;
        ring(sorted, s.at, r * (tight + (1 - tight) * closing), lit_at(game.tick, beat));
    }
    if (Thunder.marker(game)) |m| ring(
        sorted,
        m.at,
        m.radius,
        lit_at(game.tick, flicker_ticks),
    );
}

fn lit_at(tick: u32, beat: u32) palette.Color {
    return if (tick / beat % 2 == 0) .snow else .sky;
}

// the closing ring's last size, a share of the strike's reach
const tight = 0.45;
// a ring lies on the ground: this much as tall as wide
const flat = 0.6;

// a ring of dots lying flat on the ground around `at`, as dense at every width
fn ring(sorted: *Sorted, at: [2]f32, r: f32, color: palette.Color) void {
    const cell = particles.shape_cell(.dot, color, true);
    const n = dots_of(r);
    for (0..n) |k| {
        const a = std.math.tau * @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(n));
        const x = @round(at[0] + @cos(a) * r) - particles.origin[0];
        const y = @round(at[1] + @sin(a) * r * flat) - particles.origin[1];
        sorted.add_ground(engine.cell.flat(engine.cell.sprite(x, y, cell, 1, 1)));
    }
}

// the dots a ring of radius `r` takes: its length (the flat ellipse, ramanujan's) over the gap
fn dots_of(r: f32) usize {
    const a = r;
    const b = r * flat;
    const length = std.math.pi * (3 * (a + b) - @sqrt((3 * a + b) * (a + 3 * b)));
    const n: usize = @intFromFloat(@round(length / dot_gap));
    return std.math.clamp(n, dots_least, dots_most);
}

test "a ring keeps its dots about a gap apart at every width, the widest within the cap" {
    try std.testing.expectEqual(@as(usize, dots_least), dots_of(4));
    const wide = dots_of(32);
    try std.testing.expect(wide > dots_least);
    var storm = Game.init();
    storm.weather_forced = .{ .kind = .storm, .strength = 1 };
    try std.testing.expect(dots_of(Thunder.radius(&storm, 1)) < dots_most);
}
