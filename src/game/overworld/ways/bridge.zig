//! the bridges of the land: which stands where, laid as sprites; where he walks on each

const std = @import("std");
const cliff = @import("../cliff.zig");
const Source = @import("../Source.zig");
const world_grid = @import("../../world/grid.zig");
const land_pack = @import("../../art/land/pack.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");
const mirror = @import("mirror.zig");

const span = land_pack.span;
const all = span.all;
const Box = span.Box;
const tile = layout.tile_px;

/// what is drawn, what he may walk on
pub const Out = struct {
    flats: *std.ArrayList(layout.Sprite),
    standing: *std.ArrayList(layout.Sprite),
    // tiles of water beside a bridge's own that its way reaches over
    open: *std.ArrayList([2]u16),
};

pub const Error = error{ UnknownBridge, NoSuchBridge } || mirror.Error ||
    std.mem.Allocator.Error;

pub fn build(gpa: std.mem.Allocator, land: cliff.Land, out: Out) Error!void {
    const seen = try gpa.create([world_grid.h][world_grid.w]bool);
    defer gpa.destroy(seen);
    seen.* = @splat(@splat(false));
    var laid: [all.len]bool = @splat(false);
    for (0..world_grid.h) |y| for (0..world_grid.w) |x| {
        if (seen[y][x] or land.source.kind[y][x] != .bridge) continue;
        const box = try walk(gpa, land.source, seen, x, y);
        inline for (all, 0..) |one, i| {
            if (std.meta.eql(one.box, box)) {
                laid[i] = true;
                try mirror.lay(gpa, land, out.flats, i);
                try lay_pieces(gpa, land, out, one.box, comptime one.pieces());
                try switch (one.kind) {
                    .arch => |arch| walk_arch(gpa, land, out, one.box, arch, comptime one.stand()),
                    .planks => |runs| walk_planks(gpa, land, out, one.box, runs),
                };
                break;
            }
        } else {
            std.debug.print("no bridge is named for {any} (art/land/span.zig all)\n", .{box});
            return error.UnknownBridge;
        }
    };
    for (laid, all) |is_laid, one| if (!is_laid) {
        std.debug.print("the map has no bridge at {any}\n", .{one.box});
        return error.NoSuchBridge;
    };
}

// the box round every bridge tile that hangs together with x, y
fn walk(
    gpa: std.mem.Allocator,
    source: *const Source,
    seen: *[world_grid.h][world_grid.w]bool,
    x: usize,
    y: usize,
) !Box {
    var ends = [4]usize{ x, y, x, y };
    var open: std.ArrayList([2]usize) = .empty;
    defer open.deinit(gpa);
    seen[y][x] = true;
    try open.append(gpa, .{ x, y });
    while (open.pop()) |at| {
        ends = .{
            @min(ends[0], at[0]), @min(ends[1], at[1]), @max(ends[2], at[0]), @max(ends[3], at[1]),
        };
        for ([_][2]usize{
            .{ at[0] + 1, at[1] }, .{ at[0] -| 1, at[1] },
            .{ at[0], at[1] + 1 }, .{ at[0], at[1] -| 1 },
        }) |next| {
            if (next[0] >= world_grid.w or next[1] >= world_grid.h) continue;
            if (seen[next[1]][next[0]] or source.kind[next[1]][next[0]] != .bridge) continue;
            seen[next[1]][next[0]] = true;
            try open.append(gpa, next);
        }
    }
    return .{
        .x = @intCast(ends[0]),
        .y = @intCast(ends[1]),
        .w = @intCast(ends[2] - ends[0] + 1),
        .h = @intCast(ends[3] - ends[1] + 1),
    };
}

fn lay_pieces(
    gpa: std.mem.Allocator,
    land: cliff.Land,
    out: Out,
    box: Box,
    comptime pieces: []const span.Laid,
) !void {
    inline for (pieces) |laid| {
        var piece = comptime land_pack.of(laid.paint);
        if (laid.feet) |row| piece.stands = row;
        if (!laid.stands) piece.stands = null;
        if (laid.is_ramp) {
            const bank = tile_of(laid.x + piece.w * tile / 2);
            piece = land_pack.ramps.get(
                cliff.high_ground(land.source, bank, box.y + box.h + 1, 0, 0),
            );
        }
        if (laid.cut) |cut| if (cut.along) {
            piece.tx += cut.first;
            piece.w = cut.count;
        } else {
            piece.ty += cut.first;
            piece.h = cut.count;
        };
        const placed = sprite(piece, laid.x, laid.y, laid.mirrored);
        if (laid.stands) {
            try out.standing.append(gpa, placed);
        } else try out.flats.append(gpa, cell.flat(placed));
    }
}

