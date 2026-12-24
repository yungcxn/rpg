//! what hangs on a cliff: roots from its lip, ledges on its face, scree at its foot, by hash

const cliff = @import("../cliff.zig");
const world_grid = @import("../../world/grid.zig");
const land_pack = @import("../../art/land/pack.zig");
const cell = @import("engine:sheet/cell.zig");
const shader_hash = @import("engine:shader/hash.zig");

const Part = land_pack.rock.Part;

/// how high the plain wall is whose lip lies on a tile, 0 none
pub const Walls = [world_grid.h][world_grid.w]u8;

// one at most in so many columns, so many in a hundred of those get it
const root_columns = 4;
const root_percent = 85;
const ledge_columns = 6;
const ledge_percent = 75;
const scree_columns = 6;
const scree_percent = 75;
// a hash of its own for each
const Seed = enum(u32) { root = 0x1000_0000, ledge = 0x2000_0000, scree = 0x3000_0000 };

pub fn hang(land: cliff.Land, walls: *const Walls) void {
    for (walls, 0..) |*row, y| for (row, 0..) |high, x| {
        if (high > 0) root(land, x, y, high);
    };
    for (walls, 0..) |*row, y| for (row[0 .. row.len - 1], row[1..], 0..) |high, beside, x| {
        if (high == 0 or beside != high) continue;
        // on a low wall a root reaches the foot
        if (high <= Part.root_long.piece().h) continue;
        ledge(land, x, y, high);
        scree(land, x, y + high - 1);
    };
}

// hangs from a straight lip: the wavy one lets the ground through, its cell holds no third
fn root(land: cliff.Land, x: usize, lip: usize, high: u8) void {
    const roll = rolled(.root, x, lip, root_columns, root_columns, root_percent) orelse return;
    const part: Part = if (high > 2 and roll & 1 != 0) .root_long else .root_short;
    const rows = part.piece().h;
    for (0..rows) |k| {
        const y = lip + k;
        const lift: u5 = @intCast(high - 1 - k);
        const below: Part = if (k + 1 == high) .foot else .face;
        const wall: Part = if (k == 0) .lip else below;
        const at = .{ @as(u32, @intCast(x)), @as(u32, @intCast(y)) };
        land.cells[y][x] = .{
            land_pack.rock_tile(.{ .part = wall }, at[0], at[1], lift),
            // a drawn root is as high over its own last row as it hangs
            land_pack.rock_tile(
                .{ .part = part, .mirrored = roll & 2 != 0 },
                0,
                @intCast(k),
                @intCast(high - rows),
            ),
        };
    }
}

fn ledge(land: cliff.Land, x: usize, lip: usize, high: u8) void {
    const roll = rolled(.ledge, x, lip, ledge_columns, ledge_columns - 1, ledge_percent) orelse
        return;
    const row = 1 + roll % (high - 2);
    lay_two(land, .ledge, x, lip + row, @intCast(high - 1 - row), roll & 0x100 != 0);
}

// lies on the foot, a straight one: the wavy one lets the ground through
fn scree(land: cliff.Land, x: usize, y: usize) void {
    const roll = rolled(.scree, x, y, scree_columns, scree_columns - 1, scree_percent) orelse
        return;
    const cells = land.cells[y][x..][0..2];
    for (cells, 0..) |*both, i| {
        both.* = .{
            land_pack.rock_tile(.{ .part = .foot }, @intCast(x + i), @intCast(y), 0),
            cell.empty,
        };
    }
    lay_two(land, .scree, x, y, 0, roll & 1 != 0);
}

fn lay_two(land: cliff.Land, part: Part, x: usize, y: usize, lift: u5, mirrored: bool) void {
    const cells = land.cells[y][x..][0..2];
    for (cells) |both| if (both[1] != cell.empty) return;
    for (cells, 0..) |*both, i| {
        both[1] = land_pack.rock_tile(
            .{ .part = part, .mirrored = mirrored },
            @intCast(i),
            0,
            lift,
        );
    }
}

/// null: nothing in this column. of every `columns` one of the first `slots` may have it
fn rolled(seed: Seed, x: usize, y: usize, columns: u32, slots: u32, percent: u32) ?u32 {
    const group: u32 = @intCast(x / columns);
    // rims near each other in a column are one cliff's, the next cliff rolls anew
    const band: u32 = @intCast(y / 32);
    const roll = shader_hash.scramble(@backingInt(seed) ^ group ^ band << 12);
    if (x % columns != (roll >> 8) % slots) return null;
    if ((roll >> 16) * 100 >> 16 >= percent) return null;
    return roll;
}
