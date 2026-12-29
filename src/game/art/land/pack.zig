//! the land page (the sheet's second page): where the build puts what it makes of the drawn pieces

// assets/land.png is the page's top left; each paint, each ground's run of tiles and each tree gets
// a place beside and under it here, at comptime: tool/derive/land.zig draws them there, the game
// asks by what it wants: of(land_drawn.land.root_red_far), of(Tree.kinds.oak), or a ground's tile
// by its map place and the corners it holds: ground(.road, x, y, 3)
const std = @import("std");
const layout = @import("engine:shader/layout.zig");
const cell = @import("engine:sheet/cell.zig");
pub const Piece = @import("Piece.zig");
pub const Tree = @import("Tree.zig");
pub const grounds = @import("grounds.zig");
pub const rock = @import("rock.zig");
pub const brow = @import("brow.zig");
pub const way = @import("way.zig");
pub const fall = @import("fall.zig");
pub const span = @import("span.zig");
const land_drawn = @import("drawn.zig");

/// tiles across the sheet
const wide = 256;
// a sprite holds its feet up to 32 px under its bottom row
const feet_reach = -std.math.minInt(@FieldType(layout.Size, "feet_up"));

/// what the build makes; a paint without swaps is a piece that hangs too high over its feet for
/// its own tiles
pub const Made = union(enum) {
    paint: Piece.Paint,
    ground: grounds.Ground,
    tree: Tree,
    // the river under the bridge of that place in span.all: its image and shade, its frames
    // side by side
    water: usize,
};
pub const Placed = struct { name: []const u8, made: Made, at: Piece };
pub const Drawn = struct { name: []const u8, at: Piece };

/// every piece of assets/land.png
pub const drawn: []const Drawn = blk: {
    @setEvalBranchQuota(100_000);
    var out: []const Drawn = &.{};
    for (std.meta.declarations(land_drawn)) |set| {
        const Set = @field(land_drawn, set);
        for (std.meta.declarations(Set)) |name| {
            const of_set = @field(Set, name);
            if (@TypeOf(of_set) == Piece) out = out ++ .{Drawn{ .name = name, .at = of_set }};
        }
    }
    break :blk out;
};

/// the tiles of assets/land.png that hold them
pub const drawn_size: [2]u16 = blk: {
    @setEvalBranchQuota(100_000);
    var size: [2]u16 = .{ 0, 0 };
    for (drawn) |piece| {
        size[0] = @max(size[0], @as(u16, piece.at.tx) + piece.at.w);
        size[1] = @max(size[1], @as(u16, piece.at.ty) + piece.at.h);
    }
    break :blk size;
};

comptime {
    const strokes = land_drawn.water.strokes;
    const at = [2]u32{ strokes.tx, @as(u32, layout.second_page_row) + strokes.ty };
    if (!std.meta.eql(at, layout.strokes_at)) {
        @compileError("the page was packed anew: layout.strokes_at is " ++
            std.fmt.comptimePrint("{d}, second_page_row + {d}", .{ strokes.tx, strokes.ty }));
    }
    if (!std.meta.eql([2]u32{ strokes.w, strokes.h }, layout.strokes_tiles)) {
        @compileError("the water's strokes have another size than layout.strokes_tiles");
    }
}

const packed_page = blk: {
    @setEvalBranchQuota(10_000_000);
    break :blk placed_all(listed());
};
pub const placed: []const Placed = &packed_page.all;
/// the page's height in tiles
pub const rows: u16 = packed_page.rows;

