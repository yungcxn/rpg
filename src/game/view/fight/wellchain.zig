//! Well Chain's links, drawn live from the hand to the head
// kb/design/weapons.txt Well Chain moves

const std = @import("std");
const vecmath = @import("engine").vecmath;
const palette = @import("palette");
const particles = @import("../../fx/particles.zig");
const Sorted = @import("../Sorted.zig");
const engine = @import("engine");

const C = palette.Color;

// a link every `link_gap` px, by turns a ring seen flat (2 px, light) and one edge on (1 px,
// dark), each over its ink outline (a plus a px)
const link_gap = 2.5;
pub const max_links = 32;
pub const max_sprites = max_links * 3;

// the links by level look: the well's iron, the rusted chain, the crane's steel; then the hemp
// rope Boulderhead's millstone rolls out on (Millstone roll)
const tones = [4][2]C{
    .{ .sky, .blue }, .{ .orange, .rust }, .{ .snow, .blue }, .{ .sand, .orange },
};
pub const rope_look = 3;

/// the run from the hand to where the head starts; `sag` px the middle hangs below the line
pub const Run = struct { hand: [2]f32, head: [2]f32, sag: f32 };

/// the links of `run` in `look`, at the blade's sort key
pub fn add(sorted: *Sorted, run: Run, look: u2, key: f32) void {
    var out: [max_sprites]engine.frame.Sprite = undefined;
    for (sprites(run, look, &out)) |s| sorted.add_keyed(s, key);
}

/// the sprites, outlines first so no outline covers a link
pub fn sprites(
    run: Run,
    look: u2,
    out: *[max_sprites]engine.frame.Sprite,
) []const engine.frame.Sprite {
    const bend = [2]f32{
        (run.hand[0] + run.head[0]) / 2,
        (run.hand[1] + run.head[1]) / 2 + 2 * run.sag,
    };
    const along = [2]f32{ run.head[0] - run.hand[0], run.head[1] - run.hand[1] };
    const len = vecmath.len(along) + run.sag;
    const links: usize = @min(@as(usize, @intFromFloat(len / link_gap)), max_links);
    if (links < 2) return out[0..0];
    var at: [max_links][2]f32 = undefined;
    var shapes: [max_links]particles.Shape = undefined;
    for (1..links) |k| {
        const t = @as(f32, @floatFromInt(k)) / @as(f32, @floatFromInt(links));
        at[k] = curve(run.hand, bend, run.head, t);
        const flat = k % 2 == 0;
        shapes[k] = if (flat) shape_along(tangent(run.hand, bend, run.head, t)) else .dot;
    }
    const ink = particles.shape_cell(.plus, .ink, false);
    var n: usize = 0;
    for (1..links) |k| {
        const both = pixels(at[k], shapes[k]);
        out[n] = dot(both[0], ink);
        n += 1;
        if (shapes[k] == .dot) continue;
        out[n] = dot(both[1], ink);
        n += 1;
    }
    const tone = tones[look];
    for (1..links) |k| {
        const color = if (shapes[k] == .dot) tone[1] else tone[0];
        out[n] = dot(at[k], particles.shape_cell(shapes[k], color, false));
        n += 1;
    }
    return out[0..n];
}

fn dot(p: [2]f32, cell: u32) engine.frame.Sprite {
    const o = particles.origin;
    return engine.cell.flat(
        engine.cell.sprite(@floor(p[0]) - o[0], @floor(p[1]) - o[1], cell, 1, 1),
    );
}

fn curve(a: [2]f32, b: [2]f32, c: [2]f32, t: f32) [2]f32 {
    const u = 1 - t;
    return .{
        u * u * a[0] + 2 * u * t * b[0] + t * t * c[0],
        u * u * a[1] + 2 * u * t * b[1] + t * t * c[1],
    };
}

fn tangent(a: [2]f32, b: [2]f32, c: [2]f32, t: f32) [2]f32 {
    return .{
        (1 - t) * (b[0] - a[0]) + t * (c[0] - b[0]),
        (1 - t) * (b[1] - a[1]) + t * (c[1] - b[1]),
    };
}

// a flat ring's 2 px shape along the chain: across, upright or on either diagonal
fn shape_along(d: [2]f32) particles.Shape {
    const ax = @abs(d[0]);
    const ay = @abs(d[1]);
    if (ax >= 2 * ay) return .wide;
    if (ay >= 2 * ax) return .tall;
    return if (d[0] * d[1] > 0) .slash else .lash;
}

// the px a shape inks put at `p` (particles' shape cells, from their origin px)
fn pixels(p: [2]f32, shape: particles.Shape) [2][2]f32 {
    return switch (shape) {
        .wide => .{ p, .{ p[0] + 1, p[1] } },
        .tall => .{ p, .{ p[0], p[1] - 1 } },
        .slash => .{ .{ p[0], p[1] - 1 }, .{ p[0] + 1, p[1] } },
        .lash => .{ p, .{ p[0] + 1, p[1] - 1 } },
        else => .{ p, p },
    };
}

test "chain: links run from the hand to the head, outlines first, a hanging run sags" {
    var out: [max_sprites]engine.frame.Sprite = undefined;
    const taut = sprites(.{ .hand = .{ 0, 0 }, .head = .{ 20, 0 }, .sag = 0 }, 0, &out);
    try std.testing.expect(taut.len >= 7 * 2);
    const o = particles.origin;
    var lowest: f32 = 0;
    for (taut) |s| lowest = @max(lowest, s.y + o[1]);
    try std.testing.expect(lowest <= 1);
    var hung: [max_sprites]engine.frame.Sprite = undefined;
    const sag = sprites(.{ .hand = .{ 0, 0 }, .head = .{ 20, 0 }, .sag = 4 }, 1, &hung);
    lowest = 0;
    for (sag) |s| lowest = @max(lowest, s.y + o[1]);
    try std.testing.expect(lowest >= 3);
    try std.testing.expectEqual(particles.shape_cell(.plus, .ink, false), sag[0].cell);
}
