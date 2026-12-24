//! a main road that cuts into a step: its way climbs, the walls beside it get lower, he walks up

// agent/workfiles/art/world/rock.txt "road into a step" has the rules, rows count up from the foot
const std = @import("std");
const cliff = @import("../cliff.zig");
const lay = @import("../lay.zig");
const Source = @import("../Source.zig");
const world_grid = @import("../../world/grid.zig");
const land_pack = @import("../../art/land/pack.zig");
const cell = @import("engine:sheet/cell.zig");

const Part = land_pack.way.Part;
const Cut = @This();

/// the tile the road's left edge runs through, one left of its first
left: usize,
width: usize,
/// the first row under the step
foot: usize,
/// how many tiles it climbs; it does so over twice as many
high: usize,

const lowest = 2;
const highest = 4;

pub const Error = error{RoadCannotClimb} || std.mem.Allocator.Error;

pub const Iterator = struct {
    source: *const Source,
    x: usize = 1,
    y: usize = 1,

    pub fn next(roads: *Iterator) Error!?Cut {
        const source = roads.source;
        while (roads.y + 1 < world_grid.h) : ({
            roads.y += 1;
            roads.x = 1;
        }) {
            while (roads.x < world_grid.w) : (roads.x += 1) {
                if (!climbs(source, roads.x, roads.y)) continue;
                const first = roads.x;
                while (climbs(source, roads.x, roads.y)) roads.x += 1;
                const high = source.high[roads.y][first] - source.high[roads.y + 1][first];
                const cut: Cut = .{
                    .left = first - 1,
                    .width = roads.x - first,
                    .foot = roads.y + 1 + high,
                    .high = high,
                };
                try cut.check(source);
                return cut;
            }
        }
        return null;
    }
};

fn climbs(source: *const Source, x: usize, y: usize) bool {
    return x < world_grid.w and source.kind[y][x] == .road and
        cliff.is_seen(source, x, y + 1) and source.high[y][x] > source.high[y + 1][x];
}

fn right(cut: Cut) usize {
    return cut.left + cut.width;
}

fn first_column(cut: Cut) usize {
    return cut.left - 1 - cut.high;
}

fn last_column(cut: Cut) usize {
    return cut.right() + 1 + cut.high;
}

fn top(cut: Cut) usize {
    return cut.foot - 2 * cut.high;
}

// straight, no side way inside it, the step as wide and as deep as its walls need, one column more
// each side for the wall it joins
fn check(cut: Cut, source: *const Source) Error!void {
    if (cut.high < lowest or cut.high > highest) return cut.fail(source, cut.left + 1, cut.foot);
    if (cut.left < cut.high + 2 or cut.last_column() + 1 >= world_grid.w or
        cut.foot + 1 >= world_grid.h or cut.foot < 2 * cut.high + 1)
        return cut.fail(source, cut.left + 1, cut.foot);
    const rim = cut.foot - cut.high;
    const low = source.high[cut.foot][cut.left + 1];
    for (cut.top() - 1..cut.foot + 1) |y| {
        for (cut.first_column() - 1..cut.last_column() + 2) |x| {
            const stands = low + if (y < rim) cut.high else 0;
            const on_road = x > cut.left and x <= cut.right();
            const is_road = source.kind[y][x] == .road;
            const beside_top = y == cut.top() - 1 or y == cut.foot;
            if (source.high[y][x] != stands or (is_road != on_road and !beside_top))
                return cut.fail(source, x, y);
        }
    }
}

fn fail(cut: Cut, source: *const Source, x: usize, y: usize) Error {
    std.debug.print("the road up at {d},{d}, {d} wide and {d} high, has no room: {d},{d} is " ++
        "{t}, {d} high\n", .{
        cut.left + 1, cut.foot, cut.width,         cut.high,
        x,            y,        source.kind[y][x], source.high[y][x],
    });
    return error.RoadCannotClimb;
}

pub fn mark(cut: Cut, source: *const Source, shown: *lay.Shown) void {
    for (cut.foot - cut.high..cut.foot) |y| for (cut.first_column()..cut.last_column() + 1) |x| {
        shown[y][x] = source.high[y][x];
    };
}

