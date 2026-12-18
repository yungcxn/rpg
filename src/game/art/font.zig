//! the font's cells on the sheet: faces, glyph widths from the ink, glyph lookups

const std = @import("std");
const engine_shader_layout = @import("engine:shader/layout.zig");
const engine_sheet_cell = @import("engine:sheet/cell.zig");

const base_ink = @import("base/ink.zig");
const base_font_face = @import("base/font_face.zig");

pub const chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789.,!?'-:+";
pub const rows = std.enums.EnumArray(base_font_face.Face, u8).init(.{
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

fn widths(face: base_font_face.Face) [chars.len]u8 {
    var out: [chars.len]u8 = undefined;
    for (&out, 0..) |*w, i| w.* = base_ink.tile(i, rows.get(face)).bright_w;
    return out;
}

pub fn glyph_index(ch: u8) ?u8 {
    const i = index_of[ch];
    return if (i == no_glyph) null else i;
}

const no_glyph = 0xff;
const index_of = blk: {
    std.debug.assert(chars.len < no_glyph);
    var out: [256]u8 = @splat(no_glyph);
    for (chars, 0..) |ch, i| {
        if (out[ch] == no_glyph) out[ch] = i;
    }
    break :blk out;
};

pub fn glyph(i: u8, face: base_font_face.Face) u32 {
    return engine_sheet_cell.at(i, rows.get(face));
}

pub fn is_glyph(c: u32) bool {
    const at: engine_shader_layout.Cell = @bitCast(c);
    for (rows.values) |row| if (at.ty == row and at.tx < chars.len) return true;
    return false;
}
