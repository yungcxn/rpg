//! what a bridge does to the river: its image and shade, one picture baked by the build

const std = @import("std");
const cliff = @import("../cliff.zig");
const land_pack = @import("../../art/land/pack.zig");
const cell = @import("engine:sheet/cell.zig");
const layout = @import("engine:shader/layout.zig");

const tile = layout.tile_px;
const all = land_pack.span.all;

// a slow river: once round in two seconds
const frame_ticks = 30;

pub const Error = error{OtherRiver} || std.mem.Allocator.Error;

/// before the bridge's own pieces: they lie over it
pub fn lay(
    gpa: std.mem.Allocator,
    land: cliff.Land,
    flats: *std.ArrayList(layout.Sprite),
    comptime which: usize,
) Error!void {
    const water = all[which].water;
    try check(land, all[which].box, water);
    const at = land_pack.of_water(which);
    const corner = [2]f32{ @floatFromInt(water.x * tile), @floatFromInt(water.y * tile) };
    var picture = land_pack.sprite(at, corner[0], corner[1]);
    var bits: layout.Cell = @bitCast(picture.cell);
    const frames = comptime all[which].frames();
    if (frames > 1) {
        bits.frames_minus1 = frames - 1;
        bits.ticks = frame_ticks;
    }
    picture.cell = @bitCast(bits);
    try flats.append(gpa, cell.flat(cell.feet_x(picture, layout.shade_drawn)));
}

// the picture is cut along the bank as the table says it: said wrong, water would lie on grass
fn check(land: cliff.Land, box: land_pack.span.Box, water: land_pack.span.Water) Error!void {
    const found = for (0..water.high()) |y| {
        const differs = for (0..water.wide()) |x| {
            if (held(land, water.x + x, water.y + y) != water.corners(x, y)) break x;
        } else continue;
        break [2]usize{ water.x + differs, water.y + y };
    } else return;
    std.debug.print("the river at {d},{d} is not the one art/land/span.zig has for the bridge " ++
        "at {d},{d}; the map says:\n", .{ found[0], found[1], box.x, box.y });
    for (0..water.high() + 1) |y| {
        std.debug.print("            \"", .{});
        for (0..water.wide() + 1) |x| {
            const wet = held(land, water.x + x, water.y + y) & 1 != 0;
            std.debug.print("{c}", .{@as(u8, if (wet) '#' else '.')});
        }
        std.debug.print("\",\n", .{});
    }
    return error.OtherRiver;
}

// the corners of a tile the river lies at: it lies over every other ground, so in its last cell
fn held(land: cliff.Land, x: usize, y: usize) u4 {
    for (1..16) |corners| {
        const drawn = cell.shimmering(
            land_pack.ground(.pool, @intCast(x), @intCast(y), @intCast(corners)),
        );
        for (land.cells[y][x]) |bits| if (bits == drawn) return @intCast(corners);
        for (land.thirds.items) |third| {
            if (third.at[0] == x and third.at[1] == y and third.cell == drawn) {
                return @intCast(corners);
            }
        }
    }
    return 0;
}
