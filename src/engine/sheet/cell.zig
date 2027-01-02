//! cell and animation packing helpers for sheet tiles

const std = @import("std");
const layout = @import("engine:shader/layout.zig");

pub fn at(tx: u8, ty: u8) u32 {
    return @bitCast(layout.Cell{ .tx = tx, .ty = ty });
}

pub const empty: u32 = @bitCast(layout.Cell.empty);

pub fn anim(tx: u8, ty: u8, frames: u3, ticks: u5, axis_y: bool) u32 {
    return @bitCast(layout.Cell{
        .tx = tx,
        .ty = ty,
        .frames_minus1 = @intCast(frames - 1),
        .axis_y = axis_y,
        .ticks = ticks,
    });
}

pub fn glowing(cell_bits: u32) u32 {
    var flagged: layout.Cell = @bitCast(cell_bits);
    flagged.glow = true;
    return @bitCast(flagged);
}

pub fn swaying(cell_bits: u32) u32 {
    var flagged: layout.Cell = @bitCast(cell_bits);
    flagged.sway = true;
    return @bitCast(flagged);
}

pub fn shimmering(cell_bits: u32) u32 {
    var flagged: layout.Cell = @bitCast(cell_bits);
    flagged.shimmer = true;
    return @bitCast(flagged);
}

/// a map cell's tile on the sheet's second page
pub fn second_page_tile(cell_bits: u32) u32 {
    var flagged: layout.Cell = @bitCast(cell_bits);
    flagged.tint = 1;
    return @bitCast(flagged);
}

/// a moving map cell on the frame `frames` after the one its place in the map gives it
pub fn ahead(cell_bits: u32, frames: u2) u32 {
    var flagged: layout.Cell = @bitCast(cell_bits);
    std.debug.assert(flagged.frames_minus1 > 0);
    flagged.tint |= @as(u3, frames) << 1;
    return @bitCast(flagged);
}

/// a still map cell standing `tiles` over its foot: what stands in it does so that much higher
pub fn lifted(cell_bits: u32, tiles: u5) u32 {
    var raised: layout.Cell = @bitCast(cell_bits);
    std.debug.assert(raised.frames_minus1 == 0);
    raised.ticks = tiles;
    return @bitCast(raised);
}

pub fn sprite(x: f32, y: f32, c: u32, w: u8, h: u8) layout.Sprite {
    std.debug.assert(w <= layout.max_sprite_tiles and h <= layout.max_sprite_tiles);
    const size: layout.Size = .{ .w = @intCast(w), .h = @intCast(h) };
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(size) };
}

/// a world sprite `s` with its art on the sheet's second page
pub fn second_page(s: layout.Sprite) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    std.debug.assert(!size.screen);
    size.second_page = true;
    out.size = @bitCast(size);
    return out;
}

pub fn feet_up(s: layout.Sprite, px: i6) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.feet_up = px;
    out.size = @bitCast(size);
    return out;
}

/// drawn `px` higher, its shadow still thrown from the ground it is over
pub fn off_ground(s: layout.Sprite, px: f32) layout.Sprite {
    const size: layout.Size = @bitCast(s.size);
    const up = @round(px);
    const stands = @as(f32, @floatFromInt(size.feet_up)) - up;
    var out = feet_up(s, @intFromFloat(std.math.clamp(stands, -32, 31)));
    out.y -= up;
    return out;
}

pub fn feet_x(s: layout.Sprite, px: i5) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.feet_x = px;
    out.size = @bitCast(size);
    return out;
}

/// a still `s` standing in the ground: no row under its feet is drawn
pub fn buried(s: layout.Sprite) layout.Sprite {
    var out = s;
    var sheet_cell: layout.Cell = @bitCast(s.cell);
    std.debug.assert(sheet_cell.frames_minus1 == 0 or layout.body_of(s) != null);
    sheet_cell.axis_y = true;
    out.cell = @bitCast(sheet_cell);
    return out;
}

pub fn flat(s: layout.Sprite) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.flat = true;
    out.size = @bitCast(size);
    return out;
}

