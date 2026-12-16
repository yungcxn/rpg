//! cell and animation packing helpers for sheet tiles

const std = @import("std");
const shader_layout = @import("engine:shader/layout.zig");

pub fn at(tx: u8, ty: u8) u32 {
    return @bitCast(shader_layout.Cell{ .tx = tx, .ty = ty });
}

pub const empty: u32 = @bitCast(shader_layout.Cell.empty);

pub fn anim(tx: u8, ty: u8, frames: u3, ticks: u5, axis_y: bool) u32 {
    return @bitCast(shader_layout.Cell{
        .tx = tx,
        .ty = ty,
        .frames_minus1 = @intCast(frames - 1),
        .axis_y = axis_y,
        .ticks = ticks,
    });
}

pub fn glowing(cell_bits: u32) u32 {
    var flagged: shader_layout.Cell = @bitCast(cell_bits);
    flagged.glow = true;
    return @bitCast(flagged);
}

pub fn swaying(cell_bits: u32) u32 {
    var flagged: shader_layout.Cell = @bitCast(cell_bits);
    flagged.sway = true;
    return @bitCast(flagged);
}

pub fn shimmering(cell_bits: u32) u32 {
    var flagged: shader_layout.Cell = @bitCast(cell_bits);
    flagged.shimmer = true;
    return @bitCast(flagged);
}

pub fn sprite(x: f32, y: f32, c: u32, w: u8, h: u8) shader_layout.Sprite {
    std.debug.assert(w <= shader_layout.max_sprite_tiles and h <= shader_layout.max_sprite_tiles);
    const size: shader_layout.Size = .{ .w = @intCast(w), .h = @intCast(h) };
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(size) };
}

pub fn feet_up(s: shader_layout.Sprite, px: i6) shader_layout.Sprite {
    var out = s;
    var size: shader_layout.Size = @bitCast(s.size);
    size.feet_up = px;
    out.size = @bitCast(size);
    return out;
}

pub fn feet_x(s: shader_layout.Sprite, px: i5) shader_layout.Sprite {
    var out = s;
    var size: shader_layout.Size = @bitCast(s.size);
    size.feet_x = px;
    out.size = @bitCast(size);
    return out;
}

pub fn flat(s: shader_layout.Sprite) shader_layout.Sprite {
    var out = s;
    var size: shader_layout.Size = @bitCast(s.size);
    size.flat = true;
    out.size = @bitCast(size);
    return out;
}

pub fn unlit(s: shader_layout.Sprite) shader_layout.Sprite {
    var out = s;
    var size: shader_layout.Size = @bitCast(s.size);
    size.unlit = true;
    out.size = @bitCast(size);
    return out;
}

/// `s` drawn at x, y on the screen, not the world (unlit, over it)
pub fn screen(s: shader_layout.Sprite) shader_layout.Sprite {
    var out = s;
    var size: shader_layout.Size = @bitCast(s.size);
    size.screen = true;
    out.size = @bitCast(size);
    return out;
}

/// every inked px of `s` in palette color `tint` (0: its own colors)
pub fn tinted(s: shader_layout.Sprite, tint: u4) shader_layout.Sprite {
    var out = s;
    var size: shader_layout.Size = @bitCast(s.size);
    size.tint = tint;
    out.size = @bitCast(size);
    return out;
}

pub fn hud(x: f32, y: f32, c: u32) shader_layout.Sprite {
    return .{ .x = x, .y = y, .cell = c, .size = @bitCast(shader_layout.Size{ .screen = true }) };
}

/// one hud cell repeated across `width` px from `x`, the last pulled in to end there
pub fn hud_row(out: []shader_layout.Sprite, x: f32, y: f32, width: u32, c: u32) usize {
    var n: usize = 0;
    var done_px: u32 = 0;
    while (done_px < width) : (done_px += shader_layout.tile_px) {
        const at_px = @min(done_px, width - shader_layout.tile_px);
        out[n] = hud(x + @as(f32, @floatFromInt(at_px)), y, c);
        n += 1;
    }

    return n;
}

// the whole menu atlas as one unlit screen sprite, its top left at screen x, y
pub fn menu_atlas(x: f32, y: f32, w_px: u32, h_px: u32) shader_layout.Sprite {
    const size: shader_layout.Size = .{
        .w = @intCast(w_px / shader_layout.tile_px),
        .h = @intCast(h_px / shader_layout.tile_px),
        .screen = true,
        .menu = true,
    };
    return .{
        .x = x,
        .y = y,
        .cell = @bitCast(shader_layout.Cell{ .tx = 0, .ty = 0 }),
        .size = @bitCast(size),
    };
}

pub fn block(x: f32, y: f32, w: u12, h: u12, top: u8) shader_layout.Sprite {
    const b: shader_layout.Block = .{ .w = w, .h = h, .top = top };
    return .{
        .x = x,
        .y = y,
        .cell = @bitCast(b),
        .size = @bitCast(shader_layout.Size{ .block = true }),
    };
}
