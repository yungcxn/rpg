//! A Billion Volt's marks: a crackling ring where a strike is called and while the heavy is held

// a called strike's ring closes in from wider as its beat runs out; the held heavy's ring
// pulses on the mark, wider once the charge is full
const std = @import("std");
const art = @import("../../art/art.zig");
const palette = @import("palette");
const particles = @import("../../land/particles.zig");
const Game = @import("../../Game.zig");
const Dynamic = @import("dynamic.zig");
const Thunder = Game.Thunder;

const ring_dots = 24;
pub const max_sprites = (Thunder.max + 1) * ring_dots;
const flicker_ticks = 3;

pub fn add(dyn: *Dynamic, game: *const Game) void {
    for (game.thunder.strikes) |s| {
        if (s.left == 0) continue;
        const r = Thunder.radius(game, s.charge);
        const closing = @as(f32, @floatFromInt(s.left)) / Thunder.delay;
        ring(dyn, s.at, r * (1 + 0.6 * closing), if (s.left % 2 == 0) .snow else .sky);
    }
    if (Thunder.marker(game)) |m| {
        const lit = game.tick / flicker_ticks % 2 == 0;
        ring(dyn, m.at, m.radius, if (lit) .snow else .sky);
    }
}

// a ring of dots lying flat on the ground around `at`
fn ring(dyn: *Dynamic, at: [2]f32, r: f32, color: palette.Color) void {
    const cell = particles.shape_cell(.dot, color, true);
    for (0..ring_dots) |k| {
        const a = std.math.tau * @as(f32, @floatFromInt(k)) / ring_dots;
        const x = @round(at[0] + @cos(a) * r) - particles.origin[0];
        const y = @round(at[1] + @sin(a) * r * 0.6) - particles.origin[1];
        dyn.add_ground(art.flat(art.sprite(x, y, cell, 1, 1)));
    }
}