fn walk_arch(
    gpa: std.mem.Allocator,
    land: cliff.Land,
    out: Out,
    box: Box,
    arch: span.Arch,
    at: span.Arch.Stand,
) !void {
    const rows = arch.deck.south - arch.deck.north;
    const most = px_ceil(arch.deck.base + arch.deck.rise);
    const first_row = tile_of(at.point[1] + arch.deck.north - most);
    for (first_row..first_row + tile_of(rows + most) + 2) |y| {
        for (tile_of(at.west)..tile_of(at.east) + 1) |x| {
            const middle = [2]i32{ @intCast(x * tile + tile / 2), @intCast(y * tile + tile / 2) };
            if (middle[0] < at.west or middle[0] > at.east) continue;
            const in: f32 = @floatFromInt(@min(middle[0] - at.west, at.east - middle[0]));
            const south = middle[1] - at.point[1] + px_ceil(arch.deck.high(in));
            const carries = south >= arch.deck.north and south < arch.deck.south;
            try let_walk(gpa, land, out, x, y, carries);
        }
    }
    for (arch.roots) |root| {
        land.solid[@intCast(box.y + @as(i32, root[1]))][@intCast(box.x + @as(i32, root[0]))] = true;
    }
}

// how far he may stand over the water beside a plank: his box is wider than his feet
const beside = 4;

fn walk_planks(
    gpa: std.mem.Allocator,
    land: cliff.Land,
    out: Out,
    box: Box,
    runs: []const span.Run,
) !void {
    for (0..box.h) |y| for (0..box.w) |x| {
        if (land.source.kind[box.y + y][box.x + x] != .bridge) continue;
        const carries = for ([_][2]i32{
            .{ beside, beside },            .{ tile - 1 - beside, beside },
            .{ beside, tile - 1 - beside }, .{ tile - 1 - beside, tile - 1 - beside },
        }) |corner| {
            const at = [2]i32{
                @as(i32, @intCast(x * tile)) + corner[0], @as(i32, @intCast(y * tile)) + corner[1],
            };
            if (!has_boards(runs, at)) break false;
        } else true;
        try let_walk(gpa, land, out, box.x + x, box.y + y, carries);
    };
}

fn has_boards(runs: []const span.Run, at: [2]i32) bool {
    for (runs) |run| {
        const left, const top, const right, const bottom = run.boards();
        if (at[0] >= left and at[0] < right and at[1] >= top and at[1] < bottom) return true;
    }
    return false;
}

fn sprite(at: land_pack.Piece, x: i32, y: i32, mirrored: bool) layout.Sprite {
    var out = land_pack.sprite(at, @floatFromInt(x), @floatFromInt(y));
    var bits: layout.Cell = @bitCast(out.cell);
    bits.flip = mirrored;
    out.cell = @bitCast(bits);
    return out;
}

fn let_walk(
    gpa: std.mem.Allocator,
    land: cliff.Land,
    out: Out,
    x: usize,
    y: usize,
    carries: bool,
) !void {
    land.solid[y][x] = !carries;
    if (carries and land.source.kind[y][x] == .river)
        try out.open.append(gpa, .{ @intCast(x), @intCast(y) });
}

fn px_ceil(value: f32) i32 {
    return @intFromFloat(@ceil(value));
}

fn tile_of(at: i32) usize {
    return @intCast(@divFloor(at, tile));
}

const testing = std.testing;

