//! flora fields, forests, decor and hatch clusters over the builder

const std = @import("std");
const world_flora = @import("../world/flora.zig");
const world_grid = @import("../world/grid.zig");
const Builder = @import("Builder.zig");

const bake = @import("bake.zig");
const art_ground = @import("../art/ground.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");

const patch_h = 2 * engine_shaders_layout.tile_px;
const patch_rows = 18;
const patch_overlap = engine_shaders_layout.tile_px;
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

pub fn flower_field(
    builder: *Builder,
    x0: i32,
    y0: i32,
    x1: i32,
    y1: i32,
    mix: art_ground.flora.Mix,
) void {
    var ty = y0;
    while (ty <= y1) : (ty += 1) {
        var tx = x0;
        while (tx <= x1) : (tx += 1) builder.require_free(tx, ty);
    }
    const left = x0 * engine_shaders_layout.tile_px;
    const right = (x1 + 1) * engine_shaders_layout.tile_px;
    const bottom_px = (y1 + 1) * engine_shaders_layout.tile_px;
    var y = y0 * engine_shaders_layout.tile_px;
    var row: u32 = 0;
    while (y + patch_h <= bottom_px) : ({
        y += patch_rows;
        row += 1;
    }) {
        var x = left - @as(i32, @intCast(row % 2)) * engine_shaders_layout.tile_px;
        while (x < right) {
            const roll = bake.hash(@bitCast(x), @bitCast(y));
            const patch = roll % art_ground.flora.patch_w.len;
            const patch_width =
                @as(i32, art_ground.flora.patch_w[patch]) * engine_shaders_layout.tile_px;
            const jitter_x = @as(i32, @intCast(roll / 4 % jitter_span)) - jitter_span / 2;
            const jitter_y = @as(i32, @intCast(roll / 36 % 5)) - 2;
            const patch_x = std.math.clamp(x + jitter_x, left, right - patch_width);
            const top = y0 * engine_shaders_layout.tile_px;
            const patch_y = std.math.clamp(y + jitter_y, top, bottom_px - patch_h);
            if (patch_width <= right - left) {
                const tiles_wide = @divTrunc(patch_width, engine_shaders_layout.tile_px);
                builder.prop(0, 0, art_ground.flora.patch(mix, patch), @intCast(tiles_wide), 2);
                flat_at(builder, patch_x, patch_y);
            }
            x += patch_width - patch_overlap;
        }
    }
}

pub fn tall_field(
    builder: *Builder,
    x0: i32,
    y0: i32,
    x1: i32,
    y1: i32,
    kind: art_ground.flora.Plant,
) void {
    var y = y0;
    while (y <= y1) : (y += 1) {
        var x = x0;
        while (x <= x1) : (x += 1) tall_plant(builder, x, y, kind);
    }
}

pub fn tall_plant(builder: *Builder, x: i32, y: i32, kind: art_ground.flora.Plant) void {
    builder.require_free(x, y);
    builder.tall[@intCast(y)][@intCast(x)] = kind;
    if (builder.n_props == Builder.max_props) Builder.fail("too many props", .{});
    builder.props[builder.n_props] = world_flora.stand(kind, x, y);
    builder.n_props += 1;
}

pub fn ramp_tree(builder: *Builder, x: i32, y: i32, ramp: art_ground.flora.Ramp) void {
    rooted(builder, x, y, art_ground.flora.trees.get(ramp), 2, 4);
}

pub fn rooted(builder: *Builder, x: i32, y: i32, cell: u32, tiles_wide: u8, tiles_high: u8) void {
    builder.require_free_box(x, y, tiles_wide, tiles_high);
    builder.prop(x, y, cell, tiles_wide, tiles_high);
    for (0..tiles_wide) |i| builder.set_solid(x + @as(i32, @intCast(i)), y + tiles_high - 1);
}

