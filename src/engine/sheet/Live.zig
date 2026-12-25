//! the bodies a frame shows, each in a spot of the sheet, the one unused longest given away

const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const body_runs = @import("engine:sheet/body_runs.zig");

const Live = @This();

/// a spot holds the biggest body
const spot_tiles = body_runs.max_tiles;
const across = layout.page_tiles_wide / spot_tiles;
const bands = 3;
pub const spots = across * bands;
/// the rows of tiles the spots take under the baked sheet
pub const tile_rows = bands * spot_tiles;
/// texels of one spot in the sheet and in the material
const spot_px = (spot_tiles * layout.tile_px) * (spot_tiles * layout.tile_px);
pub const color_texels = spot_px / layout.color_px;
pub const material_texels = spot_px / layout.material_px;

/// a body's new place: its texels lie at `slot` of the frame's upload
pub const Copy = struct { spot: u8, w: u8, h: u8 };

kept: body_runs.Kept,
// the first `used` spots hold a body each, and the frame that last showed it
body_in: [spots]layout.BodyId = undefined,
shown_in: [spots]u64 = undefined,
used: usize = 0,
frame: u64 = 0,
copies: [spots]Copy = undefined,
copy_count: usize = 0,

pub const Upload = struct {
    colors: []u32,
    material: []u32,
};

/// the tile a spot starts at, from the first live row on
pub fn corner(spot: usize) [2]usize {
    return .{ spot % across * spot_tiles, spot / across * spot_tiles };
}

/// every body among `sprites` given a spot, which its cell in `drawn`, a copy of them, then names
/// (`first_row`: the live rows' on the second page), its texels are in `upload` when they are new
pub fn place(
    live: *Live,
    sprites: []const layout.Sprite,
    drawn: []layout.Sprite,
    first_row: u8,
    upload: Upload,
) []const Copy {
    live.frame += 1;
    live.copy_count = 0;
    for (sprites, 0..) |sprite, i| {
        const id = layout.body_of(sprite) orelse continue;
        const spot = live.spot_for(id, upload) orelse {
            drawn[i].cell = @bitCast(layout.Cell.empty);
            continue;
        };
        var cell: layout.Cell = @bitCast(sprite.cell);
        const at = corner(spot);
        cell.tx = @intCast(at[0]);
        cell.ty = @intCast(first_row + at[1]);
        cell.frames_minus1 = 0;
        cell.sway = false;
        drawn[i].cell = @bitCast(cell);
    }
    return live.copies[0..live.copy_count];
}

fn spot_for(live: *Live, id: layout.BodyId, upload: Upload) ?u8 {
    if (std.mem.findScalar(layout.BodyId, live.body_in[0..live.used], id)) |held| {
        live.shown_in[held] = live.frame;
        return @intCast(held);
    }
    const spot = live.free_spot() orelse return null;
    live.body_in[spot] = id;
    live.shown_in[spot] = live.frame;

    const body = live.kept.bodies[id];
    var buffer: body_runs.Rows = undefined;
    const slot = live.copy_count;
    body_runs.texels(
        live.kept.rows(id, &buffer),
        body.w,
        body.h,
        upload.colors[slot * color_texels ..][0..color_texels],
        upload.material[slot * material_texels ..][0..material_texels],
    );
    live.copies[slot] = .{ .spot = @intCast(spot), .w = body.w, .h = body.h };
    live.copy_count += 1;
    return @intCast(spot);
}

// a spot nothing was in yet, else the one unused longest; null: this frame shows them all
fn free_spot(live: *Live) ?usize {
    if (live.used < spots) {
        defer live.used += 1;
        return live.used;
    }
    const oldest = std.mem.findMin(u64, &live.shown_in);
    return if (live.shown_in[oldest] == live.frame) null else oldest;
}

const Bench = struct {
    colors: [spots * color_texels]u32,
    material: [spots * material_texels]u32,
    fn upload(b: *Bench) Upload {
        return .{ .colors = &b.colors, .material = &b.material };
    }
};

