//! a strip of animation frames on the sheet, per facing

const std = @import("std");
const engine = @import("engine");

const Cell = engine.Renderer.Cell;

pub const Dir = enum(u2) { down, up, right, left };

pub const Strip = struct {
    tx: u8,
    ty: u8,
    frames: u8,
    flip: bool = false,
    w: u8 = 1,
    h: u8 = 2,
    glow: bool = false,
};
pub const Strips = std.enums.EnumArray(Dir, Strip);
pub const Arc = enum { swing, back, chop, thrust, sweep, stab };

pub const Look = struct {
    idle: Strips,
    move: Strips,
    run: Strips,
    roll: Strips,
    swing: Strips,
    hurt: Strips,
    hurt_flash: Strips,
    steps: [2]u8,
};

pub fn strip_cell(s: Strip, frame: u32) u32 {
    const f: u8 = @intCast(frame % s.frames);
    return @bitCast(Cell{ .tx = s.tx + f * s.w, .ty = s.ty, .flip = s.flip, .glow = s.glow });
}