fn listed() []const Placed {
    var out: []const Placed = &.{};
    for (std.meta.declarations(land_drawn)) |set| {
        const Set = @field(land_drawn, set);
        for (std.meta.declarations(Set)) |name| {
            const of_set = @field(Set, name);
            const is_piece = @TypeOf(of_set) == Piece;
            if (is_piece and grown(of_set).h == of_set.h) continue;
            const paint: Piece.Paint =
                if (is_piece) .{ .of = of_set, .swaps = &.{} } else of_set;
            const at = grown(paint.of);
            out = out ++ .{Placed{ .name = name, .made = .{ .paint = paint }, .at = at }};
        }
    }
    for (rock.paints ++ brow.paints ++ way.paints ++ fall.paints) |paint| {
        out = out ++ .{Placed{ .name = "cliff", .made = .{ .paint = paint }, .at = paint.of }};
    }
    for (std.enums.values(grounds.Ground)) |of_ground| {
        const w = grounds.looks.get(of_ground).tiles();
        out = out ++ .{Placed{
            .name = @tagName(of_ground),
            .made = .{ .ground = of_ground },
            .at = .{ .tx = 0, .ty = 0, .w = w, .h = 1, .flat = true },
        }};
    }
    for (std.meta.declarations(Tree.kinds)) |name| {
        const tree: Tree = @field(Tree.kinds, name);
        const w, const h = tree.size();
        const high = tiles(h);
        out = out ++ .{Placed{ .name = name, .made = .{ .tree = tree }, .at = .{
            .tx = 0,
            .ty = 0,
            .w = tiles(w),
            .h = high,
            .stands = high * layout.tile_px - 1,
        } }};
    }
    for (span.all, 0..) |one, i| {
        out = out ++ .{Placed{ .name = "water", .made = .{ .water = i }, .at = .{
            .tx = 0,
            .ty = 0,
            .w = one.frames() * one.water.wide(),
            .h = one.water.high(),
            .flat = true,
        } }};
    }
    return out;
}

fn tiles(px: u8) u8 {
    return std.math.divCeil(u8, px, layout.tile_px) catch unreachable;
}

// the piece with as many rows under it as a sprite needs to reach its feet
fn grown(piece: Piece) Piece {
    var out = piece;
    if (piece.stands) |row| out.h = @max(out.h, tiles((row + 1) -| feet_reach));
    return out;
}

const Room = struct { x: u16, y: u16, w: u16, h: u16 };

// the tallest first, then the widest, each into the lowest free room it fits: the columns beside
// the drawing, what is left under a piece already placed, or a new shelf under all
fn placed_all(comptime list: []const Placed) struct { all: [list.len]Placed, rows: u16 } {
    var all = list[0..list.len].*;
    var order: [list.len]u32 = undefined;
    for (&order, list, 0..) |*key, one, i| {
        key.* = (255 - @as(u32, one.at.h)) << 24 | (255 - @as(u32, one.at.w)) << 16 | i;
    }
    std.mem.sort(u32, &order, {}, std.sort.asc(u32));

    const beside = drawn_size[0];
    var rows_used = drawn_size[1];
    var rooms: [2 * list.len + 1]Room = undefined;
    rooms[0] = .{ .x = beside, .y = 0, .w = wide - beside, .h = rows_used };
    var count: usize = 1;
    for (order) |key| {
        const at = &all[key & 0xffff].at;
        var best: ?usize = null;
        for (rooms[0..count], 0..) |room, i| {
            if (room.w < at.w or room.h < at.h) continue;
            if (best == null or room.h < rooms[best.?].h) best = i;
        }
        if (best == null) {
            rooms[count] = .{ .x = 0, .y = rows_used, .w = wide, .h = at.h };
            rows_used += at.h;
            if (rows_used > std.math.maxInt(u8)) @compileError("the land page is full");
            best = count;
            count += 1;
        }
        const room = &rooms[best.?];
        at.tx = room.x;
        at.ty = room.y;
        if (room.h > at.h) {
            rooms[count] = .{ .x = room.x, .y = room.y + at.h, .w = at.w, .h = room.h - at.h };
            count += 1;
        }
        room.x += at.w;
        room.w -= at.w;
    }
    return .{ .all = all, .rows = rows_used };
}