pub fn build(cut: Cut, gpa: std.mem.Allocator, land: cliff.Land) !void {
    const above = [2]usize{ cut.left - 1, cut.top() - 1 };
    const high = cliff.high_ground(land.source, above[0], above[1], 0, 0);
    cut.clear(land.thirds);
    for (cut.top()..cut.foot) |y| for (cut.first_column()..cut.last_column() + 1) |x| {
        const one = cut.part_at(x, y) orelse continue;
        const look: land_pack.way.Look = .{ .part = one.part, .high = high };
        const drawn = land_pack.way_tile(look, one.x, one.y, one.lift);
        if (one.part.is_open()) {
            try cliff.put(gpa, land, x, y, drawn);
        } else {
            const tuft = land_pack.way_tile(.{ .part = .tuft, .high = high }, 0, 0, one.lift);
            const has_tuft = one.part == .grass and is_tufted(x, y);
            land.cells[y][x] = .{ drawn, if (has_tuft) tuft else cell.empty };
        }
        if (land.source.kind[y][x] != .road) land.solid[y][x] = true;
    };
    try cut.soften_foot(gpa, land, switch (high) {
        .lawn => .lawn,
        .heather => .heather,
        .grass => .grass,
        .shade => .shade,
    });
}

fn is_tufted(x: usize, y: usize) bool {
    return (7 * x + 11 * y + 3 * x * y) % 9 < 3;
}

const Laid = struct { part: Part, x: u32 = 0, y: u32 = 0, lift: u5 };

fn part_at(cut: Cut, x: usize, y: usize) ?Laid {
    const h = cut.high;
    if (y >= cut.foot or y < cut.top()) return null;
    const row = cut.foot - 1 - y;
    const step = row / 2;
    // the walls' second foot tile, and the upper one of what is two tiles high
    const upper = row % 2 == 1;
    const cy: u32 = @intFromBool(!upper);
    const lift: u5 = @intCast(step);
    if (x >= cut.left and x <= cut.right()) {
        if (x == cut.left) return .{ .part = .way_left, .y = cy, .lift = lift };
        if (x == cut.right()) return .{ .part = .way_right, .y = cy, .lift = lift };
        return .{ .part = .way, .x = @intCast(x - cut.left - 1), .y = cy, .lift = lift };
    }

    const is_left = x < cut.left;
    const out = if (is_left) cut.left - 1 - x else x - cut.right() - 1;
    if (out > h) return null;
    // the grass beside the way, narrower with every step
    const grass = h - 1 - step;
    if (out < grass or (out == grass and !is_left))
        return .{ .part = .grass, .y = cy, .lift = lift };
    if (out == grass) return .{ .part = .shade, .y = cy, .lift = lift };

    const in = h - out;
    const lip = h + in;
    if (row > lip) return null;
    if (in == h - 1) return .{
        .part = if (row == lip) pick(is_left, .left_end, .right_end) else pick(
            is_left,
            .left_end_foot,
            .right_end_foot,
        ),
        .lift = @intCast(in),
    };
    if (row == lip)
        return .{ .part = pick(is_left, .left_lip, .right_lip), .lift = @intCast(h - 1) };
    if (step == in) {
        const high = if (in + 2 == h)
            pick(is_left, .left_foot_high_lip, .right_foot_high_lip)
        else
            pick(is_left, .left_foot_high, .right_foot_high);
        const low = pick(is_left, .left_foot_low, .right_foot_low);
        return .{ .part = if (upper) high else low, .lift = lift };
    }
    const part = if (row + 1 == lip)
        pick(is_left, .left_under, .right_under)
    else
        pick(is_left, .dark, .lit);
    return .{ .part = part, .lift = @intCast(row - in - 1) };
}

fn pick(is_left: bool, west: Part, east: Part) Part {
    return if (is_left) west else east;
}

// nothing lies over what the pieces cover
fn clear(cut: Cut, thirds: *std.ArrayList(lay.Third)) void {
    var kept: usize = 0;
    for (thirds.items) |third| {
        if (cut.part_at(third.at[0], third.at[1])) |one| if (!one.part.is_open()) continue;
        thirds.items[kept] = third;
        kept += 1;
    }
    thirds.shrinkRetainingCapacity(kept);
}

