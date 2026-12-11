//! sheet cells of the survey tripod: walk, plant, kick, head and the beam chunks

const std = @import("std");
const engine = @import("engine");
const cell_file = @import("engine").cell;
const strip_file = @import("engine").strip;
const chunk = @import("../base/chunk.zig");

const cell = cell_file.cell;
const glowing = cell_file.glowing;
const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;
const Cell = engine.frame.Cell;

pub const w = 3;
pub const feet_up = 4;
pub const walk = one(60, 3, 3);
pub const plant = one(82, 3, 1);
pub const kick = Strips.init(.{
    .down = one(85, 3, 2),
    .up = one(91, 3, 2),
    .right = one(97, 3, 2),
    .left = one(66, 7, 2),
});
pub const topple = one(73, 6, 2);
pub const death = one(79, 6, 3);
pub const fold = one(97, 6, 1);
pub const head = strips(.{ .{ 88, 6 }, .{ 48, 7 }, .{ 57, 7 } }, 3, w);
pub const Kick = enum(u8) { lift, stab };
pub const Head = enum(u8) { idle, droop, hurt };

fn one(tx: u8, ty: u8, frames: u8) Strip {
    return .{ .tx = tx, .ty = ty, .frames = frames, .w = w, .h = 3 };
}

pub fn strips(at: [3][2]u8, frames: u8, width: u8) Strips {
    var out: Strips = undefined;
    for (std.enums.values(Dir)) |d| {
        const a = at[@min(@backingInt(d), 2)];
        var s = one(a[0], a[1], frames);
        s.w = width;
        s.flip = d == .left;
        out.set(d, s);
    }
    return out;
}

pub fn chunk_cell(c: usize, r: u32, steep: bool, flip: bool) u32 {
    const at = cell(@intCast(chunk.tx + r), @intCast(chunk.ty + 2 * c + @intFromBool(steep)));
    var out: Cell = @bitCast(glowing(at));
    out.flip = flip;
    return @bitCast(out);
}