pub fn forest(builder: *Builder) void {
    const band = world_grid.forest_band;
    const band_east = world_grid.w - band;
    const band_south = world_grid.h - band;
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        const edge = x < band or y < band or x >= band_east or y >= band_south;
        if (edge) builder.solid[y][x] = true;
    };
    var y: i32 = -2;
    while (y + 3 < world_grid.h) : (y += 2) {
        var x: i32 = 0;
        while (x < world_grid.w) : (x += 2) {
            const trunk = y + 3;
            const edge = x < band or trunk < band or x >= band_east or trunk >= band_south;
            const inside_x = x >= band and x < band_east;
            const south = trunk >= band_south and inside_x;
            if (edge and !south) builder.prop(x, y, art_ground.props.forest, 2, 4);
        }
        if (y + 3 >= world_grid.h - world_grid.forest_band) south_row(builder, y);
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
fn south_row(builder: *Builder, y: i32) void {
    const odd_row = @mod(@divFloor(y, 2), 2) == 1;
    const edge_row = y + 3 == world_grid.h - world_grid.forest_band;
    const groups: []const Group = if (edge_row) &edge_groups else &inner_groups;
    var x: i32 = if (odd_row) world_grid.forest_band - 1 else world_grid.forest_band;
    while (x + 2 <= world_grid.w - world_grid.forest_band) {
        const roll = bake.hash(@intCast(x), @intCast(y + 2));
        var group = groups[(roll >> species_shift) % groups.len];
        if (x + group.w > world_grid.w - world_grid.forest_band) group = groups[0];
        builder.prop(x, y + 4 - group.h, group.cell, group.w, group.h);
        const nudge = @as(i32, @intCast(roll % nudge_span)) - nudge_span / 2;
        builder.props[builder.n_props - 1].x += @floatFromInt(nudge);
        builder.props[builder.n_props - 1].y -= @floatFromInt((roll / 7) % 6);
        x += if (group.w > 2) group.w - 1 else 2;
    }
}
const species_shift = 11;
const bramble_pct = 16;
const stump_pct = 21;
const log_pct = 25;

// the undergrowth margin at the band's foot: their brambles, stumps and fallen logs, each
// solid, on the first row the band's crowns leave in sight
const crown_overhang = 2;
pub fn undergrowth(builder: *Builder) void {
    const y: i32 = world_grid.h - world_grid.forest_band - 1 - crown_overhang;
    var x: i32 = world_grid.forest_band;
    while (x < world_grid.w - world_grid.forest_band) : (x += 1) {
        const roll = bake.hash(@intCast(x), @intCast(y)) % 100;
        const wide: i32 = if (roll >= stump_pct and roll < log_pct) 2 else 1;
        if (roll >= log_pct or x + wide > world_grid.w - world_grid.forest_band) continue;
        if (taken(builder, x, y)) continue;
        if (wide == 2 and taken(builder, x + 1, y)) continue;
        const brambles = art_ground.flora.brambles;
        const cell = cell: {
            if (roll < bramble_pct) break :cell brambles[roll % brambles.len];
            if (roll < stump_pct) break :cell art_ground.flora.stump;
            break :cell art_ground.flora.log;
        };
        builder.prop(x, y, cell, @intCast(wide), 1);
        builder.set_solid(x, y);
        if (wide == 2) builder.set_solid(x + 1, y);
        x += wide - 1;
    }
}

fn taken(builder: *const Builder, x: i32, y: i32) bool {
    return builder.occupied(x, y) or builder.solid[@intCast(y)][@intCast(x)];
}

// the prop just placed lies flat, its top left at px `x`, `y`
fn flat_at(builder: *Builder, x: i32, y: i32) void {
    builder.flatten_last();
    const placed = &builder.props[builder.n_props - 1];
    placed.x = @floatFromInt(x);
    placed.y = @floatFromInt(y);
}

pub fn decorate(builder: *Builder) void {
    hatch_clusters(builder);
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        if (!builder.bare_grass(x, y)) continue;
        if (builder.occupied(@intCast(x), @intCast(y))) continue;
        const roll = bake.hash(@intCast(x), @intCast(y)) % 100;
        const cell = cell: {
            if (roll < hatch_lone) break :cell art_ground.decor.tall_grass;
            if (roll < 6) continue;
            if (roll < 10) break :cell art_ground.decor.sprout;
            const flowers = art_ground.decor.flowers;
            if (roll < 13) break :cell flowers[roll % flowers.len];
            continue;
        };
        builder.prop(@intCast(x), @intCast(y), cell, 1, 1);
        builder.flatten_last();
    };
}