/// where on the page a drawn piece, a paint of one or a tree lies
pub fn of(comptime what: anytype) Piece {
    return comptime found: {
        const wanted: Made = switch (@TypeOf(what)) {
            Piece => if (grown(what).h == what.h)
                break :found what
            else
                .{ .paint = .{ .of = what, .swaps = &.{} } },
            Piece.Paint => if (what.is_plain()) break :found of(what.of) else .{ .paint = what },
            Tree => .{ .tree = what },
            else => |T| @compileError("not on the land page: " ++ @typeName(T)),
        };
        @setEvalBranchQuota(1_000_000);
        for (placed) |*one| {
            if (may_be(&one.made, &wanted) and std.meta.eql(one.made, wanted)) break :found one.at;
        }
        @compileError("the build does not make this: add it to drawn.zig or Tree.kinds");
    };
}

// a whole compare of each made one with each wanted took 4 s of every compile
fn may_be(made: *const Made, wanted: *const Made) bool {
    if (std.meta.activeTag(made.*) != std.meta.activeTag(wanted.*)) return false;
    if (made.* != .paint) return true;
    return made.paint.of.tx == wanted.paint.of.tx and made.paint.of.ty == wanted.paint.of.ty;
}

/// the first picture of a bridge's river
pub fn of_water(comptime which: usize) Piece {
    return comptime found: {
        @setEvalBranchQuota(100_000);
        for (placed) |one| {
            if (!std.meta.eql(one.made, .{ .water = which })) continue;
            var first = one.at;
            first.w = span.all[which].water.wide();
            break :found first;
        }
        unreachable;
    };
}

/// the map cell of the tile x, y tiles into a piece
pub fn tile(at: Piece, x: u8, y: u8) u32 {
    std.debug.assert(x < at.w and y < at.h);
    return cell.second_page_tile(cell.at(at.tx + x, at.ty + y));
}

/// a whole piece as a world sprite with its top left at x, y, its feet where it stands
pub fn sprite(at: Piece, x: f32, y: f32) layout.Sprite {
    const whole = cell.second_page(cell.sprite(x, y, cell.at(at.tx, at.ty), at.w, at.h));
    const feet_row = at.stands orelse return whole;
    const h: i32 = at.h * @as(i32, layout.tile_px);
    return cell.feet_up(whole, @intCast(h - 1 - feet_row));
}

/// a still map cell as a flat sprite with its top left at x, y
pub fn tile_sprite(bits: u32, x: f32, y: f32) layout.Sprite {
    var of_cell: layout.Cell = @bitCast(bits);
    of_cell.tint = 0;
    of_cell.ticks = 0;
    return cell.flat(cell.second_page(cell.sprite(x, y, @bitCast(of_cell), 1, 1)));
}

const runs: std.EnumArray(grounds.Ground, [2]u8) = blk: {
    @setEvalBranchQuota(100_000);
    var out: std.EnumArray(grounds.Ground, [2]u8) = .initUndefined();
    for (placed) |one| switch (one.made) {
        .ground => |of_ground| out.set(of_ground, .{ one.at.tx, one.at.ty }),
        .paint, .tree, .water => {},
    };
    break :blk out;
};

/// the map cell of a ground at map tile x, y, by the corners it holds there (`grounds.edges`)
pub fn ground(of_ground: grounds.Ground, x: u32, y: u32, corners: u4) u32 {
    const at = grounds.run_tile(of_ground, x, y, corners) orelse return cell.empty;
    const tx, const ty = runs.get(of_ground);
    return cell.second_page_tile(cell.at(tx + at, ty));
}

/// the ground a map cell is a tile of, an edge or a whole one; null: it is something else
pub fn ground_of(bits: u32) ?grounds.Ground {
    const own: layout.Cell = @bitCast(bits);
    if (own.tint == 0) return null;
    for (std.enums.values(grounds.Ground)) |of_ground| {
        const tx, const ty = runs.get(of_ground);
        const into = std.math.sub(u8, own.tx, tx) catch continue;
        if (own.ty == ty and into < grounds.looks.get(of_ground).tiles()) return of_ground;
    }
    return null;
}

const Ends = std.EnumArray(grounds.High, [2]Piece);

