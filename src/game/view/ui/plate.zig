//! plates, bands, tabs and rules: the pieces windows are built from
const ui_text = @import("../../ui/text.zig");
const art_base_measure = @import("../../art/base/measure.zig");
const ui_motion = @import("../../ui/motion.zig");
const lettering = @import("lettering.zig");
const art_hud = @import("../../art/hud.zig");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

pub const Rims = struct { left: u16, top: u16, right: u16, bottom: u16 };

pub const rim: Rims = blk: {
    const plate_art = art_hud.plate;
    const mid = engine_shaders_layout.tile_px / 2;
    const left =
        art_base_measure.flat_rect(
            .sheet,
            plate_art.middle[0][0],
            engine_shaders_layout.tile_px - 1,
            mid,
        );
    const right = art_base_measure.flat_rect(.sheet, plate_art.middle[0][2], 0, mid);
    const top = art_base_measure.flat_rect(.sheet, plate_art.top[0], mid - 1, mid - 3);
    const bottom = art_base_measure.flat_rect(.sheet, plate_art.bottom[0], mid, mid);
    break :blk .{
        .left = left.x,
        .top = top.y,
        .right = plate_art.right_in - (right.x + right.w),
        .bottom = engine_shaders_layout.tile_px - 2 - (bottom.y + bottom.h),
    };
};

pub fn inner(size: ui_motion.Size) ui_text.layout.Space {
    return .{
        .w = @intCast(size.w - rim.left - rim.right),
        .h = @intCast(size.h - rim.top - rim.bottom),
    };
}

pub fn in_inner(x: u32, y: u32) [2]i32 {
    return .{ @as(i32, @intCast(x)) - rim.left, @as(i32, @intCast(y)) - rim.top };
}

pub const inset = 9;
pub const rule_inset = 4;

pub const tab_pad = 5;
pub const tab_dx = 6;
const tab_overlap = 6;
const tab_rise = art_hud.plate.tab_h - tab_overlap;

pub fn even(value: u32) u32 {
    return (value + 1) & ~@as(u32, 1);
}

pub const Placed = struct { x: f32, y: f32, n: usize };

pub fn window(
    out: []engine_shaders_layout.Sprite,
    window_motion: ui_motion.Window,
    full: ui_motion.Size,
    view: [2]f32,
    mid: f32,
) Placed {
    const size = window_motion.shape(full).?;
    const full_x = @floor((view[0] - @as(f32, @floatFromInt(full.w))) / 2);
    const full_y = @floor(mid - @as(f32, @floatFromInt(full.h / 2)));
    const x = @floor((view[0] - @as(f32, @floatFromInt(size.w))) / 2);
    const y = @floor(mid - @as(f32, @floatFromInt(size.h / 2)));
    const drawn_y = if (size.h == 0) y - 1 else y;
    return .{ .x = full_x, .y = full_y, .n = draw(out, x, drawn_y, size, window_motion.glint()) };
}

pub fn draw(
    out: []engine_shaders_layout.Sprite,
    x: f32,
    y: f32,
    size: ui_motion.Size,
    glint: bool,
) usize {
    const plate_art = art_hud.plate;
    const width: f32 = @floatFromInt(size.w);
    if (size.h == 0) return stretch(
        out,
        plate_art.line,
        x,
        y,
        width,
        engine_shaders_layout.tile_px,
        engine_shaders_layout.tile_px,
    );
    const height: f32 = @floatFromInt(size.h);
    var n: usize = 0;
    const middle = size.h - plate_art.min_h;
    if (middle > 0) {
        const size_index: usize = for (plate_art.middle_px, 0..) |size_px, i| {
            if (middle >= size_px) break i;
        } else plate_art.middle_px.len - 1;
        const row_px: f32 = @floatFromInt(plate_art.middle_px[size_index]);
        const end = y + plate_art.band + @as(f32, @floatFromInt(middle));
        var row_top = y + plate_art.band;
        while (true) : (row_top += row_px) {
            const row_y = @min(row_top, end - row_px);
            n += band(out[n..], plate_art.middle[size_index], x, row_y, width);
            if (row_y + row_px >= end) break;
        }
    }

    n += band(out[n..], if (glint) plate_art.glint else plate_art.top, x, y, width);
    n += band(out[n..], plate_art.bottom, x, y + height - engine_shaders_layout.tile_px + 2, width);
    return n;
}

fn band(out: []engine_shaders_layout.Sprite, cells: [3]u32, x: f32, y: f32, width: f32) usize {
    out[0] = engine_sheet_cell.hud(x, y, cells[0]);
    var n: usize = 1;
    const right = x + width - art_hud.plate.right_in;
    var tile_x = x + engine_shaders_layout.tile_px;
    while (tile_x < right) : (tile_x += engine_shaders_layout.tile_px) {
        out[n] =
            engine_sheet_cell.hud(@min(tile_x, right - engine_shaders_layout.tile_px), y, cells[1]);
        n += 1;
    }

    out[n] = engine_sheet_cell.hud(right, y, cells[2]);
    return n + 1;
}

fn stretch(
    out: []engine_shaders_layout.Sprite,
    cells: [3]u32,
    x: f32,
    y: f32,
    width: f32,
    end: f32,
    step: f32,
) usize {
    out[0] = engine_sheet_cell.hud(x, y, cells[0]);
    var n: usize = 1;
    const right = x + width - end;
    var tile_x = x + end;
    while (tile_x < right) : (tile_x += step) {
        out[n] = engine_sheet_cell.hud(@min(tile_x, right - step), y, cells[1]);
        n += 1;
    }

    out[n] = engine_sheet_cell.hud(right, y, cells[2]);
    return n + 1;
}

pub fn strip(out: []engine_shaders_layout.Sprite, cells: [3]u32, x: f32, y: f32, width: u16) usize {
    const width_px: f32 = @floatFromInt(width);
    return stretch(out, cells, x, y, width_px, art_hud.plate.end_px, art_hud.plate.mid_px);
}

pub fn tab(
    out: []engine_shaders_layout.Sprite,
    x: f32,
    y: f32,
    label: []const u8,
    person: bool,
) usize {
    const label_px = ui_text.layout.line_px_from(label, if (person) .plain else .bold);
    const width = label_px + 2 * tab_pad;
    const cells = if (person) art_hud.plate.tab_red else art_hud.plate.tab;
    var n = strip(out, cells, x + tab_dx, y - tab_rise, width);
    const setting: lettering.Ink = .{ .plain = if (person) .plain else .gild };
    n += lettering.text_at(out[n..], label, x + tab_dx + tab_pad, y - tab_rise + 2, setting);
    return n;
}

pub fn rule(out: []engine_shaders_layout.Sprite, x: f32, y: f32, width: u32) usize {
    var n: usize = 0;
    var done_px: u32 = 0;
    while (done_px < width) : (done_px += engine_shaders_layout.tile_px) {
        out[n] = engine_sheet_cell.hud(
            x + @as(f32, @floatFromInt(@min(done_px, width - engine_shaders_layout.tile_px))),
            y,
            art_hud.separator,
        );
        n += 1;
    }

    return n;
}

test "plate: the ink inside sits 5 px from every side, inside the wine hairline" {
    const t = @import("std").testing;
    try t.expectEqual(Rims{ .left = 5, .top = 5, .right = 5, .bottom = 5 }, rim);
    const space = inner(.{ .w = 208, .h = 54 });
    try t.expectEqual(@as(u16, 198), space.w);
    try t.expectEqual(@as(u16, 44), space.h);
}
