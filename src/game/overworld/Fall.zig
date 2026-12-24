//! the river's waterfalls: veils over a step, parted by rocks on its rim, foam at the foot

// found in the map: a run of fall tiles as high as the step. rows and columns:
// agent/workfiles/art/world/falls.txt
const std = @import("std");
const cliff = @import("cliff.zig");
const lay = @import("lay.zig");
const Source = @import("Source.zig");
const world_grid = @import("../world/grid.zig");
const land_pack = @import("../art/land/pack.zig");
const land_drawn = @import("../art/land/drawn.zig");
const prop = @import("../art/prop.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const shader_hash = @import("engine:shader/hash.zig");

const Drops = @import("Fall/Drops.zig");
const Piece = land_pack.Piece;
const Part = land_pack.fall.Part;
const tile = layout.tile_px;

pub const Error = error{FallHasNoRoom} || std.mem.Allocator.Error;

pub const Placed = struct {
    // drawn on the ground, in this order; the moving ones run on the gpu's clock
    flats: std.ArrayList(layout.Sprite) = .empty,
    // sorted by the row of their feet
    standing: std.ArrayList(layout.Sprite) = .empty,
    // where drops fly: Drops.drop says where each is at a tick
    sprays: std.ArrayList(Drops) = .empty,
};

/// a rock on the rim, by the column of its first tile, counted from the fall's
const Stone = struct {
    at: usize,
    kind: Kind,

    const Kind = enum { isle, slim, slim_mirrored };

    fn look(stone: Stone) land_pack.fall.Look {
        return .{
            .part = if (stone.kind == .isle) .isle else .slim,
            .mirrored = stone.kind == .slim_mirrored,
        };
    }

    fn wide(stone: Stone) usize {
        return if (stone.kind == .isle) land_drawn.falls.isle.w else land_drawn.falls.slim.w;
    }
};

/// the rocks of a fall by how many columns it has: one with a bit of meadow, the rest bare
fn stones_of(columns: usize) ?[]const Stone {
    return switch (columns) {
        11 => &.{ .{ .at = 2, .kind = .isle }, .{ .at = 7, .kind = .slim } },
        13 => &.{ .{ .at = 3, .kind = .isle }, .{ .at = 9, .kind = .slim } },
        24 => &.{
            .{ .at = 2, .kind = .slim_mirrored },
            .{ .at = 6, .kind = .isle },
            .{ .at = 12, .kind = .slim },
            .{ .at = 17, .kind = .slim_mirrored },
        },
        else => null,
    };
}

// the rocks are drawn for these two
const lowest = 4;
const highest = 6;

/// frames a repeat of the veil runs behind the first, so none lines up with the next
const behind = [_]usize{ 0, 2, 1, 3, 1, 2 };

const Fall = @This();

/// the columns the river's edges run through
left: usize,
right: usize,
/// the first row of the face and the first under it
rim: usize,
foot: usize,
stones: []const Stone = &.{},

const Iterator = struct {
    source: *const Source,
    x: usize = 0,
    y: usize = 1,

    fn next(falls: *Iterator) Error!?Fall {
        const kinds = &falls.source.kind;
        while (falls.y < world_grid.h) : ({
            falls.y += 1;
            falls.x = 0;
        }) {
            while (falls.x < world_grid.w) : (falls.x += 1) {
                if (!begins(kinds, falls.x, falls.y)) continue;
                const left = falls.x;
                while (falls.x < world_grid.w and begins(kinds, falls.x, falls.y)) falls.x += 1;
                var foot = falls.y;
                while (foot < world_grid.h and kinds[foot][left] == .fall) foot += 1;
                var fall: Fall = .{
                    .left = left,
                    .right = falls.x - 1,
                    .rim = falls.y,
                    .foot = foot,
                };
                fall.stones = stones_of(falls.x - left) orelse
                    return fall.fail(falls.source, left, falls.y);
                try fall.check(falls.source);
                return fall;
            }
        }
        return null;
    }
};

fn begins(kinds: *const [world_grid.h][world_grid.w]Source.Kind, x: usize, y: usize) bool {
    return kinds[y][x] == .fall and kinds[y - 1][x] != .fall;
}

// all of the face falling water, as high as the step beside it too; a row of river over it, under
// it two that reach a column further out on each side
fn check(fall: Fall, source: *const Source) Error!void {
    const high = fall.foot - fall.rim;
    const has_room = fall.left > 0 and fall.right + 1 < world_grid.w and
        fall.foot + 1 < world_grid.h;
    if ((high != lowest and high != highest) or !has_room) {
        return fall.fail(source, fall.left, fall.rim);
    }
    const low = source.high[fall.foot][fall.left];
    for (fall.rim - 1..fall.foot + 2) |y| for (fall.left - 1..fall.right + 2) |x| {
        const is_inside = x >= fall.left and x <= fall.right;
        const kind = source.kind[y][x];
        const is_face = y >= fall.rim and y < fall.foot;
        const is_river = lay.is_deep(kind) and kind != .fall;
        const is_over = y < fall.rim and (!is_inside or lay.is_deep(kind));
        const is_right_kind = if (is_face) (kind == .fall) == is_inside else is_over or is_river;
        const stands = low + if (y < fall.rim) high else 0;
        if (!is_right_kind or source.high[y][x] != stands) return fall.fail(source, x, y);
    };
}

fn fail(fall: Fall, source: *const Source, x: usize, y: usize) Error {
    std.debug.print("the waterfall at {d},{d}, {d} wide and {d} high, has no room: {d},{d} is " ++
        "{t}, {d} high\n", .{
        fall.left, fall.rim, fall.right + 1 - fall.left, fall.foot - fall.rim,
        x,         y,        source.kind[y][x],          source.high[y][x],
    });
    return error.FallHasNoRoom;
}

/// after cliff.build, which leaves these rims open
pub fn build(gpa: std.mem.Allocator, land: cliff.Land, out: *Placed) Error!void {
    var falls: Iterator = .{ .source = land.source };
    while (try falls.next()) |fall| {
        fall.water(land);
        for (fall.stones) |stone| fall.rock(land, stone);
        fall.clear_shade(land);
        try fall.rings(land);
        for (fall.stones) |stone| try fall.dress(gpa, stone, out);
        try fall.froth(gpa, out);
    }
}

fn water(fall: Fall, land: cliff.Land) void {
    for (fall.left + 1..fall.right) |x| {
        const column = x - fall.left - 1;
        const pair = column / land_drawn.falls.pull.w;
        const look: land_pack.fall.Look = .{ .part = .pull, .mirrored = pair % 2 == 1 };
        const frame = land_pack.fall.frames - behind[pair % behind.len];
        land.cells[fall.rim - 1][x] = .{
            moving(look, column, x, fall.rim - 1, frame),
            cell.empty,
        };
    }
    for (fall.rim..fall.foot) |y| {
        const row = y - fall.rim;
        const lift: u5 = @intCast(fall.foot - 1 - y);
        // 16 px down is two frames of 8 px
        const scrolled = 2 * row;
        for (fall.left..fall.right + 1) |x| {
            land.solid[y][x] = true;
            const column = x - fall.left;
            if (x > fall.left and x < fall.right) {
                const part: Part = if (row == 0) .brink else .veil;
                const late = behind[column / land_drawn.falls.veil.w % behind.len];
                const frame = scrolled + land_pack.fall.frames - late;
                land.cells[y][x] = .{ moving(.{ .part = part }, column, x, y, frame), cell.empty };
                continue;
            }
            const under: land_pack.rock.Part = if (lift == 0) .foot else .face;
            const wall: land_pack.rock.Part = if (row == 0) .lip else under;
            const part: Part = if (row == 0) .brink_edge else .edge;
            const look: land_pack.fall.Look = .{ .part = part, .mirrored = x == fall.right };
            land.cells[y][x] = .{
                land_pack.rock_tile(.{ .part = wall }, @intCast(x), @intCast(y), lift),
                moving(look, 0, x, y, scrolled),
            };
        }
    }
}

// a part's column at map tile x, y, `frame` frames ahead of the clock: the gpu adds the tile's
// place, here it is taken off again, so what falls through many tiles stays whole
fn moving(look: land_pack.fall.Look, column: usize, x: usize, y: usize, frame: usize) u32 {
    const ahead: u2 = @truncate(frame -% x -% y);
    return land_pack.fall_water(look, @intCast(column), ahead);
}

fn rock(fall: Fall, land: cliff.Land, stone: Stone) void {
    const high = fall.foot - fall.rim;
    for (0..high + 1) |k| {
        const y = fall.rim - 1 + k;
        const lift: u5 = @intCast(if (k == 0) 0 else high - k);
        const row: u32 = @intCast(rock_row(k, high));
        for (0..stone.wide()) |i| {
            const x = fall.left + stone.at + i;
            const is_bare = stone.kind == .isle and i == 1 and row >= 2 and row <= 5;
            land.cells[y][x][1] = if (is_bare)
                // the face's column the drawn sides go on from
                land_pack.fall_tile(.{ .part = .wet_face }, 2, row, lift)
            else
                land_pack.fall_tile(stone.look(), @intCast(i), row, lift);
        }
    }
}

// the drawn row k rows under the one over the rim: a low fall leaves out the two straight ones
fn rock_row(k: usize, high: usize) usize {
    return if (k < 3) k else k + highest - high;
}

// the wall's shade falls on the ground beside the river, not on its water
fn clear_shade(fall: Fall, land: cliff.Land) void {
    const kinds = &land.source.kind[fall.foot];
    var x = fall.left;
    while (x > 0 and lay.is_deep(kinds[x - 1])) x -= 1;
    while (x < world_grid.w and lay.is_deep(kinds[x])) : (x += 1) {
        const shade = land_pack.rock_tile(
            .{ .part = .shade_wave, .hatch = .navy },
            @intCast(x + fall.foot - 1),
            0,
            0,
        );
        const cells = &land.cells[fall.foot][x];
        if (cells[1] == shade) cells[1] = cell.empty;
        for (land.thirds.items, 0..) |third, i| {
            if (third.at[0] != x or third.at[1] != fall.foot or third.cell != shade) continue;
            _ = land.thirds.orderedRemove(i);
            break;
        }
    }
}

// the push runs off in two rows of lines, the second one with fewer: a pair of columns each, its
// line as far down as chance has it
fn rings(fall: Fall, land: cliff.Land) Error!void {
    const wide = land_drawn.falls.ring.w;
    const whole = (fall.right + 1 - fall.left) / wide * wide;
    for (0..2) |row| for (0..whole) |column| {
        const x = fall.left + column;
        const y = fall.foot + row;
        const pair: u32 = @intCast(column / wide);
        const roll = shader_hash.scramble(pair ^ @as(u32, @intCast(fall.foot)) << 16);
        const chance = roll >> 16 & 7;
        if (chance < 2 or row == 1 and chance < 5) continue;
        if (land.cells[y][x][1] != cell.empty) return fall.fail(land.source, x, y);
        const look: land_pack.fall.Look = .{ .part = .ring, .mirrored = roll & 1 != 0 };
        land.cells[y][x][1] = moving(look, column, x, y, roll >> 4 & 3);
    };
}

fn dress(fall: Fall, gpa: std.mem.Allocator, stone: Stone, out: *Placed) Error!void {
    const x = px(fall.left + stone.at);
    const rim = px(fall.rim);
    const high = fall.foot - fall.rim;
    switch (stone.kind) {
        .isle => {
            // two threads a tile, from the rock's own left edge
            for ([_]i32{ 8, 17, 24, 33 }) |right| {
                try drip(gpa, out, x + right, rim + tile, high - 1);
            }
            const ledge = comptime land_pack.of(land_drawn.rock.ledge);
            const under = px(if (high > lowest) 2 else 1) + 8;
            const hung = land_pack.sprite(ledge, float(x + 8), float(rim + under));
            try out.flats.append(gpa, cell.flat(hung));
            const bush = cell.sprite(float(x + 12), float(rim - tile), prop.objects.bush, 1, 1);
            try out.standing.append(gpa, bush);
        },
        // its foot is under water
        .slim, .slim_mirrored => try drip(gpa, out, x + 9, rim + tile, high - 3),
    }
}

fn drip(gpa: std.mem.Allocator, out: *Placed, x: i32, y: i32, rows: usize) !void {
    const of = land_drawn.falls.drip;
    var done: usize = 0;
    while (done < rows) : (done += of.h) {
        const high: u8 = @intCast(@min(rows - done, of.h));
        const at = cell.anim(of.tx, of.ty, land_pack.fall.frames, land_pack.fall.ticks, false);
        try out.flats.append(gpa, sprite(at, x, y + px(done), 1, high));
    }
}

// foam in runs between the rock that stays dry, smaller at both ends of each
fn froth(fall: Fall, gpa: std.mem.Allocator, out: *Placed) Error!void {
    // px from an end's place to where its first heads show
    const end_px = 7;
    var from = fall.left + 1;
    var end = px(fall.left - 1) + end_px;
    for (fall.stones) |stone| if (stone.kind == .isle) {
        const at = fall.left + stone.at;
        try fall.froth_run(gpa, out, from, at - 1, end, px(at - 1));
        from = at + stone.wide() + 1;
        end = px(at + stone.wide() - 1);
    };
    try fall.froth_run(gpa, out, from, fall.right, end, px(fall.right) - end_px);
}

// columns `from` to `to`, that one not; the left end at px `first`, the right one at `last`
fn froth_run(
    fall: Fall,
    gpa: std.mem.Allocator,
    out: *Placed,
    from: usize,
    to: usize,
    first: i32,
    last: i32,
) Error!void {
    const y = px(fall.foot) - 7;
    const head = land_drawn.falls.foam_end;
    try out.flats.append(gpa, foam(head, first, y, head.w));
    var mirrored = foam(head, last, y, head.w);
    var turned: layout.Cell = @bitCast(mirrored.cell);
    turned.flip = true;
    mirrored.cell = @bitCast(turned);
    try out.flats.append(gpa, mirrored);
    var x = from;
    while (x < to) : (x += land_drawn.falls.foam.w) {
        const wide = @min(to - x, land_drawn.falls.foam.w);
        try out.flats.append(gpa, foam(land_drawn.falls.foam, px(x), y, @intCast(wide)));
    }
    try out.sprays.append(gpa, .{
        .left = px(from) - 4,
        .right = px(to) + 4,
        .foot = px(fall.foot),
    });
}

fn foam(of: Piece, x: i32, y: i32, wide: u8) layout.Sprite {
    const at = cell.anim(of.tx, of.ty, land_pack.fall.frames, land_pack.fall.ticks, true);
    return sprite(at, x, y, wide, 1);
}

fn sprite(at: u32, x: i32, y: i32, wide: u8, high: u8) layout.Sprite {
    return cell.flat(cell.second_page(cell.sprite(float(x), float(y), at, wide, high)));
}

fn px(tiles: usize) i32 {
    return @intCast(tiles * tile);
}

fn float(at: i32) f32 {
    return @floatFromInt(at);
}

const testing = std.testing;
const anim = @import("engine:shader/anim.zig");

// a river that comes down a step at column 40, row 30, two columns wider under it
fn river(source: *Source, wide: usize, high: usize) void {
    source.* = .{ .kind = @splat(@splat(.grass)), .high = @splat(@splat(0)) };
    for (source.high[0..30]) |*row| row.* = @splat(@intCast(high));
    for (source.kind[20..30]) |*row| @memset(row[40..][0..wide], .river);
    for (source.kind[30..][0..high]) |*row| @memset(row[40..][0..wide], .fall);
    for (source.kind[30 + high ..][0..8]) |*row| @memset(row[38..][0 .. wide + 4], .river);
}

const Laid = struct {
    source: Source,
    cells: lay.Cells,
    shown: lay.Shown,
    solid: cliff.Solid,
    out: Placed,

    fn open(arena: std.mem.Allocator, wide: usize, high: usize) !*Laid {
        const laid = try arena.create(Laid);
        river(&laid.source, wide, high);
        laid.solid = @splat(@splat(false));
        laid.out = .{};
        try cliff.mark(&laid.source, &laid.shown);
        var thirds = try lay.grounds(arena, &laid.source, &laid.shown, &laid.cells);
        const land: cliff.Land = .{
            .source = &laid.source,
            .cells = &laid.cells,
            .shown = &laid.shown,
            .solid = &laid.solid,
            .thirds = &thirds,
        };
        _ = try cliff.build(arena, land);
        try build(arena, land, &laid.out);
        for (thirds.items) |third| try testing.expect(third.at[1] != 30 + high);
        return laid;
    }
};

// the frame the gpu shows of a map cell
fn shown_frame(bits: u32, x: usize, y: usize, tick: u32) u32 {
    const at: layout.Cell = @bitCast(bits);
    const phase = layout.map_phase(bits, @intCast(x), @intCast(y));
    return (anim.origin(bits, 1, 1, tick, phase) >> 16) / tile - at.ty;
}

test "falling water stays whole over every tile border, at any tick, and stops him" {
    var state: std.heap.ArenaAllocator = .init(testing.allocator);
    defer state.deinit();
    for ([_][2]usize{ .{ 24, 6 }, .{ 13, 4 }, .{ 11, 4 } }) |size| {
        const laid = try Laid.open(state.allocator(), size[0], size[1]);
        const foot = 30 + size[1];
        for (40..40 + size[0]) |x| {
            const is_bank = x == 40 or x == 39 + size[0];
            const layer: usize = if (is_bank) 1 else 0;
            for ([_]u32{ 0, 5, 1003 }) |tick| {
                const first = shown_frame(laid.cells[30][x][layer], x, 30, tick);
                for (30..foot) |y| {
                    const now = shown_frame(laid.cells[y][x][layer], x, y, tick);
                    try testing.expectEqual((first + 2 * (y - 30)) % 4, now);
                }
            }
            for (30..foot) |y| {
                try testing.expect(laid.solid[y][x]);
                try testing.expect(laid.cells[y][x][0] != cell.empty);
            }
        }
        // the river's own last row runs, the banks' tiles stay
        const last: layout.Cell = @bitCast(laid.cells[29][41][0]);
        const bank: layout.Cell = @bitCast(laid.cells[29][40][0]);
        try testing.expect(last.frames_minus1 > 0 and bank.frames_minus1 == 0);
        // no shade of the wall on the water beside the fall, but on the land beside that
        try testing.expectEqual(cell.empty, laid.cells[foot][39][1]);
        try testing.expect(laid.cells[foot][36][1] != cell.empty);
    }
}

test "a rock stands as high as the wall beside it, foam never lies before the dry one" {
    var state: std.heap.ArenaAllocator = .init(testing.allocator);
    defer state.deinit();
    const laid = try Laid.open(state.allocator(), 24, 6);
    const isle = 40 + 6;
    for (30..36) |y| for (isle..isle + 3) |x| {
        const at: layout.Cell = @bitCast(laid.cells[y][x][1]);
        try testing.expectEqual(35 - y, at.ticks);
    };
    for (laid.out.flats.items) |one| {
        const size: layout.Size = @bitCast(one.size);
        const at: layout.Cell = @bitCast(one.cell);
        try testing.expect(size.flat and size.second_page);
        const is_foam = at.tx == land_drawn.falls.foam.tx and at.ty == land_drawn.falls.foam.ty;
        const right = one.x + @as(f32, @floatFromInt(@as(u32, size.w) * tile));
        if (is_foam) try testing.expect(right <= isle * tile or one.x >= (isle + 3) * tile);
    }
    try testing.expectEqual(1, laid.out.standing.items.len);
    try testing.expectEqual(2, laid.out.sprays.items.len);
}

test "a fall the map gives no room stops the build" {
    var state: std.heap.ArenaAllocator = .init(testing.allocator);
    defer state.deinit();
    const source = try state.allocator().create(Source);
    const Broken = enum { width, height, foot, step, hole };
    for (std.enums.values(Broken)) |broken| {
        river(source, if (broken == .width) 12 else 11, if (broken == .height) 5 else 4);
        switch (broken) {
            .width, .height => {},
            .foot => source.kind[34][39] = .grass,
            .step => source.high[29][45] = 2,
            .hole => source.kind[32][45] = .grass,
        }
        var falls: Iterator = .{ .source = source };
        try testing.expectError(error.FallHasNoRoom, falls.next());
    }
}