pub fn unlit(s: layout.Sprite) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.unlit = true;
    out.size = @bitCast(size);
    return out;
}

/// it stands still, in the look of a stiff one (Config.stiff)
pub fn stiff(s: layout.Sprite) layout.Sprite {
    var out = s;
    var held: layout.Cell = @bitCast(s.cell);
    // a body stands still by itself, its frames are its number's; an animated cell's axis means its
    // way through the sheet, a still one's that it is buried
    if (layout.body_of(s) == null) {
        if (held.frames_minus1 > 0) held.axis_y = false;
        held.frames_minus1 = 0;
    }
    held.ticks = layout.mix_stiff;
    held.tint = 0;
    held.shimmer = false;
    out.cell = @bitCast(held);
    return out;
}

/// a still sprite of what is torn out of the ground: none of it where water stands
pub fn of_earth(s: layout.Sprite) layout.Sprite {
    var out = s;
    var torn: layout.Cell = @bitCast(s.cell);
    std.debug.assert(torn.frames_minus1 == 0 or layout.body_of(s) != null);
    torn.shimmer = true;
    torn.ticks = 0;
    torn.tint = @bitCast(layout.Fade{ .stays = true, .of_earth = true });
    out.cell = @bitCast(torn);
    return out;
}

/// `s` drawn at x, y on the screen, not the world (unlit, over it)
pub fn screen(s: layout.Sprite) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.screen = true;
    out.size = @bitCast(size);
    return out;
}

/// every inked px of `s` in palette color `tint` (0: its own colors)
pub fn tinted(s: layout.Sprite, tint: u4) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.tint = tint;
    out.size = @bitCast(size);
    return out;
}

/// a still sprite of a light color: nothing of it is seen, all it covers of what is drawn before it
/// lies in shade; it throws no shadow of its own
pub fn shading(s: layout.Sprite) layout.Sprite {
    var out = tinted(s, 1);
    var whole: layout.Cell = @bitCast(s.cell);
    std.debug.assert(whole.frames_minus1 == 0 or layout.body_of(s) != null);
    whole.shimmer = true;
    whole.ticks = layout.mix_whole;
    out.cell = @bitCast(whole);
    return out;
}

pub fn hud(x: f32, y: f32, c: u32) layout.Sprite {
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(layout.Size{ .screen = true }) };
}

/// one hud cell repeated across `width` px from `x`, the last pulled in to end there
pub fn hud_row(out: []layout.Sprite, x: f32, y: f32, width: u32, c: u32) usize {
    var n: usize = 0;
    var done_px: u32 = 0;
    while (done_px < width) : (done_px += layout.tile_px) {
        const at_px = @min(done_px, width - layout.tile_px);
        out[n] = hud(x + @as(f32, @floatFromInt(at_px)), y, c);
        n += 1;
    }

    return n;
}

// the whole menu atlas as one unlit screen sprite, its top left at screen x, y
/// the menu atlas's top rows from tile column `tx` on
pub fn menu_atlas(x: f32, y: f32, tx: u8, w_px: u32, h_px: u32) layout.Sprite {
    const size: layout.Size = .{
        .w = @intCast(w_px / layout.tile_px),
        .h = @intCast(h_px / layout.tile_px),
        .screen = true,
        .second_page = true,
    };
    return .{
        .x = x,
        .y = y,
        .cell = @bitCast(layout.Cell{ .tx = tx, .ty = 0 }),
        .size = @bitCast(size),
    };
}

pub fn block(x: f32, y: f32, w: u12, h: u12, top: u8) layout.Sprite {
    const b: layout.Block = .{ .w = w, .h = h, .top = top };
    return .{
        .x = x,
        .y = y,
        .cell = @bitCast(b),
        .size = @bitCast(layout.Size{ .block = true }),
    };
}

test "a stiff body is the same body" {
    const last = layout.max_bodies - 1;
    const body = layout.body_sprite(0, 0, last, 2, 2);
    try std.testing.expectEqual(last, layout.body_of(stiff(body)).?);
}
