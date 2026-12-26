//! a body of the store as a sprite standing on its feet

const std = @import("std");
const base_sheet = @import("sheet.zig");
const body_runs = @import("engine:sheet/body_runs.zig");
const layout = @import("engine:shader/layout.zig");
const palette = @import("palette");

/// the ground point a figure's feet stand on
pub fn stand(placed: layout.Sprite) [2]f32 {
    const size: layout.Size = @bitCast(placed.size);
    return .{
        placed.x + @as(f32, @floatFromInt(@as(u32, size.w) * layout.tile_px)) / 2,
        placed.y + @as(f32, @floatFromInt(@as(u32, size.h) * layout.tile_px)),
    };
}

const Up = @FieldType(layout.Size, "feet_up");

/// the store's `body` with its feet at `at`: one that lies further from them than the sprite can
/// say throws its shadow from the nearest point it can
pub fn standing(at: [2]f32, body: layout.BodyId, foot: [2]i8, flip: bool) layout.Sprite {
    const box = base_sheet.bodies.bodies[body];
    const feet_x: i16 = if (flip) -@as(i16, foot[0]) else foot[0];
    const half_w = @as(f32, @floatFromInt(@as(u32, box.w) * layout.tile_px)) / 2;
    const h: f32 = @floatFromInt(@as(u32, box.h) * layout.tile_px);
    var out = layout.body_sprite(
        at[0] - @as(f32, @floatFromInt(feet_x)) - half_w,
        at[1] + @as(f32, @floatFromInt(foot[1])) - h,
        body,
        box.w,
        box.h,
    );
    var cell: layout.Cell = @bitCast(out.cell);
    cell.flip = flip;
    out.cell = @bitCast(cell);
    var size: layout.Size = @bitCast(out.size);
    size.feet_x = layout.feet_across(feet_x);
    size.feet_up = std.math.lossyCast(Up, foot[1]);
    out.size = @bitCast(size);
    return out;
}

/// `drawn` off the ground by `px`, its feet stay down there: they throw its shadow
pub fn aloft(drawn: layout.Sprite, px: u8) layout.Sprite {
    var out = drawn;
    var size: layout.Size = @bitCast(out.size);
    size.feet_up = std.math.lossyCast(Up, @as(i16, size.feet_up) - px);
    out.size = @bitCast(size);
    return out;
}

/// a body's px round its feet: x ahead, y down, the px 0, 0 right of and under that point
pub const Px = struct {
    buffer: body_runs.Rows,
    left: i32,
    top: i32,
    tiles_wide: usize,
    rows: usize,

    /// set in place: a value of it is 3 KB to copy; `foot` as the packs' tables keep it
    pub fn read(px: *Px, body: layout.BodyId, foot: [2]i8) void {
        const box = base_sheet.bodies.bodies[body];
        _ = base_sheet.bodies.rows(body, &px.buffer);
        px.tiles_wide = box.w;
        px.rows = @as(usize, box.h) * layout.tile_px;
        px.left = -@as(i32, foot[0]) - @as(i32, box.w) * (layout.tile_px / 2);
        px.top = @as(i32, foot[1]) - @as(i32, box.h) * layout.tile_px;
    }

    pub fn at(px: *const Px, x: i32, y: i32) palette.Color {
        const column = x - px.left;
        const row = y - px.top;
        if (column < 0 or row < 0 or row >= px.rows) return .clear;
        const across: usize = @intCast(column);
        if (across >= px.tiles_wide * layout.tile_px) return .clear;
        const run = px.buffer[@as(usize, @intCast(row)) * px.tiles_wide + across / layout.tile_px];
        const shift: u6 = @intCast(across % layout.tile_px * layout.color_bits);
        return @fromBackingInt(@as(u4, @truncate(run >> shift)));
    }

    /// its px from row `from` to before `to` in the colours of `map`
    pub fn draw(
        px: *const Px,
        pen: anytype,
        map: *const [16]palette.Color,
        from: i32,
        to: i32,
    ) void {
        const rows: i32 = @intCast(px.rows);
        const first: usize = @intCast(std.math.clamp(from - px.top, 0, rows));
        const last: usize = @intCast(std.math.clamp(to - px.top, 0, rows));
        for (first..@max(first, last)) |row| for (0..px.tiles_wide) |column| {
            var left = px.buffer[row * px.tiles_wide + column];
            var x = px.left + @as(i32, @intCast(column * layout.tile_px));
            while (left != 0) {
                const skipped = @ctz(left) / layout.color_bits;
                left >>= @intCast(@as(u32, skipped) * layout.color_bits);
                x += skipped;
                const color = map[@as(u4, @truncate(left))];
                pen.put(@floatFromInt(x), @floatFromInt(px.top + @as(i32, @intCast(row))), color);
                left >>= layout.color_bits;
                x += 1;
            }
        };
    }
};
