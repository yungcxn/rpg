//! plates, bands, tabs and rules: the pieces windows are built from
const text = @import("../../ui/text.zig");
const measure = @import("../../art/base/measure.zig");
const motion = @import("../../ui/motion.zig");
const lettering = @import("lettering.zig");
const art_hud = @import("../../art/hud.zig");
const engine = @import("engine");

pub const Rims = struct { left: u16, top: u16, right: u16, bottom: u16 };

pub const rim: Rims = blk: {
    const P = art_hud.plate;
    const mid = engine.layout.tile_px / 2;
    const left = measure.flat_rect(.sheet, P.middle[0][0], engine.layout.tile_px - 1, mid);
    const right = measure.flat_rect(.sheet, P.middle[0][2], 0, mid);
    const top = measure.flat_rect(.sheet, P.top[0], mid - 1, mid - 3);
    const bottom = measure.flat_rect(.sheet, P.bottom[0], mid, mid);
    break :blk .{
        .left = left.x,
        .top = top.y,
        .right = P.right_in - (right.x + right.w),
        .bottom = engine.layout.tile_px - 2 - (bottom.y + bottom.h),
    };
};

pub fn inner(size: motion.Size) text.layout.Space {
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

pub fn even(v: u32) u32 {
    return (v + 1) & ~@as(u32, 1);
}

pub const Placed = struct { x: f32, y: f32, n: usize };

pub fn window(
    out: []engine.layout.Sprite,
    w: motion.Window,
    full: motion.Size,
    view: [2]f32,
    mid: f32,
) Placed {
    const size = w.shape(full).?;
    const x0 = @floor((view[0] - @as(f32, @floatFromInt(full.w))) / 2);
    const y0 = @floor(mid - @as(f32, @floatFromInt(full.h / 2)));
    const x = @floor((view[0] - @as(f32, @floatFromInt(size.w))) / 2);
    const y = @floor(mid - @as(f32, @floatFromInt(size.h / 2)));
    const ly = if (size.h == 0) y - 1 else y;
    return .{ .x = x0, .y = y0, .n = draw(out, x, ly, size, w.glint()) };
}

pub fn draw(out: []engine.layout.Sprite, x: f32, y: f32, size: motion.Size, glint: bool) usize {
    const P = art_hud.plate;
    const w: f32 = @floatFromInt(size.w);
    if (size.h == 0) return stretch(
        out,
        P.line,
        x,
        y,
        w,
        engine.layout.tile_px,
        engine.layout.tile_px,
    );
    const h: f32 = @floatFromInt(size.h);
    var n: usize = 0;
    const middle = size.h - P.min_h;
    if (middle > 0) {
        const k: usize = for (P.middle_px, 0..) |px, i| {
            if (middle >= px) break i;
        } else P.middle_px.len - 1;
        const px: f32 = @floatFromInt(P.middle_px[k]);
        const end = y + P.band + @as(f32, @floatFromInt(middle));
        var my = y + P.band;
        while (true) : (my += px) {
            const row_y = @min(my, end - px);
            n += band(out[n..], P.middle[k], x, row_y, w);
            if (row_y + px >= end) break;
        }
    }

    n += band(out[n..], if (glint) P.glint else P.top, x, y, w);
    n += band(out[n..], P.bottom, x, y + h - engine.layout.tile_px + 2, w);
    return n;
}

fn band(out: []engine.layout.Sprite, cells: [3]u32, x: f32, y: f32, w: f32) usize {
    out[0] = engine.cell.hud(x, y, cells[0]);
    var n: usize = 1;
    const right = x + w - art_hud.plate.right_in;
    var fx = x + engine.layout.tile_px;
    while (fx < right) : (fx += engine.layout.tile_px) {
        out[n] = engine.cell.hud(@min(fx, right - engine.layout.tile_px), y, cells[1]);
        n += 1;
    }

    out[n] = engine.cell.hud(right, y, cells[2]);
    return n + 1;
}

fn stretch(
    out: []engine.layout.Sprite,
    cells: [3]u32,
    x: f32,
    y: f32,
    w: f32,
    end: f32,
    mid: f32,
) usize {
    out[0] = engine.cell.hud(x, y, cells[0]);
    var n: usize = 1;
    const right = x + w - end;
    var mx = x + end;
    while (mx < right) : (mx += mid) {
        out[n] = engine.cell.hud(@min(mx, right - mid), y, cells[1]);
        n += 1;
    }

    out[n] = engine.cell.hud(right, y, cells[2]);
    return n + 1;
}

pub fn strip(out: []engine.layout.Sprite, cells: [3]u32, x: f32, y: f32, w: u16) usize {
    return stretch(out, cells, x, y, @floatFromInt(w), art_hud.plate.end_px, art_hud.plate.mid_px);
}

pub fn tab(out: []engine.layout.Sprite, x: f32, y: f32, label: []const u8, person: bool) usize {
    const label_px = text.layout.line_px_from(label, if (person) .plain else .bold);
    const w = label_px + 2 * tab_pad;
    const cells = if (person) art_hud.plate.tab_red else art_hud.plate.tab;
    var n = strip(out, cells, x + tab_dx, y - tab_rise, w);
    const setting: lettering.Ink = .{ .plain = if (person) .plain else .gild };
    n += lettering.text_at(out[n..], label, x + tab_dx + tab_pad, y - tab_rise + 2, setting);
    return n;
}

pub fn rule(out: []engine.layout.Sprite, x: f32, y: f32, w: u32) usize {
    var n: usize = 0;
    var px: u32 = 0;
    while (px < w) : (px += engine.layout.tile_px) {
        out[n] = engine.cell.hud(
            x + @as(f32, @floatFromInt(@min(px, w - engine.layout.tile_px))),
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
