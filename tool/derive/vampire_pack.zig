//! the vampire pack: assets/vampire's frames boxed, equal ones once, in the sheet's free tiles

const std = @import("std");
const blob = @import("blob");
const png = @import("png");
const art = @import("art");
const palette = @import("palette");
const pack = @import("vampire_pack");
const Free = @import("Free.zig");

const tile = art.Grid.tile_px;
const cell_px = pack.cell * tile;
const box_px = pack.box_h * tile;

// a frame's px, its box's; `at` its first place in the table
const Body = struct {
    px: [cell_px * box_px][4]u8,
    w: u8,

    const clear: [4]u8 = @splat(0);

    fn before(bodies: []const Body, a: usize, b: usize) bool {
        if (bodies[a].w != bodies[b].w) return bodies[a].w > bodies[b].w;
        return a < b;
    }
};

pub const levels = pack.levels;
pub const Marks = @FieldType(pack.Table, "marks");

/// lays every level's frames into `sheet` where `free` has room and returns the blob
pub fn lay(
    arena: std.mem.Allocator,
    sheet: png.Rgba,
    free: *Free,
    pngs: *const [pack.levels]png.Rgba,
    marks: Marks,
) ![]const u8 {
    const none: pack.Spot = .{ .tx = 0, .ty = 0, .w = 0 };
    var table: pack.Table = .{ .spots = @splat(@splat(@splat(none))), .marks = marks };
    var bodies: std.ArrayList(Body) = .empty;
    // a frame's body in `bodies`, by its place in the table
    var body_of: [pack.levels][pack.rows][pack.max_frames]?usize = @splat(@splat(@splat(null)));
    var known: std.AutoHashMapUnmanaged([cell_px * box_px][4]u8, usize) = .empty;

    for (pngs, &body_of) |img, *of| {
        try check_size(img);
        for (std.enums.values(pack.Move)) |move| for (std.enums.values(pack.Facing)) |facing| {
            const row = pack.row(move, facing);
            const drawn: usize = if (pack.faces(move, facing)) pack.drawn(move) else 0;
            for (0..img.w / cell_px) |frame| {
                const body = try cut(img, frame, row) orelse {
                    if (frame < drawn) return error.VampireFrameEmpty;
                    continue;
                };
                if (frame >= drawn) return error.VampireFrameWithoutMove;
                of[row][frame] = try once(arena, &bodies, &known, body);
            }
            if (drawn == 0) continue;
            for (pack.flashes(move), drawn..) |lit, frame| {
                const body = bodies.items[of[row][lit].?];
                of[row][frame] = try once(arena, &bodies, &known, white(body));
            }
        };
    }

    const order = try arena.alloc(usize, bodies.items.len);
    for (order, 0..) |*at, i| at.* = i;
    std.mem.sort(usize, order, @as([]const Body, bodies.items), Body.before);
    const spots = try arena.alloc(pack.Spot, bodies.items.len);
    for (order) |i| {
        const body = &bodies.items[i];
        const spot = free.take(body.w, pack.box_h) orelse return error.VampirePackFull;
        try stamp(sheet, body, spot);
        spots[i] = .{ .tx = @intCast(spot[0]), .ty = @intCast(spot[1]), .w = body.w };
    }
    for (&table.spots, body_of) |*level, of| for (level, of) |*row, bodies_of_row| {
        for (row, bodies_of_row) |*spot, body| spot.* = spots[body orelse continue];
    };
    return blob.with_stamp(arena, table);
}

fn check_size(img: png.Rgba) !void {
    var drawn: usize = 0;
    for (std.enums.values(pack.Move)) |move| drawn = @max(drawn, pack.drawn(move));
    if (img.w != drawn * cell_px or img.h != pack.rows * cell_px) return error.VampirePngSize;
}

fn once(
    arena: std.mem.Allocator,
    bodies: *std.ArrayList(Body),
    known: *std.AutoHashMapUnmanaged([cell_px * box_px][4]u8, usize),
    body: Body,
) !usize {
    const entry = try known.getOrPut(arena, body.px);
    if (!entry.found_existing) {
        entry.value_ptr.* = bodies.items.len;
        try bodies.append(arena, body);
    }
    return entry.value_ptr.*;
}

// the lower rows of a cell, as wide as its ink reaches from the middle; null: nothing drawn
fn cut(img: png.Rgba, frame: usize, row: usize) !?Body {
    var body: Body = .{ .px = @splat(Body.clear), .w = 0 };
    var reach: usize = 0;
    for (0..cell_px) |y| for (0..cell_px) |x| {
        const px = img.at(frame * cell_px + x, row * cell_px + y).*;
        if (px[3] == 0) continue;
        if (y < cell_px - box_px) return error.VampireInkTooHigh;
        body.px[(y - (cell_px - box_px)) * cell_px + x] = px;
        reach = @max(reach, if (x < cell_px / 2) cell_px / 2 - x else x + 1 - cell_px / 2);
    };
    if (reach == 0) return null;
    body.w = @intCast(std.math.divCeil(usize, 2 * reach, tile) catch unreachable);
    return body;
}

