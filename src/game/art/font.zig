//! the font's cells on the sheet: faces, glyph widths from the ink, glyph lookups

const std = @import("std");
const engine_shaders_layout = @import("engine:shaders/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

const base_ink = @import("base/ink.zig");
const base_font_faces = @import("base/font_faces.zig");

pub const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,!?'-:+";
pub const rows = std.enums.EnumArray(base_font_faces.Face, u8).init(.{
    .plain = 44,
    .bold = 19,
    .cursive = 20,
    .gild = 95,
    .dark = 94,
});
pub const line = 10;
pub const cap = 7;
pub const descender = 2;
pub const space = 2;
pub const cursive_lead = 1;
pub const upright = widths(.plain);
pub const cursive = widths(.cursive);
pub const bold = widths(.bold);

fn widths(face: base_font_faces.Face) [chars.len]u8 {
    var out: [chars.len]u8 = undefined;
    for (&out, 0..) |*w, i| w.* = base_ink.tile(i, rows.get(face)).bright_w;
    return out;
}

pub fn glyph_index(ch: u8) ?u8 {
    const i = std.mem.indexOfScalar(u8, chars, ch) orelse return null;
    return @intCast(i);
}

pub fn glyph(i: u8, face: base_font_faces.Face) u32 {
    return engine_sheet_cell.at(i, rows.get(face));
}

pub fn is_glyph(c: u32) bool {
    const at: engine_shaders_layout.Cell = @bitCast(c);
    for (rows.values) |row| if (at.ty == row and at.tx < chars.len) return true;
    return false;
}
