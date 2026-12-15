//! cell and animation packing helpers for sheet tiles

const std = @import("std");
const shaders_layout = @import("engine:shaders/layout.zig");

pub fn at(tx: u8, ty: u8) u32 {
    return @bitCast(shaders_layout.Cell{ .tx = tx, .ty = ty });
}

pub const empty: u32 = @bitCast(shaders_layout.Cell.empty);

pub fn anim(tx: u8, ty: u8, frames: u3, ticks: u5, axis_y: bool) u32 {
    return @bitCast(shaders_layout.Cell{
        .tx = tx,
        .ty = ty,
        .frames_minus1 = @intCast(frames - 1),
        .axis_y = axis_y,
        .ticks = ticks,
    });
}

pub fn glowing(cell_bits: u32) u32 {
    var flagged: shaders_layout.Cell = @bitCast(cell_bits);
    flagged.glow = true;
    return @bitCast(flagged);
}

pub fn swaying(cell_bits: u32) u32 {
    var flagged: shaders_layout.Cell = @bitCast(cell_bits);
    flagged.sway = true;
    return @bitCast(flagged);
}

pub fn shimmering(cell_bits: u32) u32 {
    var flagged: shaders_layout.Cell = @bitCast(cell_bits);
    flagged.shimmer = true;
    return @bitCast(flagged);
}

pub fn sprite(x: f32, y: f32, c: u32, w: u8, h: u8) shaders_layout.Sprite {
    std.debug.assert(w <= shaders_layout.max_sprite_tiles and h <= shaders_layout.max_sprite_tiles);
    const size: shaders_layout.Size = .{ .w = @intCast(w), .h = @intCast(h) };
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(size) };
}

pub fn feet_up(s: shaders_layout.Sprite, px: i6) shaders_layout.Sprite {
    var out = s;
    var size: shaders_layout.Size = @bitCast(s.size);
    size.feet_up = px;
    out.size = @bitCast(size);
    return out;
}

pub fn feet_x(s: shaders_layout.Sprite, px: i5) shaders_layout.Sprite {
    var out = s;
    var size: shaders_layout.Size = @bitCast(s.size);
    size.feet_x = px;
    out.size = @bitCast(size);
    return out;
}

pub fn flat(s: shaders_layout.Sprite) shaders_layout.Sprite {
    var out = s;
    var size: shaders_layout.Size = @bitCast(s.size);
    size.flat = true;
    out.size = @bitCast(size);
    return out;
}

pub fn unlit(s: shaders_layout.Sprite) shaders_layout.Sprite {
    var out = s;
    var size: shaders_layout.Size = @bitCast(s.size);
    size.unlit = true;
    out.size = @bitCast(size);
    return out;
}

/// every inked px of `s` in palette color `tint` (0: its own colors)
pub fn tinted(s: shaders_layout.Sprite, tint: u4) shaders_layout.Sprite {
    var out = s;
    var size: shaders_layout.Size = @bitCast(s.size);
    size.tint = tint;
    out.size = @bitCast(size);
    return out;
}

pub fn hud(x: f32, y: f32, c: u32) shaders_layout.Sprite {
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(shaders_layout.Size{ .screen = true }) };
}

/// one hud cell repeated across `width` px from `x`, the last pulled in to end there
pub fn hud_row(out: []shaders_layout.Sprite, x: f32, y: f32, width: u32, c: u32) usize {
    var n: usize = 0;
    var done_px: u32 = 0;
    while (done_px < width) : (done_px += shaders_layout.tile_px) {
        const at_px = @min(done_px, width - shaders_layout.tile_px);
        out[n] = hud(x + @as(f32, @floatFromInt(at_px)), y, c);
        n += 1;
    }

    return n;
}

// the whole menu atlas as one unlit screen sprite, its top left at screen x, y
pub fn menu_atlas(x: f32, y: f32, w_px: u32, h_px: u32) shaders_layout.Sprite {
    const size: shaders_layout.Size = .{
        .w = @intCast(w_px / shaders_layout.tile_px),
        .h = @intCast(h_px / shaders_layout.tile_px),
        .screen = true,
        .menu = true,
    };
    return .{
        .x = x,
        .y = y,
        .cell = @bitCast(shaders_layout.Cell{ .tx = 0, .ty = 0 }),
        .size = @bitCast(size),
    };
}

pub fn block(x: f32, y: f32, w: u12, h: u12, top: u8) shaders_layout.Sprite {
    const b: shaders_layout.Block = .{ .w = w, .h = h, .top = top };
    return .{
        .x = x,
        .y = y,
        .cell = @bitCast(b),
        .size = @bitCast(shaders_layout.Size{ .block = true }),
    };
}
