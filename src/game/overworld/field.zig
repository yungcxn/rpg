//! flower beds and tall plants put down by hand over the builder

const std = @import("std");
const Builder = @import("Builder.zig");

const bake = @import("bake.zig");
const art_ground = @import("../art/ground.zig");
const layout = @import("engine:shader/layout.zig");

const patch_h = 2 * layout.tile_px;
const patch_rows = 18;
const patch_overlap = layout.tile_px;
const jitter_span = 9;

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
    const left = x0 * layout.tile_px;
    const right = (x1 + 1) * layout.tile_px;
    const bottom_px = (y1 + 1) * layout.tile_px;
    var y = y0 * layout.tile_px;
    var row: u32 = 0;
    while (y + patch_h <= bottom_px) : ({
        y += patch_rows;
        row += 1;
    }) {
        var x = left - @as(i32, @intCast(row % 2)) * layout.tile_px;
        while (x < right) {
            const roll = bake.hash(@bitCast(x), @bitCast(y));
            const patch = roll % art_ground.flora.patch_w.len;
            const patch_width =
                @as(i32, art_ground.flora.patch_w[patch]) * layout.tile_px;
            const jitter_x = @as(i32, @intCast(roll / 4 % jitter_span)) - jitter_span / 2;
            const jitter_y = @as(i32, @intCast(roll / 36 % 5)) - 2;
            const patch_x = std.math.clamp(x + jitter_x, left, right - patch_width);
            const top = y0 * layout.tile_px;
            const patch_y = std.math.clamp(y + jitter_y, top, bottom_px - patch_h);
            if (patch_width <= right - left) {
                const tiles_wide = @divTrunc(patch_width, layout.tile_px);
                builder.prop_at(0, 0, art_ground.flora.patch(mix, patch), @intCast(tiles_wide), 2);
                flat_at(builder, patch_x, patch_y);
            }
            x += patch_width - patch_overlap;
        }
    }
}

pub fn tall_plant(builder: *Builder, x: i32, y: i32, kind: art_ground.flora.Plant) void {
    builder.require_free(x, y);
    builder.tall[@intCast(y)][@intCast(x)] = kind;
}

// the prop just placed lies flat, its top left at px `x`, `y`
fn flat_at(builder: *Builder, x: i32, y: i32) void {
    builder.flatten_last();
    const placed = &builder.props[builder.n_props - 1];
    placed.x = @floatFromInt(x);
    placed.y = @floatFromInt(y);
}