// where another ground lies under the step, the slope's edge runs over it, under the road
fn soften_foot(
    cut: Cut,
    gpa: std.mem.Allocator,
    land: cliff.Land,
    ground: land_pack.grounds.Ground,
) !void {
    const y = cut.foot;
    const first = cut.first_column();
    const last = cut.last_column();
    for (first..last + 1) |x| {
        if (x > cut.left and x < cut.right()) continue;
        // the road's last tile shows half of what lies beside it
        const beside = if (x == cut.right()) x + 1 else x;
        if (lay.ground_at(land.source, beside, y) == ground) continue;
        const west: u4 = @intFromBool(x > first);
        const east: u4 = @intFromBool(x < last);
        const edge = land_pack.ground(ground, @intCast(x), @intCast(y), west | east << 1);
        const cells = &land.cells[y][x];
        if (cells[1] != cell.empty) {
            const at = [2]u16{ @intCast(x), @intCast(y) };
            const place = for (land.thirds.items, 0..) |third, i| {
                if (std.mem.eql(u16, &third.at, &at)) break i;
            } else land.thirds.items.len;
            try land.thirds.insert(gpa, place, .{ .at = at, .cell = cells[1] });
        }
        cells[1] = edge;
    }
}

const testing = std.testing;

// a step `high` tiles high with a straight road up through its middle
fn stepped(source: *Source, high: u8) Cut {
    source.* = .{ .kind = @splat(@splat(.grass)), .high = @splat(@splat(0)) };
    for (source.high[0..21]) |*row| row.* = @splat(high);
    for (&source.kind) |*row| @memset(row[31..34], .road);
    return .{ .left = 30, .width = 3, .foot = 21 + @as(usize, high), .high = high };
}

test "a road up is found with its foot and height, the walls beside it get lower" {
    const source = try testing.allocator.create(Source);
    defer testing.allocator.destroy(source);
    for (lowest..highest + 1) |high| {
        const wanted = stepped(source, @intCast(high));
        var roads: Iterator = .{ .source = source };
        const cut = (try roads.next()).?;
        try testing.expectEqual(wanted, cut);
        try testing.expectEqual(null, try roads.next());
        // the outermost columns are as high as the step, the innermost end two rows over the foot
        // of the last tile, as high up as the road
        const foot_low = cut.part_at(cut.first_column(), cut.foot - 1).?;
        try testing.expectEqual(Part.left_foot_low, foot_low.part);
        const lip = cut.part_at(cut.first_column(), cut.foot - 1 - high).?;
        try testing.expectEqual(Part.left_lip, lip.part);
        try testing.expectEqual(high - 1, lip.lift);
        try testing.expectEqual(null, cut.part_at(cut.first_column(), cut.foot - 2 - high));
        try testing.expectEqual(.right_end, cut.part_at(cut.right() + 2, cut.top()).?.part);
        try testing.expectEqual(high - 1, cut.part_at(cut.left + 1, cut.top()).?.lift);
    }
}

test "a road up with no room for its walls stops the build" {
    const source = try testing.allocator.create(Source);
    defer testing.allocator.destroy(source);
    _ = stepped(source, 4);
    source.high[18][28] = 0;
    var roads: Iterator = .{ .source = source };
    try testing.expectError(error.RoadCannotClimb, roads.next());
    _ = stepped(source, 5);
    roads = .{ .source = source };
    try testing.expectError(error.RoadCannotClimb, roads.next());
}

test "a road up: free on the road, solid beside it, no cell of its walls left open" {
    var state: std.heap.ArenaAllocator = .init(testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const source = try arena.create(Source);
    const cut = stepped(source, 3);
    for (source.kind[cut.foot..]) |*row| for (row) |*kind| {
        if (kind.* == .grass) kind.* = .sand;
    };
    const shown = try arena.create(lay.Shown);
    try cliff.mark(source, shown);
    cut.mark(source, shown);
    const cells = try arena.create(lay.Cells);
    const solid = try arena.create(cliff.Solid);
    solid.* = @splat(@splat(false));
    var thirds = try lay.grounds(arena, source, shown, cells);
    const land: cliff.Land = .{
        .source = source,
        .cells = cells,
        .shown = shown,
        .solid = solid,
        .thirds = &thirds,
    };
    _ = try cliff.build(arena, land);
    try cut.build(arena, land);
    for (cut.top()..cut.foot) |y| {
        for (31..34) |x| try testing.expect(!solid[y][x]);
        try testing.expect(solid[y][30] and solid[y][34]);
    }
    for (cut.foot - 3..cut.foot) |y| for (0..world_grid.w) |x| {
        try testing.expect(cells[y][x][0] != cell.empty);
        try testing.expect(solid[y][x] == (x < 31 or x > 33));
    };
    // the slope's grass runs out over the sand, under the road's edge
    const edge = land_pack.ground(.grass, 30, @intCast(cut.foot), 3);
    try testing.expectEqual(edge, cells[cut.foot][30][1]);
}
