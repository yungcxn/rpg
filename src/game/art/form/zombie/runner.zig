//! who comes out of the zombie's old screen: his strips, and a picture of him as px for the pen

const form_pack = @import("form_pack");
const layout = @import("engine:shader/layout.zig");
const base_sheet = @import("../../base/sheet.zig");
const body_runs = @import("engine:sheet/body_runs.zig");
const zombie_pack = @import("pack.zig");
const ZombieShape = @import("Shape.zig");
const static = @import("static.zig");

const Tables = zombie_pack.Tables;
pub const Strips = Tables.Of(.runner);
/// ticks a frame of his
pub const frame_ticks = 2;

/// the sheet has a file for each of them, in place of a level
pub fn strip(who: static.Who, move: Strips.Move, facing: form_pack.Facing) form_pack.Strip {
    return Strips.strip(move, @backingInt(who), facing);
}

pub fn ticks(who: static.Who, move: Strips.Move, facing: form_pack.Facing) u32 {
    return Strips.ticks(move, @backingInt(who), facing);
}

pub fn frame_of(
    who: static.Who,
    move: Strips.Move,
    facing: form_pack.Facing,
    tick: u32,
) *const Tables.Frame {
    const own = strip(who, move, facing);
    return &Tables.frames[own.first + Tables.frame_at(own, tick)];
}

/// the px of a picture whose feet are at `at`
pub fn read(out: *ZombieShape, frame: *const Tables.Frame, at: [2]i32, flip: bool) void {
    var rows: body_runs.Rows = undefined;
    for (Tables.pieces(frame)) |piece| {
        const box = base_sheet.bodies.bodies[piece.body];
        const tiles = base_sheet.bodies.rows(piece.body, &rows);
        const wide = @as(i32, box.w) * layout.tile_px;
        const high = @as(i32, box.h) * layout.tile_px;
        const left = -@divExact(wide, 2) - piece.foot[0];
        const top = @as(i32, piece.foot[1]) - high;
        var y = top;
        var x = left;
        for (tiles) |own| {
            if (x == left + wide) {
                x = left;
                y += 1;
            }
            const next = x + layout.tile_px;
            defer x = next;
            var rest = own;
            while (rest != 0) : (rest >>= 4) {
                const color: u4 = @truncate(rest);
                if (color != 0) {
                    const across = if (flip) -x - 1 else x;
                    out.put(at[0] + across, at[1] + y, @fromBackingInt(color));
                }
                x += 1;
            }
        }
    }
}

test {
    _ = static;
}
