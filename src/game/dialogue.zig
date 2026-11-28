// what people say. a page is up to `rows` rows of up to `cols` glyphs, rows split by '\n',
// only glyphs of the font in `art.font`; checked at compile time.
const std = @import("std");
const art = @import("art.zig");

pub const cols = 30;
pub const rows = 3;

pub const princess = pages(.{
    "OH! A VISITOR.\nNOBODY WALKS THE OLD\nROAD ANYMORE.",
    "WHEN THE SUN GOES DOWN,\nFOLLOW THE SUNFLOWERS.\nTHEY GLOW IN THE DARK.",
});

fn pages(comptime text: anytype) [text.len][]const u8 {
    @setEvalBranchQuota(100_000);
    var out: [text.len][]const u8 = undefined;
    for (text, 0..) |page, i| {
        var it = std.mem.splitScalar(u8, page, '\n');
        var n = 0;
        while (it.next()) |row| : (n += 1) {
            if (row.len > cols) @compileError("dialogue row too long: " ++ row);
            for (row) |ch| if (ch != ' ' and art.glyph(ch) == null)
                @compileError("no glyph for '" ++ [_]u8{ch} ++ "' in: " ++ row);
        }
        if (n > rows) @compileError("dialogue page has too many rows: " ++ page);
        out[i] = page;
    }
    return out;
}
