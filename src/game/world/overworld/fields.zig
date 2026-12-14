//! flora fields, forests, decor and hatch clusters over the builder

const std = @import("std");
const flora = @import("../flora.zig");
const grid = @import("grid.zig");
const Builder = @import("Builder.zig");

const bake = @import("bake.zig");
const art_ground = @import("../../art/ground.zig");
const engine = @import("engine");

const patch_h = 2 * engine.layout.tile_px;
const patch_rows = 18;
const patch_overlap = engine.layout.tile_px;
const hatch_cell = 7;
const hatch_chance = 40;
const hatch_radius = [_]i32{ 18, 30, 44, 60 };
const hatch_gap = [_]i32{ 18, 20, 23 };
const hatch_rim_thin = 75;
const hatch_lone = 2;
const jitter_span = 9;
const nudge_span = 7;
const hatch_radius_salt = 7919;
const hatch_gap_salt = 104729;

pub fn flower_field(b: *Builder, x0: i32, y0: i32, x1: i32, y1: i32, m: art_ground.flora.Mix) void {
    var ty = y0;
    while (ty <= y1) : (ty += 1) {
        var tx = x0;
        while (tx <= x1) : (tx += 1) b.require_free(tx, ty);
    }
    const left = x0 * engine.layout.tile_px;
    const right = (x1 + 1) * engine.layout.tile_px;
    const bottom_px = (y1 + 1) * engine.layout.tile_px;
    var y = y0 * engine.layout.tile_px;
    var row: u32 = 0;
    while (y + patch_h <= bottom_px) : ({
        y += patch_rows;
        row += 1;
    }) {
        var x = left - @as(i32, @intCast(row % 2)) * engine.layout.tile_px;
        while (x < right) {
            const r = bake.hash(@bitCast(x), @bitCast(y));
            const i = r % art_ground.flora.patch_w.len;
            const pw = @as(i32, art_ground.flora.patch_w[i]) * engine.layout.tile_px;
            const jx = @as(i32, @intCast(r / 4 % jitter_span)) - jitter_span / 2;
            const jy = @as(i32, @intCast(r / 36 % 5)) - 2;
            const px = std.math.clamp(x + jx, left, right - pw);
            const py = std.math.clamp(y + jy, y0 * engine.layout.tile_px, bottom_px - patch_h);
            if (pw <= right - left) {
                b.prop(
                    0,
                    0,
                    art_ground.flora.patch(m, i),
                    @intCast(@divTrunc(pw, engine.layout.tile_px)),
                    2,
                );
                b.props[b.n_props - 1] = engine.cell.flat(b.props[b.n_props - 1]);
                b.props[b.n_props - 1].x = @floatFromInt(px);
                b.props[b.n_props - 1].y = @floatFromInt(py);
            }
            x += pw - patch_overlap;
        }
    }
}

pub fn tall_field(
    b: *Builder,
    x0: i32,
    y0: i32,
    x1: i32,
    y1: i32,
    kind: art_ground.flora.Plant,
) void {
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) tall_plant(b, x, y, kind);
    }
}

pub fn tall_plant(b: *Builder, x: i32, y: i32, kind: art_ground.flora.Plant) void {
    b.require_free(x, y);
    b.tall[@intCast(y)][@intCast(x)] = kind;
    if (b.n_props == Builder.max_props) Builder.fail("too many props", .{});
    b.props[b.n_props] = flora.stand(kind, x, y);
    b.n_props += 1;
}

pub fn ramp_tree(b: *Builder, x: i32, y: i32, r: art_ground.flora.Ramp) void {
    rooted(b, x, y, art_ground.flora.trees.get(r), 2, 4);
}

pub fn rooted(b: *Builder, x: i32, y: i32, c: u32, tw: u8, th: u8) void {
    for (0..tw) |i| for (0..th) |j| {
        b.require_free(x + @as(i32, @intCast(i)), y + @as(i32, @intCast(j)));
    };
    b.prop(x, y, c, tw, th);
    for (0..tw) |i| b.set_solid(x + @as(i32, @intCast(i)), y + th - 1);
}