// the map round each bridge: ~ river, # its tiles
const Around = struct { x: usize, y: usize, rows: []const []const u8 };
const around = [_]Around{
    .{ .x = 538, .y = 104, .rows = &.{
        "..~~~~~~~~~~~~..",
        "..############..",
        "..############..",
        "..############..",
        "..~~~~~~~~~~~...",
        ".~~~~~~~~~~~~...",
        ".~~~~~~~~~~~~...",
        "~~~~~~~~~~~~~...",
        "~~~~~~~~~~~~....",
        "~~~~~~~~~~~~....",
    } },
    .{ .x = 461, .y = 146, .rows = &.{
        ".~~~~~~~~~~~~.",
        ".############.",
        ".############.",
        ".############.",
        ".~~~~~~~~~~~~.",
        "~~~~~~~~~~~~..",
        "~~~~~~~~~~~~..",
    } },
    .{ .x = 330, .y = 230, .rows = &.{
        "....~~~~~~~~~~~~~~~~~~~~~.",
        "....####################..",
        "...##################.....",
        "..#################.......",
        ".~~~~~~~~~~~~~~...........",
        "~~~~~~~~~~~~~~............",
        "~~~~~~~~~~~~~~............",
    } },
    .{ .x = 131, .y = 369, .rows = &.{
        "....~~~~",
        "...##~~~",
        ".~###~~~",
        "~~####~~",
        "~~~###~~",
        "~~~###~~",
        "~~~####~",
        "~~~~###~",
        "~~~~####",
        "~~~~~###",
        "~~~~~###",
        "~~~~~#..",
        "~~~.....",
        "~.......",
    } },
    .{ .x = 628, .y = 600, .rows = &.{
        "..~~~~~~~~...",
        "..########...",
        "..########...",
        "..########...",
        "..########...",
        "..########...",
        "..~~~~~~~~...",
        "..~~~~~~~~...",
        "...~~~~~~....",
        "...~~~~~~....",
        "...~~~~~~....",
        "...~~~~~~....",
    } },
    .{ .x = 388, .y = 609, .rows = &.{
        "..~~~~~~~~...",
        "..########...",
        "..########...",
        "..########...",
        "..########...",
        "..########...",
        "..~~~~~~~~...",
        "~~~~~~~~~~...",
        "~~~~~~~~~....",
        "~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~",
        "~~~~~~~~~~~~~",
    } },
};

fn rivers(source: *Source) void {
    source.* = .{ .kind = @splat(@splat(.grass)), .high = @splat(@splat(0)) };
    for (around) |part| for (part.rows, part.y..) |row, y| for (row, part.x..) |letter, x| {
        source.kind[y][x] = switch (letter) {
            '~' => .river,
            '#' => .bridge,
            else => .grass,
        };
    };
}

const Laid = struct {
    source: Source,
    cells: @import("../lay.zig").Cells,
    shown: @import("../lay.zig").Shown,
    solid: cliff.Solid,
    crossed: [world_grid.h][world_grid.w]bool,

    flats: std.ArrayList(layout.Sprite) = .empty,
    standing: std.ArrayList(layout.Sprite) = .empty,
    open: std.ArrayList([2]u16) = .empty,

    fn build_all(laid: *Laid, arena: std.mem.Allocator) !void {
        laid.solid = @splat(@splat(false));
        laid.shown = laid.source.high;
        laid.flats = .empty;
        laid.standing = .empty;
        laid.open = .empty;
        var thirds = try @import("../lay.zig").grounds(
            arena,
            &laid.source,
            &laid.shown,
            &laid.cells,
        );
        try build(arena, .{
            .source = &laid.source,
            .cells = &laid.cells,
            .shown = &laid.shown,
            .solid = &laid.solid,
            .thirds = &thirds,
        }, .{ .flats = &laid.flats, .standing = &laid.standing, .open = &laid.open });
    }
};

