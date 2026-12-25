//! the skull off the cloth in px, seen from the side, from before, from behind, its jaw apart

const palette = @import("palette");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const cloth_px = @import("cloth_px.zig");
const number = @import("../../../../base/number.zig");
const Color = palette.Color;

pub const View = enum {
    side,
    front,
    back,

    pub fn of(look: [2]f64) View {
        if (@abs(look[0]) >= @abs(look[1])) return .side;
        return if (look[1] > 0) .front else .back;
    }
};

const Picture = struct { top: []const []const u8, jaw: []const []const u8 };

const sides = [3]Picture{
    .{
        .top = &.{
            "..WWWWW..", ".WWWWWWW.", "yWWWWWWWW", "yWWWWWWWW", "yWkkWWkkW",
            "yykkWWkkW", ".yyWWkWW.", "..yWWWWW.", "..ykWkWk.",
        },
        .jaw = &.{ "..bWkWkW.", "..bbyyb.." },
    },
    .{
        .top = &.{
            "...WWWWWW..", "..WWWWWWWW.", ".yWWWWWWWWW", "yWWWWWWWWWW", "yWWkkkWWkkk",
            "yyWkkkWWkkk", "byWWkkWWkkW", ".byWWWkWWW.", "..yyWWWWWW.", "...ykWkWkW.",
        },
        .jaw = &.{ "...bWkWkWk.", "...bbyyyb.." },
    },
    .{
        .top = &.{
            "....WWWWWW...", "..WWWWWWWWW..", ".WWWWWWWWkWW.", "yWWWWWWWkWWWW", "yWWWWWWWWkWWW",
            "yWWkkkWWWkkkW", "yykkkkkWkkkkk", "bykkkkkWkkkkk", "byyWkkWWWkkkW", ".byyWWWkkWWW.",
            "..bbyWWWWWWy.", "...ykWkWkWky.",
        },
        .jaw = &.{ "...bykWkWkWk.", "...bbyyyyyb..", "....bbbbbb..." },
    },
};

// from before it is the cloth's own drawing, round now: lit on its left, in shade on its right
const fronts = [3]Picture{
    .{
        .top = &.{
            "..WWWWW..", ".WWWWWWW.", "WWWWWWWWy", "WWWWWWWWy", "WkkkWkkky",
            "WkkkWkkky", ".WWWkWWy.", "..WWWWy..", "..WkWky..",
        },
        .jaw = &.{ "..WkWky..", "...yyb..." },
    },
    .{
        .top = &.{
            "...WWWWW...", "..WWWWWWW..", ".WWWWWWWWy.", "WWWWWWWWWWy", "WWkkkWkkkWy",
            "WkkkkWkkkky", "WWkkkWkkkWy", ".WWWWkWWWy.", "..WWWWWWy..", "..WkWkWky..",
        },
        .jaw = &.{ "..WkWkWky..", "...yyyyb..." },
    },
    .{
        .top = &.{
            "....WWWWW....", "..WWWWWWWWW..", ".WWWWWWWWWWy.", "WWWWWWWWWWWWy", "WWWWWWWWWWWWy",
            "WWkkkWWWkkkWy", "WkkkkkWkkkkky", "WkkkkkWkkkkky", "WWkkkWkWkkkWy", ".WWWWkkkWWWy.",
            "..WWWWWWWWy..", "..WkWkWkWky..",
        },
        .jaw = &.{ "..WkWkWkWky..", "..bWyyyyyb...", "....bbbbb...." },
    },
};

// from behind bone without a face, the bandana's knot and its two ends down the neck
const backs = [3]Picture{
    .{
        .top = &.{
            "..WWWWW..", ".WWWWWWW.", "WWWWWWWWy", "WWWWWWWWy", "WWWWWWWyy",
            "WWWWWWWyy", ".WWWWWyy.", "..yWWyy..", "...yyb...",
        },
        .jaw = &.{ "...byb...", "...bbb..." },
    },
    .{
        .top = &.{
            "...WWWWW...", "..WWWWWWW..", ".WWWWWWWWy.", "WWWWWWWWWWy", "WWWWWWWWWyy",
            "WWWWWWWWWyy", "WWWWWWWWyyb", ".WWWWWWyyb.", "..yWWWyyb..", "...yyyyb...",
        },
        .jaw = &.{ "...byyyb...", "....bbb...." },
    },
    .{
        .top = &.{
            "....WWWWW....", "..WWWWWWWWW..", ".WWWWWWWWWWy.", "WWWWWWWWWWWWy", "WWWWWWWWWWWWy",
            "WWWWWWWWWWWyy", "WWWWWWWWWWWyy", "WWWWWWWWWWyyb", "WWWWWWWWWyyyb", ".yWWWWWWyyyb.",
            "..yyWWWyyyb..", "...byyyyyb...",
        },
        .jaw = &.{ "...bbyyybb...", "....byyyb....", ".....bbb....." },
    },
};

