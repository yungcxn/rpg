//! the pipes in the gunslinger's coat: where each pose wears them lit, a row of two at a time

// written by agent/workfiles/art/mobs/fights/gunslinger/ground.py
const std = @import("std");
const mob_pack = @import("../../../art/mob/pack.zig");
const posed = @import("../posed.zig");

const Pose = posed.PoseOf(.gunslinger);
const LooseFrame = posed.LooseOf(.gunslinger);
const poses = std.enums.values(Pose).len;

pub const rows = 3;
/// both of a row, its first, its second
pub const Lit = enum { both, first, second };
/// the lit ones of a row, their corner px right and down of his feet
pub const Worn = struct { frame: LooseFrame, off: [2]i32 };
const Table = std.EnumArray(mob_pack.Facing, [poses][rows][std.enums.values(Lit).len]Worn);

pub fn of(facing: mob_pack.Facing, pose: Pose, row: usize, lit: Lit) Worn {
    return table.getPtrConst(facing)[@backingInt(pose)][row][@backingInt(lit)];
}

fn worn(pipe: usize, x: i32, y: i32) Worn {
    const first = @backingInt(LooseFrame.pipe1);
    return .{ .frame = @fromBackingInt(first + pipe - 1), .off = .{ x, y } };
}

const table: Table = .init(.{
    .right = .{
        .{
            .{ worn(18, 1, -26), worn(19, 1, -26), worn(20, 2, -26) },
            .{ worn(21, 0, -23), worn(20, 0, -23), worn(22, 2, -23) },
            .{ worn(20, 2, -20), worn(23, 2, -20), worn(23, 3, -20) },
        },
        .{
            .{ worn(18, 1, -27), worn(23, 1, -27), worn(22, 2, -27) },
            .{ worn(21, 0, -24), worn(20, 0, -24), worn(22, 2, -24) },
            .{ worn(18, 1, -21), worn(23, 1, -21), worn(22, 2, -21) },
        },
        .{
            .{ worn(24, -2, -24), worn(8, -2, -24), worn(6, 1, -24) },
            .{ worn(25, -3, -20), worn(26, -3, -20), worn(6, 1, -20) },
            .{ worn(27, -3, -16), worn(6, -3, -16), worn(6, 1, -16) },
        },
        .{
            .{ worn(24, -3, -24), worn(8, -3, -24), worn(6, 0, -24) },
            .{ worn(24, -3, -20), worn(8, -3, -20), worn(6, 0, -20) },
            .{ worn(24, -3, -16), worn(8, -3, -16), worn(6, 0, -16) },
        },
        .{
            .{ worn(24, -2, -24), worn(8, -2, -24), worn(6, 1, -24) },
            .{ worn(24, -2, -21), worn(8, -2, -21), worn(6, 1, -21) },
            .{ worn(27, -3, -18), worn(6, -3, -18), worn(6, 1, -18) },
        },
        .{
            .{ worn(28, -3, -24), worn(17, -3, -24), worn(29, 0, -23) },
            .{ worn(24, -3, -21), worn(8, -3, -21), worn(6, 0, -21) },
            .{ worn(24, -3, -18), worn(8, -3, -18), worn(6, 0, -18) },
        },
        .{
            .{ worn(30, -3, -26), worn(26, -3, -26), worn(5, 1, -26) },
            .{ worn(31, -4, -21), worn(5, -4, -21), worn(5, 1, -21) },
            .{ worn(31, -4, -16), worn(5, -4, -16), worn(5, 1, -16) },
        },
        .{
            .{ worn(32, -7, -26), worn(2, -7, -26), worn(5, -2, -26) },
            .{ worn(31, -6, -21), worn(5, -6, -21), worn(5, -1, -21) },
            .{ worn(31, -5, -16), worn(5, -5, -16), worn(5, 0, -16) },
        },
    },
    .down = .{
        .{
            .{ worn(1, -4, -24), worn(2, -4, -24), worn(3, 1, -24) },
            .{ worn(4, -4, -20), worn(5, -4, -20), worn(6, 1, -20) },
            .{ worn(7, -3, -16), worn(6, -3, -16), worn(8, 1, -16) },
        },
        .{
            .{ worn(1, -4, -25), worn(2, -4, -25), worn(3, 1, -25) },
            .{ worn(4, -4, -21), worn(5, -4, -21), worn(6, 1, -21) },
            .{ worn(9, -4, -17), worn(10, -4, -17), worn(8, 1, -17) },
        },
        .{
            .{ worn(1, -4, -24), worn(2, -4, -24), worn(3, 1, -24) },
            .{ worn(4, -4, -20), worn(5, -4, -20), worn(6, 1, -20) },
            .{ worn(4, -4, -16), worn(5, -4, -16), worn(6, 1, -16) },
        },
        .{
            .{ worn(1, -4, -24), worn(2, -4, -24), worn(3, 1, -24) },
            .{ worn(4, -4, -20), worn(5, -4, -20), worn(6, 1, -20) },
            .{ worn(4, -4, -16), worn(5, -4, -16), worn(6, 1, -16) },
        },
        .{
            .{ worn(1, -4, -24), worn(2, -4, -24), worn(3, 1, -24) },
            .{ worn(4, -4, -20), worn(5, -4, -20), worn(6, 1, -20) },
            .{ worn(4, -4, -16), worn(5, -4, -16), worn(6, 1, -16) },
        },
        .{
            .{ worn(1, -4, -24), worn(2, -4, -24), worn(3, 1, -24) },
            .{ worn(4, -4, -20), worn(5, -4, -20), worn(6, 1, -20) },
            .{ worn(4, -4, -16), worn(5, -4, -16), worn(6, 1, -16) },
        },
        .{
            .{ worn(11, -5, -26), worn(12, -5, -26), worn(13, 1, -26) },
            .{ worn(14, -5, -21), worn(15, -5, -21), worn(15, 1, -21) },
            .{ worn(14, -5, -16), worn(15, -5, -16), worn(15, 1, -16) },
        },
        .{
            .{ worn(16, -6, -25), worn(17, -6, -25), worn(13, 0, -25) },
            .{ worn(14, -5, -20), worn(15, -5, -20), worn(15, 1, -20) },
            .{ worn(14, -5, -15), worn(15, -5, -15), worn(15, 1, -15) },
        },
    },
    .up = .{
        .{
            .{ worn(33, -6, -26), worn(6, -6, -26), worn(6, 3, -26) },
            .{ worn(34, -6, -22), worn(35, -6, -22), worn(2, 2, -22) },
            .{ worn(36, -6, -18), worn(5, -6, -18), worn(5, 2, -18) },
        },
        .{
            .{ worn(33, -6, -27), worn(6, -6, -27), worn(6, 3, -27) },
            .{ worn(34, -6, -23), worn(35, -6, -23), worn(2, 2, -23) },
            .{ worn(36, -6, -19), worn(5, -6, -19), worn(5, 2, -19) },
        },
        .{
            .{ worn(33, -6, -26), worn(6, -6, -26), worn(6, 3, -26) },
            .{ worn(34, -6, -22), worn(35, -6, -22), worn(2, 2, -22) },
            .{ worn(36, -6, -18), worn(5, -6, -18), worn(5, 2, -18) },
        },
        .{
            .{ worn(33, -6, -26), worn(6, -6, -26), worn(6, 3, -26) },
            .{ worn(34, -6, -22), worn(35, -6, -22), worn(2, 2, -22) },
            .{ worn(36, -6, -18), worn(5, -6, -18), worn(5, 2, -18) },
        },
        .{
            .{ worn(37, -6, -26), worn(6, -6, -26), worn(3, 3, -26) },
            .{ worn(34, -6, -22), worn(35, -6, -22), worn(2, 2, -22) },
            .{ worn(36, -6, -18), worn(5, -6, -18), worn(5, 2, -18) },
        },
        .{
            .{ worn(37, -6, -26), worn(6, -6, -26), worn(3, 3, -26) },
            .{ worn(34, -6, -22), worn(35, -6, -22), worn(2, 2, -22) },
            .{ worn(36, -6, -18), worn(5, -6, -18), worn(5, 2, -18) },
        },
        .{
            .{ worn(33, -6, -26), worn(6, -6, -26), worn(6, 3, -26) },
            .{ worn(34, -6, -22), worn(35, -6, -22), worn(2, 2, -22) },
            .{ worn(36, -6, -18), worn(5, -6, -18), worn(5, 2, -18) },
        },
        .{
            .{ worn(38, -6, -25), worn(5, -6, -25), worn(39, 5, -25) },
            .{ worn(40, -6, -21), worn(5, -6, -21), worn(41, 5, -20) },
            .{ worn(36, -6, -17), worn(5, -6, -17), worn(5, 2, -17) },
        },
    },
});