test "every bridge is walked from bank to bank, never beside its boards" {
    var state: std.heap.ArenaAllocator = .init(testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const laid = try arena.create(Laid);
    rivers(&laid.source);
    try laid.build_all(arena);

    // what holds him: the boards alone, and the tiles of the way over the river
    laid.crossed = @splat(@splat(true));
    for (&laid.source.kind, &laid.solid, &laid.crossed) |kinds, solid, *crossed| {
        for (kinds, solid, crossed) |kind, is_solid, *no| no.* = is_solid or kind != .bridge;
    }
    for (laid.open.items) |at| laid.crossed[at[1]][at[0]] = false;
    for (all) |one| {
        const box = one.box;
        const along_x = box.w > box.h;
        var ways: std.ArrayList([2]usize) = .empty;
        for (0..if (along_x) box.h else box.w) |i| {
            const at: [2]usize = if (along_x) .{ box.x + 1, box.y + i } else .{ box.x + i, box.y };
            if (!laid.crossed[at[1]][at[0]]) try ways.append(arena, at);
        }
        try testing.expect(ways.items.len > 0);
        var arrived = false;
        while (ways.pop()) |at| {
            if (laid.crossed[at[1]][at[0]]) continue;
            laid.crossed[at[1]][at[0]] = true;
            // the last tiles of an aslant bank are dry
            const end = if (along_x) box.x + box.w - 5 else box.y + box.h - 1;
            if (at[@intFromBool(!along_x)] >= end) arrived = true;
            try ways.appendSlice(arena, &.{
                .{ at[0] + 1, at[1] }, .{ at[0] - 1, at[1] },
                .{ at[0], at[1] + 1 }, .{ at[0], at[1] - 1 },
            });
        }
        try testing.expect(arrived);
    }
    // the moon bridge's crown stands so high that its south row lies under it
    try testing.expect(laid.solid[107][546] and !laid.solid[104][546]);
    // the giant's roots reach over its bank
    try testing.expect(laid.solid[150][474] and laid.solid[145][475] and !laid.solid[146][475]);
}

test "a plank carries him only where at most 4 px of a tile lie open" {
    const run = [_]span.Run{.{ .x0 = 0, .x1 = 32, .y0 = 10, .y1 = 34 }};
    // his boards: rows 4 to 28 of two tiles
    try testing.expect(has_boards(&run, .{ 4, beside }) and has_boards(&run, .{ 4, 27 }));
    try testing.expect(!has_boards(&run, .{ 4, 3 }) and !has_boards(&run, .{ 4, 28 }));
    // every run of the land lies so
    for (all) |one| switch (one.kind) {
        .arch => {},
        .planks => |runs| for (runs) |each| {
            const left, const top, _, _ = each.boards();
            const is_along = each.y1 - each.y0 == 24;
            try testing.expectEqual(beside, @mod(if (is_along) top else left, tile));
        },
    };
}

test "a bridge the table does not name stops the build, one the map lacks, another river" {
    var state: std.heap.ArenaAllocator = .init(testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const laid = try arena.create(Laid);
    rivers(&laid.source);
    laid.source.kind[50][50] = .bridge;
    try testing.expectError(error.UnknownBridge, laid.build_all(arena));
    rivers(&laid.source);
    for (laid.source.kind[105..108]) |*row| @memset(row[540..552], .river);
    try testing.expectError(error.NoSuchBridge, laid.build_all(arena));
    // a tile of new bank under the moon bridge's image
    rivers(&laid.source);
    laid.source.kind[111][546] = .grass;
    try testing.expectError(error.OtherRiver, laid.build_all(arena));
}

test "a bridge's image lies on its river, under its boards, and moves" {
    var state: std.heap.ArenaAllocator = .init(testing.allocator);
    defer state.deinit();
    const arena = state.allocator();
    const laid = try arena.create(Laid);
    rivers(&laid.source);
    try laid.build_all(arena);
    const first = laid.flats.items[0];
    try testing.expectEqual(all[0].water.x * tile, first.x);
    try testing.expectEqual(all[0].water.y * tile, first.y);
    const bits: layout.Cell = @bitCast(first.cell);
    try testing.expect(bits.frames_minus1 > 0 and !bits.axis_y);
    const size: layout.Size = @bitCast(first.size);
    try testing.expect(size.flat and size.w == all[0].water.wide());
}

test "the red bow fits the moon bridge's river, the same bank on both sides, no wider one" {
    const box = all[0].box;
    const at = comptime span.bow.stand(box).?;
    try testing.expectEqual((2 * box.x + box.w) * tile, at.west + at.east);
    try testing.expect(at.west + tile <= box.x * tile + tile / 2);
    try testing.expectEqual(null, comptime span.bow.stand(.{ .x = 0, .y = 0, .w = 20, .h = 3 }));
}
