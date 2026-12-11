//! cell and animation packing helpers for sheet tiles

const std = @import("std");
const engine_frame = @import("../frame.zig");

const Cell = engine_frame.Cell;
const Size = engine_frame.Size;
const Sprite = engine_frame.Sprite;

pub fn cell(tx: u8, ty: u8) u32 {
    return @bitCast(Cell{ .tx = tx, .ty = ty });
}

pub const empty: u32 = @bitCast(Cell.empty);

pub fn anim(tx: u8, ty: u8, frames: u3, ticks: u5, axis_y: bool) u32 {
    return @bitCast(Cell{
        .tx = tx,
        .ty = ty,
        .frames_minus1 = @intCast(frames - 1),
        .axis_y = axis_y,
        .ticks = ticks,
    });
}

pub fn glowing(cell_bits: u32) u32 {
    var flagged: Cell = @bitCast(cell_bits);
    flagged.glow = true;
    return @bitCast(flagged);
}

pub fn swaying(cell_bits: u32) u32 {
    var flagged: Cell = @bitCast(cell_bits);
    flagged.sway = true;
    return @bitCast(flagged);
}

pub fn shimmering(cell_bits: u32) u32 {
    var flagged: Cell = @bitCast(cell_bits);
    flagged.shimmer = true;
    return @bitCast(flagged);
}

pub fn sprite(x: f32, y: f32, c: u32, w: u8, h: u8) Sprite {
    std.debug.assert(w <= engine_frame.max_sprite_tiles and h <= engine_frame.max_sprite_tiles);
    const size: Size = .{ .w = @intCast(w), .h = @intCast(h) };
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(size) };
}

pub fn feet_up(s: Sprite, px: i6) Sprite {
    var out = s;
    var size: Size = @bitCast(s.size);
    size.feet_up = px;
    out.size = @bitCast(size);
    return out;
}

pub fn feet_x(s: Sprite, px: i5) Sprite {
    var out = s;
    var size: Size = @bitCast(s.size);
    size.feet_x = px;
    out.size = @bitCast(size);
    return out;
}

pub fn flat(s: Sprite) Sprite {
    var out = s;
    var size: Size = @bitCast(s.size);
    size.flat = true;
    out.size = @bitCast(size);
    return out;
}

pub fn unlit(s: Sprite) Sprite {
    var out = s;
    var size: Size = @bitCast(s.size);
    size.unlit = true;
    out.size = @bitCast(size);
    return out;
}

pub fn hud(x: f32, y: f32, c: u32) Sprite {
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(Size{ .screen = true }) };
}

// the whole menu atlas as one unlit screen sprite, its top left at screen x, y
pub fn menu_atlas(x: f32, y: f32, w_px: u32, h_px: u32) Sprite {
    const size: Size = .{
        .w = @intCast(w_px / engine_frame.tile_px),
        .h = @intCast(h_px / engine_frame.tile_px),
        .screen = true,
        .menu = true,
    };
    return .{ .x = x, .y = y, .cell = @bitCast(Cell{ .tx = 0, .ty = 0 }), .size = @bitCast(size) };
}

pub fn block(x: f32, y: f32, w: u12, h: u12, top: u8) Sprite {
    const b: engine_frame.Block = .{ .w = w, .h = h, .top = top };
    return .{ .x = x, .y = y, .cell = @bitCast(b), .size = @bitCast(Size{ .block = true }) };
}
