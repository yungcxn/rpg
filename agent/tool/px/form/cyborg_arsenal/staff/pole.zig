//! the staff: three steel pieces, collars, a leaf of light at each end; what a level adds to it

const std = @import("std");
const shaft_fit = @import("shaft_fit.zig");
const kit = @import("../kit.zig");
const art = @import("art");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const Color = shaft_fit.Color;
const float = shaft_fit.float;

pub const piece = cyborg_drawn.shaft.piece;
pub const half = cyborg_drawn.shaft.half;
pub const leaf_long = cyborg_drawn.shaft.leaf_long;
pub const reach = cyborg_drawn.shaft.reach;
pub const Accent = cyborg_drawn.shaft.Accent;
pub const accents = cyborg_drawn.shaft.accents;
pub const Look = cyborg_drawn.shaft.Look;
pub const leaves = cyborg_drawn.shaft.leaves;

pub const snap = cyborg_drawn.shaft.snap;
const round = cyborg_drawn.shaft.round;
const steel = cyborg_drawn.shaft.steel;
const collar = cyborg_drawn.shaft.collar;
const leaf = cyborg_drawn.shaft.leaf;

const rod = cyborg_drawn.shaft.rod;
/// locked: his hand on it `slide` px from its middle; its two leaf roots, the leading one last
pub fn locked(
    c: Canvas,
    cast: shaft_fit.Cast,
    grip: [2]f64,
    deg: f64,
    slide: f64,
    look: Look,
) ![2][2]f64 {
    return cyborg_drawn.shaft.locked(c, try wide_scratch(c, cast, grip[0]), grip, deg, slide, look);
}

pub const Bow = cyborg_drawn.bent.Bow;

pub const angle = cyborg_drawn.shaft.angle;

pub const walk = cyborg_drawn.bent.walk;

pub const Open = cyborg_drawn.bent.Open;

/// his fist closed over the steel
pub fn close(c: Canvas, cast: shaft_fit.Cast, pose: shaft_fit.Pose, name: []const u8) void {
    const rig = cast.rig(pose.move);
    const at = shaft_fit.hand(cast, pose, name);
    const box = 2;
    var dy: f64 = -box;
    while (dy <= box) : (dy += 1) {
        var dx: f64 = -box;
        while (dx <= box) : (dx += 1) {
            if (@abs(dx) + @abs(dy) > 2) continue;
            const index = shaft_fit.index_of(rig, pose, at[0] + dx, at[1] + dy) orelse continue;
            if (index != 0 and index != art.Grid.hole) c.put_raw(at[0] + dx, at[1] + dy, index);
        }
    }
}

/// what is drawn apart round `x`: the field is wider than a view
pub fn wide_scratch(c: Canvas, cast: shaft_fit.Cast, x: f64) !*cyborg_drawn.Scratch {
    const scratch = try cast.env.arena.create(cyborg_drawn.Scratch);
    const wide = cyborg_drawn.Scratch.columns;
    const left = @max(0, @round(x) - wide / 2);
    scratch.begin(.{ left, 0 }, .{ @min(wide, c.w - @as(usize, @intFromFloat(left))), c.h });
    return scratch;
}

pub fn bent(c: Canvas, cast: shaft_fit.Cast, bow: Bow, look: Look) !void {
    cyborg_drawn.bent.draw(c, try wide_scratch(c, cast, bow.foot[0]), bow, look);
}

pub fn open(c: Canvas, cast: shaft_fit.Cast, path: []const [2]f64, how: Open, look: Look) ![2]f64 {
    return cyborg_drawn.bent.open(c, try wide_scratch(c, cast, path[0][0]), path, how, look);
}