const rock_at = blk: {
    @setEvalBranchQuota(100_000_000);
    var out: std.EnumArray(rock.Part, std.EnumArray(rock.Hatch, Ends)) = undefined;
    for (std.enums.values(rock.Part)) |part| for (std.enums.values(rock.Hatch)) |hatch| {
        for (std.enums.values(grounds.High)) |high| for ([_]bool{ false, true }, 0..) |turn, i| {
            const look: rock.Look = .{
                .part = part,
                .hatch = hatch,
                .mirrored = turn,
                .high = high,
            };
            out.getPtr(part).getPtr(hatch).getPtr(high)[i] = of(rock.paint(look));
        };
    };
    break :blk out;
};

/// the map cell x, y tiles into a part of a cliff, `lift` tiles over its foot
pub fn rock_tile(look: rock.Look, x: u32, y: u32, lift: u5) u32 {
    const at = rock_at.get(look.part).get(look.hatch).get(look.high)[@intFromBool(look.mirrored)];
    return cell.lifted(tile(at, @intCast(x % at.w), @intCast(y % at.h)), lift);
}

const rim_at = blk: {
    @setEvalBranchQuota(100_000_000);
    var out: std.EnumArray(brow.Part, Ends) = undefined;
    for (std.enums.values(brow.Part)) |part| for (std.enums.values(grounds.High)) |high| {
        for ([_]bool{ false, true }, 0..) |mirrored, i| {
            const look: brow.Look = .{ .part = part, .high = high, .mirrored = mirrored };
            out.getPtr(part).getPtr(high)[i] = of(brow.paint(look));
        }
    };
    break :blk out;
};

/// the map cell of a part of high land's back edge
pub fn brow_tile(look: brow.Look) u32 {
    return tile(rim_at.get(look.part).get(look.high)[@intFromBool(look.mirrored)], 0, 0);
}

const way_at = blk: {
    @setEvalBranchQuota(100_000_000);
    var out: std.EnumArray(way.Part, std.EnumArray(grounds.High, Piece)) = undefined;
    for (std.enums.values(way.Part)) |part| for (std.enums.values(grounds.High)) |high| {
        out.getPtr(part).set(high, of(way.paint(.{ .part = part, .high = high })));
    };
    break :blk out;
};

/// the map cell x, y tiles into a part of a road up, `lift` tiles over the step's foot
pub fn way_tile(look: way.Look, x: u32, y: u32, lift: u5) u32 {
    const at = way_at.get(look.part).get(look.high);
    return cell.lifted(tile(at, @intCast(x % at.w), @intCast(y % at.h)), lift);
}

const fall_at = blk: {
    @setEvalBranchQuota(100_000_000);
    var out: std.EnumArray(fall.Part, [2]Piece) = undefined;
    for (std.enums.values(fall.Part)) |part| for ([_]bool{ false, true }, 0..) |mirrored, i| {
        out.getPtr(part)[i] = of(fall.paint(.{ .part = part, .mirrored = mirrored }));
    };
    break :blk out;
};

/// the map cell x, y tiles into a still part of a waterfall, `lift` tiles over its foot
pub fn fall_tile(look: fall.Look, x: u32, y: u32, lift: u5) u32 {
    std.debug.assert(!look.part.moves());
    const at = fall_at.get(look.part)[@intFromBool(look.mirrored)];
    return cell.lifted(tile(at, @intCast(x % at.w), @intCast(y % at.h)), lift);
}

/// the map cell of a moving part's column, `ahead` frames further than its place in the map is
pub fn fall_water(look: fall.Look, x: u32, ahead: u2) u32 {
    std.debug.assert(look.part.moves());
    const at = fall_at.get(look.part)[@intFromBool(look.mirrored)];
    const column = at.tx + @as(u8, @intCast(x % at.w));
    const moving = cell.anim(column, at.ty, fall.frames, fall.ticks, true);
    return cell.ahead(cell.second_page_tile(moving), ahead);
}

/// the ramp up to a felled giant, in the colours of the ground it stands on
pub const ramps: std.EnumArray(grounds.High, Piece) = blk: {
    var out: std.EnumArray(grounds.High, Piece) = undefined;
    for (std.enums.values(grounds.High)) |high| out.set(high, of(way.ramp(high)));
    break :blk out;
};
