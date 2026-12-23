//! his drawn head for the eight views of a turn: four sides, set on the neck of a headless pose

const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const Color = @import("palette").Color;

const Head = struct { rows: [11]*const [16]u8, neck: [2]f64 };

// agent/workfiles/art/cyborg/head_right.txt, head_up.txt, head_down.txt
const right: Head = .{ .neck = .{ 8, 11 }, .rows = .{
    ".......k.kkk....",
    "....kkkukwuuk...",
    "...kwuuwwuwwwk..",
    "..kuuwuwwuwuuwk.",
    "..kuwwwuwwwuwk..",
    "..kwuwwwwwowwk..",
    ".kwwwoowwooook..",
    "..kkkkkkkkkkkrk.",
    "...kwwouuoWkork.",
    "....kwowwwooook.",
    ".....kkkwwwwwk..",
} };
const up: Head = .{ .neck = .{ 8, 11 }, .rows = .{
    ".......kkk......",
    "...k.kkuuuk.k...",
    "..kukuuwuwwkuk..",
    "...kwwwwuwwuuk..",
    "..kuuwwwuwuuwuk.",
    "..kwuuwuwwuwwk..",
    ".krkkkkkkkkkkk..",
    "..kwuwwwwuwwwk..",
    "...kwwwwwwwwkk..",
    "...kkkkkkkkk....",
    "................",
} };
// the right side turned round, the lens on this eye
const left: Head = .{ .neck = .{ 7, 11 }, .rows = .{
    "....kkk.k.......",
    "...kuuwkukkk....",
    "..kwwwuwwuuwk...",
    ".kwuuwuwwuwuuk..",
    "..kwuwwwuwwwuk..",
    "..kwwowwwwwuwk..",
    "..koooowwoowwwk.",
    "..kkkkkkkkkkkk..",
    "..kokWrkuuowk...",
    ".kookrrkwwowk...",
    "..kwwwwwkkk.....",
} };
const down: Head = .{ .neck = .{ 8, 11 }, .rows = .{
    "......k.kk......",
    ".....kukwukkk...",
    "..k.kwuuuwwuwk..",
    ".kukuuuwuwuwuk..",
    ".kwuuwuwwwuwwwk.",
    "..kwwwwwwwwwwk..",
    "..kwwwwowowowk..",
    "..kuwooookkouk..",
    "..kuowwokWrkkk..",
    "...kuWkokrrkkk..",
    "....kwoookkk....",
} };

const Turned = struct { head: Head, aside: f64 = 0 };
const views = [8]Turned{
    .{ .head = right },
    .{ .head = up, .aside = 1 },
    .{ .head = up },
    .{ .head = up, .aside = -1 },
    .{ .head = left },
    .{ .head = down, .aside = -1 },
    .{ .head = down },
    .{ .head = down, .aside = 1 },
};

pub fn put(c: Canvas, view: usize, neck: [2]f64, solid: ?Color, keep: f64) void {
    const turned = views[view];
    for (turned.head.rows, 0..) |row, j| for (row, 0..) |glyph, i| {
        const index = art.Grid.glyph_index(glyph) orelse continue;
        if (index == 0) continue;
        const x = @round(neck[0]) + turned.aside + form_fx.float(i) - turned.head.neck[0];
        const y = @round(neck[1]) + form_fx.float(j) - turned.head.neck[1];
        if (keep < 1 and !Canvas.keep_at(x, y, keep)) continue;
        const color = solid orelse {
            c.put_raw(x, y, index);
            continue;
        };
        c.put(x, y, if (index == @backingInt(Color.ink) and keep >= 1) .ink else color);
    };
}