pub fn forest(b: *Builder) void {
    for (0..grid.h) |y| for (0..grid.w) |x| {
        const edge = x < grid.forest_band or y < grid.forest_band or
            x >= grid.w - grid.forest_band or y >= grid.h - grid.forest_band;
        if (edge) b.solid[y][x] = true;
    };
    var y: i32 = -2;
    while (y + 3 < grid.h) : (y += 2) {
        var x: i32 = 0;
        while (x < grid.w) : (x += 2) {
            const trunk = y + 3;
            const edge = x < grid.forest_band or trunk < grid.forest_band or
                x >= grid.w - grid.forest_band or trunk >= grid.h - grid.forest_band;
            const south = trunk >= grid.h - grid.forest_band and x >= grid.forest_band and x <
                grid.w - grid.forest_band;
            if (edge and !south) b.prop(x, y, art_ground.props.forest, 2, 4);
        }
        if (y + 3 >= grid.h - grid.forest_band) south_row(b, y);
    }
}

const Group = struct { cell: u32, w: u8, h: u8 };

// the south band: the user's tree the most, then pine and birch alone and in groups whose
// crowns touch (the user 2026-12-06: a forest reads as a mass, no air between the trunks)
// the row the meadow sees has only crowns that reach low: bare birch stems stand deeper in
const edge_groups = [_]Group{
    .{ .cell = art_ground.props.tree, .w = 2, .h = 4 },
    .{ .cell = art_ground.flora.pine_pair, .w = 4, .h = 4 },
    .{ .cell = art_ground.props.tree, .w = 2, .h = 4 },
    .{ .cell = art_ground.flora.pine_three, .w = 5, .h = 5 },
    .{ .cell = art_ground.flora.pine, .w = 2, .h = 4 },
    .{ .cell = art_ground.flora.pine_birch, .w = 5, .h = 5 },
    .{ .cell = art_ground.props.tree, .w = 2, .h = 4 },
    .{ .cell = art_ground.flora.pine_pair, .w = 4, .h = 4 },
};
const inner_groups = edge_groups ++ [_]Group{
    .{ .cell = art_ground.flora.birch_pair, .w = 3, .h = 4 },
    .{ .cell = art_ground.flora.birch, .w = 2, .h = 4 },
};

// a group steps one column less than its width, so its crown runs into the next one
fn south_row(b: *Builder, y: i32) void {
    const odd_row = @mod(@divFloor(y, 2), 2) == 1;
    const edge_row = y + 3 == grid.h - grid.forest_band;
    const groups: []const Group = if (edge_row) &edge_groups else &inner_groups;
    var x: i32 = if (odd_row) grid.forest_band - 1 else grid.forest_band;
    while (x + 2 <= grid.w - grid.forest_band) {
        const r = bake.hash(@intCast(x), @intCast(y + 2));
        var g = groups[(r >> species_shift) % groups.len];
        if (x + g.w > grid.w - grid.forest_band) g = groups[0];
        b.prop(x, y + 4 - g.h, g.cell, g.w, g.h);
        const nudge = @as(i32, @intCast(r % nudge_span)) - nudge_span / 2;
        b.props[b.n_props - 1].x += @floatFromInt(nudge);
        b.props[b.n_props - 1].y -= @floatFromInt((r / 7) % 6);
        x += if (g.w > 2) g.w - 1 else 2;
    }
}
const species_shift = 11;
const bramble_pct = 16;
const stump_pct = 21;
const log_pct = 25;

// the undergrowth margin at the band's foot: their brambles, stumps and fallen logs, each
// solid, on the first row the band's crowns leave in sight
const crown_overhang = 2;
pub fn undergrowth(b: *Builder) void {
    const y: i32 = grid.h - grid.forest_band - 1 - crown_overhang;
    var x: i32 = grid.forest_band;
    while (x < grid.w - grid.forest_band) : (x += 1) {
        const r = bake.hash(@intCast(x), @intCast(y)) % 100;
        const wide: i32 = if (r >= stump_pct and r < log_pct) 2 else 1;
        if (r >= log_pct or x + wide > grid.w - grid.forest_band) continue;
        if (b.occupied(x, y) or b.solid[@intCast(y)][@intCast(x)]) continue;
        if (wide == 2 and (b.occupied(x + 1, y) or b.solid[@intCast(y)][@intCast(x + 1)])) continue;
        const brambles = art_ground.flora.brambles;
        const c = c: {
            if (r < bramble_pct) break :c brambles[r % brambles.len];
            if (r < stump_pct) break :c art_ground.flora.stump;
            break :c art_ground.flora.log;
        };
        b.prop(x, y, c, @intCast(wide), 1);
        b.set_solid(x, y);
        if (wide == 2) b.set_solid(x + 1, y);
        x += wide - 1;
    }
}

