//! A Billion Volt's marks: a crackling ring where a strike is called and while the heavy is held

// a called strike's ring closes in from wider as its beat runs out; the held heavy's ring
// pulses on the mark, wider once the charge is full
const std = @import("std");
const palette = @import("palette");
const particles = @import("../../fx/particles.zig");
const Game = @import("../../Game.zig");
const Sorted = @import("../Sorted.zig");
const engine = @import("engine");
const Thunder = @import("../../Game/scrolls/Thunder.zig");

const ring_dots = 24;
pub const max_sprites = (Thunder.max + 1) * ring_dots;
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

// a ring of dots lying flat on the ground around `at`
fn ring(sorted: *Sorted, at: [2]f32, r: f32, color: palette.Color) void {
    const cell = particles.shape_cell(.dot, color, true);
    for (0..ring_dots) |k| {
        const a = std.math.tau * @as(f32, @floatFromInt(k)) / ring_dots;
        const x = @round(at[0] + @cos(a) * r) - particles.origin[0];
        const y = @round(at[1] + @sin(a) * r * 0.6) - particles.origin[1];
        sorted.add_ground(engine.cell.flat(engine.cell.sprite(x, y, cell, 1, 1)));
    }
}
