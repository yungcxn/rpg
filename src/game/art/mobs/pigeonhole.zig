//! sheet cells of the pigeonhole: roll, spread, catch, file and jam

const strip_file = @import("engine").strip;
const tripod = @import("tripod.zig");

const Dir = strip_file.Dir;
const Strip = strip_file.Strip;
const Strips = strip_file.Strips;

pub const w = 4;
pub const h = 3;
pub const feet_up = 4;
pub const roll = tripod.strips(.{ .{ 5, 60 }, .{ 21, 60 }, .{ 37, 60 } }, 4, w);
pub const spread = taller(.{ 28, 123 }, 1, 146, 150);
pub const catch_ = taller(.{ 0, 123 }, 2, 130, 138);

// down at `down`; up and right (left its mirror) reach past the 48 px top: 4 tiles high on
// row 1
fn taller(down: [2]u8, frames: u8, up_tx: u8, right_tx: u8) Strips {
    var out = tripod.strips(.{ down, down, down }, frames, w);
    for ([_]Dir{ .up, .right, .left }) |d| {
        var s = out.get(d);
        s.tx = if (d == .up) up_tx else right_tx;
        s.ty = 1;
        s.h = h + 1;
        out.set(d, s);
    }
    return out;
}
pub const file = tripod.strips(.{ .{ 8, 123 }, .{ 49, 50 }, .{ 20, 55 } }, 5, w);
pub const jam = tripod.strips(.{ .{ 32, 123 }, .{ 73, 62 }, .{ 69, 62 } }, 1, w);
pub const shut = Strip{ .tx = 53, .ty = 60, .frames = 1, .w = w, .h = h };