// the bandana's left and top on the skull seen from the side, from its middle and its jaw
const lies = [3][2]f64{ .{ -3, -11 }, .{ -10, -13 }, .{ -7, -14 } };
const knots = [3][]const []const u8{
    &.{ ".wrw.", "rrwrr", "rw.wr", "r...r" },
    &.{ "..wrw..", ".rrwrr.", "rrw.wrr", "rw...wr", "r.....r" },
    &.{ "...wrw...", "..wrrrw..", ".rrrwrrr.", "rrrw.wrrr", "rrw...wrr", "rw.....wr" },
};

pub const Skull = struct {
    level: u2,
    view: View = .side,
    jaw: f64 = 0,
    nod: f64 = 0,
    age: u32 = 0,

    /// its px on `to`: put(x, y, color, glows), round its middle over the ground it stands on
    pub fn each(skull: Skull, to: anytype) void {
        const l = skull.level;
        const pictures = switch (skull.view) {
            .side => sides[l],
            .front => fronts[l],
            .back => backs[l],
        };
        const tall = cyborg_ink.float(pictures.top.len);
        const wide = pictures.top[0].len;
        const half = cyborg_ink.float(wide / 2);
        // from behind an open jaw would be a mouth on the back of his head
        const open = if (skull.view == .back) 0 else number.half_even(skull.jaw);
        const nod = if (skull.view == .side) skull.nod else 0;
        const drawn_back: f64 = if (open > 1 and skull.view == .side) 1 else 0;
        for (pictures.jaw, 0..) |row, y| for (row, 0..) |own, x| {
            const down = cyborg_ink.float(y) + open - 2;
            bone(to, cyborg_ink.float(x) - half - drawn_back, down, own);
        };
        var gap: f64 = 0;
        while (gap < open) : (gap += 1) for (4..wide - 2) |x|
            to.put(cyborg_ink.float(x) - half, gap - 2, .ink, false);
        for (pictures.top, 0..) |row, y| for (row, 0..) |own, x| {
            const up = tall - cyborg_ink.float(y);
            const lean = number.half_even(nod * up / tall);
            bone(to, cyborg_ink.float(x) - half + lean, -up - 2, own);
        };
        const cloth = &cloth_px.bandanas[l];
        for (cloth.rows, 0..) |row, y| for (row, 0..) |own, x| if (own != '.') {
            const down = lies[l][1] + @as(f64, @floatFromInt(cloth.top)) + cyborg_ink.float(y);
            const lean = number.half_even(nod * (0.5 - down / 30));
            const left = lies[l][0] + @as(f64, @floatFromInt(cloth.left)) + lean;
            to.put(left + cyborg_ink.float(x), down, cloth_px.color_of(own), false);
        };
        switch (skull.view) {
            .side => skull.eyes(to, nod),
            .front => skull.eyes(to, 0),
            .back => for (knots[l], 0..) |row, y| for (row, 0..) |own, x| if (own != '.') to.put(
                cyborg_ink.float(x) - cyborg_ink.float(row.len / 2),
                lies[l][1] + cyborg_ink.float(cloth.rows.len + y) - 1,
                cloth_px.color_of(own),
                false,
            ),
        }
    }

    // from the second level on something burns in them
    fn eyes(skull: Skull, to: anytype, nod: f64) void {
        const lean = number.half_even(nod * 0.6);
        switch (skull.level) {
            0 => {},
            1 => for ([_]f64{ -2, 3 }) |x| {
                // from before they stand even
                const own = if (skull.view == .side) x else @as(f64, if (x < 0) -3 else 3);
                const color: Color = if (skull.age / 3 % 2 == 0) .orange else .sand;
                to.put(own + lean, -7, color, true);
            },
            else => for ([_]f64{ -3, -2, 3, 4 }, [_]f64{ -6, -7, -6, -7 }, 0..) |x, y, i| {
                // each flickers at its own time
                const beat = skull.age + ([4]u32{ 1, 2, 3, 0 })[i];
                const own = if (skull.view == .side or i > 1) x else x - 1;
                to.put(own + lean, y, if (beat % 4 == 0) .snow else .sand, true);
            },
        }
    }
};

fn bone(to: anytype, x: f64, y: f64, own: u8) void {
    if (own == '.') return;
    to.put(x, y, cloth_px.color_of(own), own == 'W' or own == 'y' or own == 'b');
}
