//! cell and animation packing helpers for sheet tiles

const std = @import("std");
const engine_frame = @import("../frame.zig");
const layout = @import("../Renderer/shaders/layout.zig");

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

pub fn sprite(x: f32, y: f32, c: u32, w: u8, h: u8) layout.Sprite {
    std.debug.assert(w <= layout.max_sprite_tiles and h <= layout.max_sprite_tiles);
    const size: layout.Size = .{ .w = @intCast(w), .h = @intCast(h) };
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(size) };
}

pub fn feet_up(s: layout.Sprite, px: i6) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.feet_up = px;
    out.size = @bitCast(size);
    return out;
}

pub fn feet_x(s: layout.Sprite, px: i5) layout.Sprite {
    var out = s;
    var size: layout.Size = @bitCast(s.size);
    size.feet_x = px;
    out.size = @bitCast(size);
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

pub fn hud(x: f32, y: f32, c: u32) layout.Sprite {
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(layout.Size{ .screen = true }) };
}

// the whole menu atlas as one unlit screen sprite, its top left at screen x, y
pub fn menu_atlas(x: f32, y: f32, w_px: u32, h_px: u32) layout.Sprite {
    const size: layout.Size = .{
        .w = @intCast(w_px / layout.tile_px),
        .h = @intCast(h_px / layout.tile_px),
        .screen = true,
        .menu = true,
    };
    return .{
        .x = x,
        .y = y,
        .cell = @bitCast(layout.Cell{ .tx = 0, .ty = 0 }),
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
