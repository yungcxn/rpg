//! Well Chain's links, drawn live from the hand to the head
// kb/design/weapons.txt Well Chain moves

const std = @import("std");
const palette = @import("palette");
const fx_particles = @import("../../fx/particles.zig");
const fx_particles_kinds = @import("../../fx/particles/kinds.zig");
const Sorted = @import("../Sorted.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");
const engine_vecmath = @import("engine:vecmath.zig");

// a link every `link_gap` px, by turns a ring seen flat (2 px, light) and one edge on (1 px,
// dark), each over its ink outline (a plus a px)
const link_gap = 2.5;
pub const max_links = 32;
pub const max_sprites = max_links * 3;

// the links by level look: the well's iron, the rusted chain, the crane's steel; then the hemp
// rope Boulderhead's millstone rolls out on (Millstone roll)
const tones = [4][2]palette.Color{
    .{ .sky, .blue }, .{ .orange, .rust }, .{ .snow, .blue }, .{ .sand, .orange },
};
pub const rope_look = 3;

/// the run from the hand to where the head starts; `sag` px the middle hangs below the line
pub const Run = struct { hand: [2]f32, head: [2]f32, sag: f32 };

/// the links of `run` in `look`, at the blade's sort key
pub fn add(sorted: *Sorted, run: Run, look: u2, key: f32) void {
    var out: [max_sprites]engine_shaders_layout.Sprite = undefined;
    for (sprites(run, look, &out)) |sprite| sorted.add_keyed(sprite, key);
}

/// the sprites, outlines first so no outline covers a link
pub fn sprites(
    run: Run,
    look: u2,
    out: *[max_sprites]engine_shaders_layout.Sprite,
) []const engine_shaders_layout.Sprite {
    const bend = [2]f32{
        (run.hand[0] + run.head[0]) / 2,
        (run.hand[1] + run.head[1]) / 2 + 2 * run.sag,
    };
    const along = [2]f32{ run.head[0] - run.hand[0], run.head[1] - run.hand[1] };
    const len = engine_vecmath.len(along) + run.sag;
    const links: usize = @min(@as(usize, @intFromFloat(len / link_gap)), max_links);
    if (links < 2) return out[0..0];
    var at: [max_links][2]f32 = undefined;
    var shapes: [max_links]fx_particles_kinds.Shape = undefined;
    for (1..links) |link| {
        const share = @as(f32, @floatFromInt(link)) / @as(f32, @floatFromInt(links));
        at[link] = curve(run.hand, bend, run.head, share);
        const flat = link % 2 == 0;
        shapes[link] = if (flat) shape_along(tangent(run.hand, bend, run.head, share)) else .dot;
    }
    const ink = fx_particles.shape_cell(.plus, .ink, false);
    var n: usize = 0;
    for (1..links) |link| {
        const both = pixels(at[link], shapes[link]);
        out[n] = dot(both[0], ink);
        n += 1;
        if (shapes[link] == .dot) continue;
        out[n] = dot(both[1], ink);
        n += 1;
    }
    const tone = tones[look];
    for (1..links) |link| {
        const color = if (shapes[link] == .dot) tone[1] else tone[0];
        out[n] = dot(at[link], fx_particles.shape_cell(shapes[link], color, false));
        n += 1;
    }
    return out[0..n];
}

fn dot(at: [2]f32, cell: u32) engine_shaders_layout.Sprite {
    const origin = fx_particles.origin;
    return engine_sheet_cell.flat(
        engine_sheet_cell.sprite(@floor(at[0]) - origin[0], @floor(at[1]) - origin[1], cell, 1, 1),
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
fn shape_along(direction: [2]f32) fx_particles_kinds.Shape {
    const run_x = @abs(direction[0]);
    const run_y = @abs(direction[1]);
    if (run_x >= 2 * run_y) return .wide;
    if (run_y >= 2 * run_x) return .tall;
    return if (direction[0] * direction[1] > 0) .slash else .lash;
}

// the px a shape inks put at `p` (particles' shape cells, from their origin px)
fn pixels(at: [2]f32, shape: fx_particles_kinds.Shape) [2][2]f32 {
    return switch (shape) {
        .wide => .{ at, .{ at[0] + 1, at[1] } },
        .tall => .{ at, .{ at[0], at[1] - 1 } },
        .slash => .{ .{ at[0], at[1] - 1 }, .{ at[0] + 1, at[1] } },
        .lash => .{ at, .{ at[0] + 1, at[1] - 1 } },
        else => .{ at, at },
    };
}

test "chain: links run from the hand to the head, outlines first, a hanging run sags" {
    var out: [max_sprites]engine_shaders_layout.Sprite = undefined;
    const taut = sprites(.{ .hand = .{ 0, 0 }, .head = .{ 20, 0 }, .sag = 0 }, 0, &out);
    try std.testing.expect(taut.len >= 7 * 2);
    const origin = fx_particles.origin;
    var lowest: f32 = 0;
    for (taut) |sprite| lowest = @max(lowest, sprite.y + origin[1]);
    try std.testing.expect(lowest <= 1);
    var hung: [max_sprites]engine_shaders_layout.Sprite = undefined;
    const sag = sprites(.{ .hand = .{ 0, 0 }, .head = .{ 20, 0 }, .sag = 4 }, 1, &hung);
    lowest = 0;
    for (sag) |sprite| lowest = @max(lowest, sprite.y + origin[1]);
    try std.testing.expect(lowest >= 3);
    try std.testing.expectEqual(fx_particles.shape_cell(.plus, .ink, false), sag[0].cell);
}
