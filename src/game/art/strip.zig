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
// one held frame of a timed strip: a change whose frames last unevenly or come back
pub const Beat = struct { frame: u8, ticks: u8 };
pub const Arc = enum { swing, back, chop, thrust, sweep, stab, back_cut, turn, long_lunge };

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

pub fn ticks_of(beats: []const Beat) u32 {
    var n: u32 = 0;
    for (beats) |b| n += b.ticks;
    return n;
}

// the beat that holds at a tick of the change (the last one past its end)
pub fn beat_at(beats: []const Beat, tick: u32) usize {
    var end: u32 = 0;
    for (beats, 0..) |b, i| {
        end += b.ticks;
        if (tick < end) return i;
    }
    return beats.len - 1;
}

// the tick a beat starts on
pub fn start_of(beats: []const Beat, index: usize) u32 {
    return ticks_of(beats[0..index]);
}

pub fn strip_cell(s: Strip, frame: u32) u32 {
    const f: u8 = @intCast(frame % s.frames);
    return @bitCast(Cell{ .tx = s.tx + f * s.w, .ty = s.ty, .flip = s.flip, .glow = s.glow });
}
