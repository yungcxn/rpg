//! the umbrella as the strips call it (drawn by the game's files), what only other sets draw

const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const cloth = cyborg_drawn.cloth;
const light = cyborg_drawn.umbrella_glow;

const Color = kit.Color;
const Scratch = cyborg_drawn.Scratch;
const float = kit.float;
const ground = kit.ground;

pub const spans = cloth.spans;
pub const dew = cloth.dew;
pub const accents = cloth.accents;
pub const Mood = cloth.Mood;
pub const Look = cloth.Look;
pub const tip = cloth.tip;
pub const draw = cloth.draw;
pub const glint = cloth.glint;

/// a layer of the whole strip's frame
pub fn whole(c: Canvas) Scratch {
    var scratch: Scratch = undefined;
    scratch.begin(.{ 0, 0 }, .{ c.w, c.h });
    return scratch;
}

pub const Pop = struct { seed: usize, size: f64, colors: []const Color, level: usize };

pub fn pop(c: Canvas, at: [2]f64, age: usize, how: Pop) void {
    var scratch = whole(c);
    light.pop(c, &scratch, at, age, .{
        .ground = ground,
        .seed = how.seed,
        .size = how.size,
        .colors = how.colors,
        .level = how.level,
    });
}

pub fn needle(c: Canvas, from: [2]f64, how: light.Needle) void {
    var scratch = whole(c);
    light.needle(c, &scratch, from, how);
}

pub fn bolt(c: Canvas, at: [2]f64, how: light.Bolt) void {
    var scratch = whole(c);
    light.bolt(c, &scratch, at, how);
}

pub fn motes(c: Canvas, at: [2]f64, age: usize, seed: usize, level: usize, count: usize) void {
    light.motes(c, at, age, .{ .ground = ground, .seed = seed, .level = level, .n = count });
}

pub const Flower = cyborg_drawn.flower.Bloom;

pub fn flower(c: Canvas, x: f64, age: usize, how: Flower) void {
    var scratch = whole(c);
    cyborg_drawn.flower.blooms(c, &scratch, .{ x, ground }, age, how);
}

/// three steps of a ramp, `marks` where the second and the third begin
pub fn step(value: f64, marks: [2]f64, tones: [3]Color) Color {
    if (value < marks[0]) return tones[0];
    return if (value < marks[1]) tones[1] else tones[2];
}

/// a drop that falls: a heavy round belly, the short tail its fall draws out of it
pub fn raindrop(c: Canvas, layer: Canvas, at: [2]f64, tail: f64, level: usize) void {
    const top = [2]f64{ at[0], at[1] - 3 - tail };
    kit.bar(layer, top, .{ at[0], at[1] - 1 }, 0.6, 4.6, &.{ .sky, .blue });
    layer.disc(at[0], at[1], 3, .blue, 1);
    layer.disc(at[0], at[1], 2.4, .sky, 1);
    layer.disc(at[0] - 0.8, at[1] - 0.8, 1.2, .snow, 1);
    if (level > 1) layer.line(top[0], top[1] - 3, top[0], top[1], &.{accents[level][1]});
    kit.lay(c, layer, .navy, ground + 2);
}

/// a rib off the umbrella: a steel needle, a rag of cloth at its joint; `at` is its point, `out`
/// how much of it has come out of the cloth
pub fn rib(layer: Canvas, at: [2]f64, aim: f64, wave: f64, level: usize, out: f64) void {
    const root = kit.polar(at, aim + 180, @min(out, rib_long));
    layer.line(root[0], root[1], at[0], at[1], &.{.sky});
    const neck = kit.polar(at, aim + 180, 5);
    layer.line(neck[0], neck[1], at[0], at[1], &.{.snow});
    const lit = kit.polar(neck, aim + 90, 1);
    layer.line(neck[0], neck[1], lit[0], lit[1], &.{.snow});
    if (out < rib_long) return;
    for (0..5) |k| {
        const d = float(k);
        const base = kit.polar(at, aim + 180, rib_long - 1 - d);
        const wide = (4 - d) * 0.8 + wave * 0.7 * (1 - d / 5);
        const side = kit.polar(base, aim + 90, @max(0.6, wide));
        layer.line(base[0], base[1], side[0], side[1], &.{if (k < 2) .pink else .peach});
    }
    layer.disc(root[0], root[1], 1.5 + 0.2 * float(level), accents[level][1], 1);
    layer.put(root[0], root[1], accents[level][0]);
    layer.put(root[0], root[1] - 1, .snow);
}

pub const rib_long = 15;

/// he drops point first: a wedge of light over him, a white one before his feet
pub fn plunge(c: Canvas, layer: Canvas, x: f64, lift: f64, age: usize, level: usize) void {
    const foot = [2]f64{ x + 2, ground - lift + 1 };
    const top = [2]f64{ foot[0], @max(0, foot[1] - 20 - 9 * float(age)) };
    const waist = [2]f64{ foot[0], foot[1] - 7 };
    const lit = accents[level][1];
    kit.bar(layer, top, waist, 1, 13 + 2 * float(level), &.{ lit, .pink, .peach, .purple });
    kit.bar(layer, waist, .{ foot[0], foot[1] + 7 }, 13, 0.6, &.{ .snow, .peach });
    if (age > 1) kit.tear(layer, 0.18, age);
    kit.lay(c, layer, .purple, ground + 2);
}