test "a body keeps its spot while shown, the longest unused is given away, too many are not drawn" {
    const t = std.testing;
    // body n: one tile whole in colour n % 15 + 1
    const count = spots + 40;
    var bodies: [count]body_runs.Body = undefined;
    var runs: std.ArrayList(u8) = .empty;
    defer runs.deinit(t.allocator);
    for (&bodies, 0..) |*body, n| {
        body.* = .{ .step = @intCast(runs.items.len / body_runs.run_step), .w = 1, .h = 1 };
        const px: [256]u8 = @splat(@intCast(n % 15 + 1));
        try body_runs.pack(t.allocator, &runs, &px);
    }
    const bench = try t.allocator.create(Bench);
    defer t.allocator.destroy(bench);
    const live = try t.allocator.create(Live);
    defer t.allocator.destroy(live);
    live.* = .{ .kept = .{ .bodies = &bodies, .runs = runs.items } };

    var sprites: [count + 1]layout.Sprite = undefined;
    for (sprites[0..count], 0..) |*s, n| s.* = layout.body_sprite(0, 0, @intCast(n), 1, 1);
    // a tile of the page's own art keeps its cell
    const on_page: layout.Size = .{ .second_page = true };
    sprites[count] = .{ .x = 0, .y = 0, .cell = 77, .size = @bitCast(on_page) };
    var drawn = sprites;

    try t.expectEqual(3, live.place(sprites[0..3], drawn[0..3], 19, bench.upload()).len);
    const first = drawn[0..3].*;
    try t.expectEqual(0x11111111, bench.colors[0]);
    try t.expectEqual(0x33333333, bench.colors[2 * color_texels]);
    try t.expectEqual(0, live.place(sprites[1..3], drawn[1..3], 19, bench.upload()).len);
    try t.expectEqual(first[1..3].*, drawn[1..3].*);

    drawn = sprites;
    const copies = live.place(&sprites, &drawn, 19, bench.upload());
    try t.expectEqual(spots - 3, copies.len);
    try t.expectEqual(first, drawn[0..3].*);
    try t.expectEqual(sprites[count], drawn[count]);
    var seen: std.StaticBitSet(1 << 16) = .empty;
    var shown: usize = 0;
    for (drawn[0..count]) |s| {
        const cell: layout.Cell = @bitCast(s.cell);
        if (!cell.present) continue;
        const at = @as(usize, cell.ty) << 8 | cell.tx;
        try t.expect(!seen.isSet(at) and cell.ty >= 19 and cell.ty < 19 + tile_rows);
        seen.set(at);
        shown += 1;
    }
    try t.expectEqual(spots, shown);

    // body 0 was shown last of all: every other spot goes before its own
    _ = live.place(sprites[0..1], drawn[0..1], 19, bench.upload());
    const others = sprites[spots..count];
    try t.expectEqual(40, live.place(others, drawn[spots..count], 19, bench.upload()).len);
    try t.expectEqual(0, live.place(sprites[0..1], drawn[0..1], 19, bench.upload()).len);
    try t.expectEqual(first[0], drawn[0]);
}

test "bodies past 131072 are shown by their own texels, a mark of the view kept" {
    const t = std.testing;
    const count = 131072 + 3;
    const bodies = try t.allocator.alloc(body_runs.Body, count);
    defer t.allocator.free(bodies);
    var runs: std.ArrayList(u8) = .empty;
    defer runs.deinit(t.allocator);
    // body n: one tile whole in colour n % 15 + 1
    for (1..16) |color| {
        const px: [256]u8 = @splat(@intCast(color));
        try body_runs.pack(t.allocator, &runs, &px);
    }
    const steps = @divExact(runs.items.len, 15 * body_runs.run_step);
    for (bodies, 0..) |*body, n| body.* = .{ .step = @intCast(n % 15 * steps), .w = 1, .h = 1 };

    const bench = try t.allocator.create(Bench);
    defer t.allocator.destroy(bench);
    const live = try t.allocator.create(Live);
    defer t.allocator.destroy(live);
    live.* = .{ .kept = .{ .bodies = bodies, .runs = runs.items } };

    // each beside the one 131072 before it
    const ids = [_]layout.BodyId{ 131072 + 2, 2, 131072 - 1, 131072 + 1, 1 };
    var sprites: [ids.len]layout.Sprite = undefined;
    const buried: u32 = @bitCast(layout.Cell{ .tx = 0, .ty = 0, .axis_y = true });
    for (&sprites, ids) |*sprite, id| {
        sprite.* = layout.body_sprite(0, 0, id, 1, 1);
        sprite.cell |= buried;
    }
    var drawn = sprites;
    try t.expectEqual(ids.len, live.place(&sprites, &drawn, 19, bench.upload()).len);
    for (ids, drawn, 0..) |id, sprite, slot| {
        const color: u32 = id % 15 + 1;
        try t.expectEqual(color * 0x11111111, bench.colors[slot * color_texels]);
        const at = corner(slot);
        const want: layout.Cell = .{
            .tx = @intCast(at[0]),
            .ty = @intCast(19 + at[1]),
            .axis_y = true,
        };
        try t.expectEqual(want, @as(layout.Cell, @bitCast(sprite.cell)));
    }
}