// all snow inside, the ink that rims the figure kept, the eyes dark
fn white(body: Body) Body {
    const snow = bytes_of(.snow);
    const ink = bytes_of(.ink);
    var out = body;
    for (&out.px, 0..) |*px, i| {
        if (px[3] == 0) continue;
        if (std.mem.eql(u8, px, &bytes_of(.pink))) {
            px.* = ink;
            continue;
        }
        const rim = std.mem.eql(u8, px, &ink) and at_edge(&body, i % cell_px, i / cell_px);
        if (!rim) px.* = snow;
    }
    return out;
}

fn bytes_of(color: palette.Color) [4]u8 {
    const rgb = palette.rgb[@backingInt(color)];
    return .{ @intCast(rgb >> 16), @intCast(rgb >> 8 & 0xff), @intCast(rgb & 0xff), 255 };
}

fn at_edge(body: *const Body, x: usize, y: usize) bool {
    if (x == 0 or x == cell_px - 1 or y == 0 or y == box_px - 1) return true;
    const i = y * cell_px + x;
    for ([_]usize{ i - 1, i + 1, i - cell_px, i + cell_px }) |near| {
        if (body.px[near][3] == 0) return true;
    }
    return false;
}

fn stamp(sheet: png.Rgba, body: *const Body, spot: [2]usize) !void {
    const w = @as(usize, body.w) * tile;
    const left = (cell_px - w) / 2;
    for (0..box_px) |y| for (0..w) |x| {
        const to = sheet.at(spot[0] * tile + x, spot[1] * tile + y);
        if (to[3] != 0) return error.VampirePackTileDrawn;
        to.* = body.px[y * cell_px + left + x];
    };
}

/// marks.txt: `<move> <facing> <frame>`, then a name and x,y for every field of `pack.Marks`
pub fn parse_marks(text: []const u8) !Marks {
    var out: Marks = @splat(@splat(std.mem.zeroes(pack.Marks)));
    var seen: [pack.rows][pack.max_frames]bool = @splat(@splat(false));
    var lines = std.mem.tokenizeScalar(u8, text, '\n');
    while (lines.next()) |line| {
        var words = std.mem.tokenizeScalar(u8, line, ' ');
        const move = std.meta.stringToEnum(pack.Move, words.next() orelse continue) orelse
            return error.VampireMarkMove;
        const facing = std.meta.stringToEnum(pack.Facing, words.next() orelse "") orelse
            return error.VampireMarkFacing;
        const frame = try std.fmt.parseInt(usize, words.next() orelse "", 10);
        if (frame >= pack.drawn(move)) return error.VampireMarkFrame;
        const row = pack.row(move, facing);
        inline for (@typeInfo(pack.Marks).@"struct".field_names) |name| {
            if (!std.mem.eql(u8, words.next() orelse "", name)) return error.VampireMarkName;
            var pair = std.mem.splitScalar(u8, words.next() orelse "", ',');
            for (&@field(out[row][frame], name)) |*px| {
                px.* = try std.fmt.parseInt(u8, pair.next() orelse "", 10);
                if (px.* >= cell_px) return error.VampireMarkPastCell;
            }
        }
        seen[row][frame] = true;
    }
    for (std.enums.values(pack.Move)) |move| for (std.enums.values(pack.Facing)) |facing| {
        if (!pack.faces(move, facing)) continue;
        const row = pack.row(move, facing);
        for (seen[row][0..pack.drawn(move)]) |has| if (!has) return error.VampireFrameWithoutMarks;
        for (pack.flashes(move), pack.drawn(move)..) |lit, frame| out[row][frame] = out[row][lit];
    };
    return out;
}

test "a white frame keeps the ink of its rim alone" {
    const t = std.testing;
    var body: Body = .{ .px = @splat(Body.clear), .w = 1 };
    const wine = bytes_of(.wine);
    // 3 x 3 px: ink all round and in the middle, wine between
    for (4..9) |y| for (20..25) |x| {
        const rim = x == 20 or x == 24 or y == 4 or y == 8;
        const middle = x == 22 and y == 6;
        body.px[y * cell_px + x] = if (rim or middle) bytes_of(.ink) else wine;
    };
    const lit = white(body);
    try t.expectEqual(bytes_of(.ink), lit.px[4 * cell_px + 21]);
    try t.expectEqual(bytes_of(.snow), lit.px[5 * cell_px + 21]);
    try t.expectEqual(bytes_of(.snow), lit.px[6 * cell_px + 22]);
    try t.expectEqual(Body.clear, lit.px[0]);
}

test "marks: every drawn frame has its line, a flash its frame's" {
    try std.testing.expectError(error.VampireFrameWithoutMarks, parse_marks(""));
    try std.testing.expectError(error.VampireMarkMove, parse_marks("fly down 0"));
    try std.testing.expectError(error.VampireMarkFrame, parse_marks("idle down 2"));
}
