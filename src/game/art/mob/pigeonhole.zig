//! sheet cells of the pigeonhole: roll, spread, catch, file and jam

const tripod = @import("tripod.zig");
const EngineSheetStrip = @import("engine:sheet/Strip.zig");

pub const w = 4;
pub const h = 3;
pub const feet_up = 4;
pub const roll = tripod.strips(.{ .{ 5, 60 }, .{ 21, 60 }, .{ 37, 60 } }, 4, w);
pub const spread = taller(.{ 28, 123 }, 1, 146, 150);
pub const catch_ = taller(.{ 0, 123 }, 2, 130, 138);

// down at `down`; up and right (left its mirror) reach past the 48 px top: 4 tiles high on
// row 1
fn taller(down: [2]u8, frames: u8, up_tx: u8, right_tx: u8) EngineSheetStrip.Strips {
    var out = tripod.strips(.{ down, down, down }, frames, w);
    for ([_]EngineSheetStrip.Dir{ .up, .right, .left }) |d| {
        var strip = out.get(d);
        strip.tx = if (d == .up) up_tx else right_tx;
        strip.ty = 1;
        strip.h = h + 1;
        out.set(d, strip);
    }
    return out;
}
pub const file = tripod.strips(.{ .{ 8, 123 }, .{ 49, 50 }, .{ 20, 55 } }, 5, w);
pub const jam = tripod.strips(.{ .{ 32, 123 }, .{ 73, 62 }, .{ 69, 62 } }, 1, w);
pub const shut = EngineSheetStrip{ .tx = 53, .ty = 60, .frames = 1, .w = w, .h = h };