pub fn hatch_clusters(builder: *Builder) void {
    var under_patch: [world_grid.h][world_grid.w]bool = @splat(@splat(false));
    for (builder.props[0..builder.n_props]) |prop| {
        const size: engine_shaders_layout.Size = @bitCast(prop.size);
        const single = size.w == 1 and size.h == 1;
        if (!size.flat or single) continue;
        const x0: usize = @intFromFloat(@max(0, prop.x / engine_shaders_layout.tile_px));
        const y0: usize = @intFromFloat(@max(0, prop.y / engine_shaders_layout.tile_px));
        const y1 = @min(world_grid.h, y0 + size.h + 1);
        const x1 = @min(world_grid.w, x0 + size.w + 1);
        for (y0..y1) |ty| for (x0..x1) |tx| {
            under_patch[ty][tx] = true;
        };
    }
    const span = hatch_cell * engine_shaders_layout.tile_px;
    var cell_y: i32 = 0;
    while (cell_y * hatch_cell < world_grid.h) : (cell_y += 1) {
        var cell_x: i32 = 0;
        while (cell_x * hatch_cell < world_grid.w) : (cell_x += 1) {
            const roll = bake.hash(@intCast(cell_x + 101), @intCast(cell_y + 211));
            if (roll % 100 >= hatch_chance) continue;
            const middle_x = cell_x * span + @as(i32, @intCast(roll / 100 % span));
            const middle_y = cell_y * span + @as(i32, @intCast(roll / 100 / span % span));
            const size = hatch_radius[roll / hatch_radius_salt % hatch_radius.len];
            const gap = hatch_gap[roll / hatch_gap_salt % hatch_gap.len];
            hatch_cluster(builder, &under_patch, middle_x, middle_y, size, gap);
        }
    }
}

pub fn hatch_cluster(
    builder: *Builder,
    under: *const [world_grid.h][world_grid.w]bool,
    middle_x: i32,
    middle_y: i32,
    radius: i32,
    gap: i32,
) void {
    var row: i32 = 0;
    var y = middle_y - radius;
    while (y <= middle_y + radius) : ({
        y += gap;
        row += 1;
    }) {
        var x = middle_x - radius + @mod(row, 2) * @divTrunc(gap, 2);
        while (x <= middle_x + radius) : (x += gap) {
            const roll = bake.hash(@bitCast(x), @bitCast(y +% 4441));
            const spot_x = x + @as(i32, @intCast(roll % 3)) - 1;
            const spot_y = y + @as(i32, @intCast(roll / 3 % 3)) - 1;
            const dx = spot_x - middle_x;
            const dy = spot_y - middle_y;
            const distance_sq = dx * dx + dy * dy;
            if (distance_sq > radius * radius) continue;
            const keep = 100 - @divTrunc(distance_sq * hatch_rim_thin, radius * radius);
            if (@as(i32, @intCast(roll / 9 % 100)) >= keep) continue;
            const half_tile = engine_shaders_layout.tile_px / 2;
            hatch_at(builder, under, spot_x - half_tile, spot_y - half_tile);
        }
    }
}

pub fn hatch_at(
    builder: *Builder,
    under: *const [world_grid.h][world_grid.w]bool,
    x: i32,
    y: i32,
) void {
    if (x < 0 or y < 0) return;
    const tx0 = @divFloor(x, engine_shaders_layout.tile_px);
    const ty0 = @divFloor(y, engine_shaders_layout.tile_px);
    for (0..2) |j| for (0..2) |i| {
        const tx = tx0 + @as(i32, @intCast(i));
        const ty = ty0 + @as(i32, @intCast(j));
        if (tx >= world_grid.w or ty >= world_grid.h) return;
        const column: usize = @intCast(tx);
        const row: usize = @intCast(ty);
        if (!builder.bare_grass(column, row)) return;
        if (builder.tall[row][column] != .none or under[row][column]) return;
        if (builder.occupied(tx, ty)) return;
    };
    builder.prop(0, 0, art_ground.decor.tall_grass, 1, 1);
    flat_at(builder, x, y);
}