pub fn decorate(b: *Builder) void {
    hatch_clusters(b);
    for (0..grid.h) |y| for (0..grid.w) |x| {
        if (b.kind[y][x] != .grass or b.solid[y][x] or b.over[y][x] != engine.cell.empty) continue;
        if (b.occupied(@intCast(x), @intCast(y))) continue;
        const r = bake.hash(@intCast(x), @intCast(y)) % 100;
        const c = c: {
            if (r < hatch_lone) break :c art_ground.decor.tall_grass;
            if (r < 6) continue;
            if (r < 10) break :c art_ground.decor.sprout;
            if (r < 13) break :c art_ground.decor.flowers[r % art_ground.decor.flowers.len];
            continue;
        };
        b.prop(@intCast(x), @intCast(y), c, 1, 1);
        b.props[b.n_props - 1] = engine.cell.flat(b.props[b.n_props - 1]);
    };
}

pub fn hatch_clusters(b: *Builder) void {
    var under_patch: [grid.h][grid.w]bool = @splat(@splat(false));
    for (b.props[0..b.n_props]) |s| {
        const size: engine.layout.Size = @bitCast(s.size);
        if (!size.flat or (size.w == 1 and size.h == 1)) continue;
        const x0: usize = @intFromFloat(@max(0, s.x / engine.layout.tile_px));
        const y0: usize = @intFromFloat(@max(0, s.y / engine.layout.tile_px));
        for (y0..@min(grid.h, y0 + size.h + 1)) |ty| for (x0..@min(grid.w, x0 + size.w + 1)) |tx| {
            under_patch[ty][tx] = true;
        };
    }
    const span = hatch_cell * engine.layout.tile_px;
    var cy: i32 = 0;
    while (cy * hatch_cell < grid.h) : (cy += 1) {
        var cx: i32 = 0;
        while (cx * hatch_cell < grid.w) : (cx += 1) {
            const r = bake.hash(@intCast(cx + 101), @intCast(cy + 211));
            if (r % 100 >= hatch_chance) continue;
            const mx = cx * span + @as(i32, @intCast(r / 100 % span));
            const my = cy * span + @as(i32, @intCast(r / 100 / span % span));
            const size = hatch_radius[r / hatch_radius_salt % hatch_radius.len];
            const gap = hatch_gap[r / hatch_gap_salt % hatch_gap.len];
            hatch_cluster(b, &under_patch, mx, my, size, gap);
        }
    }
}

pub fn hatch_cluster(
    b: *Builder,
    under: *const [grid.h][grid.w]bool,
    mx: i32,
    my: i32,
    radius: i32,
    gap: i32,
) void {
    var row: i32 = 0;
    var y = my - radius;
    while (y <= my + radius) : ({
        y += gap;
        row += 1;
    }) {
        var x = mx - radius + @mod(row, 2) * @divTrunc(gap, 2);
        while (x <= mx + radius) : (x += gap) {
            const r = bake.hash(@bitCast(x), @bitCast(y +% 4441));
            const px = x + @as(i32, @intCast(r % 3)) - 1;
            const py = y + @as(i32, @intCast(r / 3 % 3)) - 1;
            const d2 = (px - mx) * (px - mx) + (py - my) * (py - my);
            if (d2 > radius * radius) continue;
            const keep = 100 - @divTrunc(d2 * hatch_rim_thin, radius * radius);
            if (@as(i32, @intCast(r / 9 % 100)) >= keep) continue;
            hatch_at(b, under, px - engine.layout.tile_px / 2, py - engine.layout.tile_px / 2);
        }
    }
}

pub fn hatch_at(b: *Builder, under: *const [grid.h][grid.w]bool, x: i32, y: i32) void {
    if (x < 0 or y < 0) return;
    const tx0 = @divFloor(x, engine.layout.tile_px);
    const ty0 = @divFloor(y, engine.layout.tile_px);
    for (0..2) |j| for (0..2) |i| {
        const tx = tx0 + @as(i32, @intCast(i));
        const ty = ty0 + @as(i32, @intCast(j));
        if (tx >= grid.w or ty >= grid.h) return;
        const ux: usize = @intCast(tx);
        const uy: usize = @intCast(ty);
        if (b.kind[uy][ux] != .grass or b.solid[uy][ux] or b.over[uy][ux] != engine.cell.empty or
            b.tall[uy][ux] != .none or under[uy][ux]) return;
        if (b.occupied(tx, ty)) return;
    };
    b.prop(0, 0, art_ground.decor.tall_grass, 1, 1);
    b.props[b.n_props - 1] = engine.cell.flat(b.props[b.n_props - 1]);
    b.props[b.n_props - 1].x = @floatFromInt(x);
    b.props[b.n_props - 1].y = @floatFromInt(y);
}
