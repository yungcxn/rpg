//! the staff bent under his weight, and opened on its cords

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Scratch = @import("../Scratch.zig");
const cyborg_ink = @import("../ink.zig");
const shaft = @import("shaft.zig");
const Color = palette.Color;
const float = cyborg_ink.float;

/// planted upright, its top drawn over to one side: one even curve as long as the straight shaft
pub const Bow = struct {
    foot: [2]f64,
    // how far its top is turned from upright
    turn: f64,
    // where his fist is, px from the foot
    grip: f64 = 27,

    pub fn heading(bow: Bow, far: f64) f64 {
        return -90 + bow.turn * far / (3 * shaft.piece);
    }

    pub fn point(bow: Bow, far: f64) [2]f64 {
        const bend = bow.turn * shaft.rad / (3 * shaft.piece);
        if (@abs(bend) < 0.001) return .{ bow.foot[0], bow.foot[1] - far };
        return .{
            bow.foot[0] + (1 - trig.cos(bend * far)) / bend,
            bow.foot[1] - trig.sin(bend * far) / bend,
        };
    }
};

/// the point `far` px along a line of points; past its end straight on
pub fn walk(path: []const [2]f64, far: f64) [2]f64 {
    var left = far;
    for (path[0 .. path.len - 1], path[1..]) |a, b| {
        const long = trig.hypot(b[0] - a[0], b[1] - a[1]);
        if (left <= long and long > 0) return cyborg_ink.mix(a, b, left / long);
        left -= long;
    }
    const a = path[path.len - 2];
    const b = path[path.len - 1];
    return shaft.tip(b, shaft.angle(a, b), left);
}

pub const Open = struct {
    gap: f64 = 4,
};

/// open: the pieces stay straight and long, the line bends only at the links; the far leaf's root
pub fn open(
    on: anytype,
    scratch: *Scratch,
    path: []const [2]f64,
    how: Open,
    look: shaft.Look,
) [2]f64 {
    const pen = cyborg_ink.in_light(on, shaft.burns(look));
    var far: f64 = 0;
    var end = path[0];
    for (0..3) |k| {
        const a = walk(path, far);
        const deg = shaft.angle(a, walk(path, far + shaft.piece));
        const b = shaft.tip(a, deg, shaft.piece);
        if (k == 0) shaft.leaf(scratch, a, deg + 180, look, false);
        if (k > 0) links(scratch, end, a);
        shaft.rod(scratch, a, b);
        shaft.collar(scratch, a, deg, look);
        shaft.collar(scratch, b, deg, look);
        if (k == 2) shaft.leaf(scratch, b, deg, look, false);
        end = b;
        far += shaft.piece + how.gap;
    }
    scratch.lay(pen, .ink, look.floor);
    return end;
}

// beads: their number stays, the space between them grows
fn links(pen: anytype, a: [2]f64, b: [2]f64) void {
    const count = @max(3, @round(trig.hypot(b[0] - a[0], b[1] - a[1]) / 3));
    if (count > 3) cyborg_ink.line(pen, a[0], a[1], b[0], b[1], &.{.purple});
    for (1..@as(usize, @intFromFloat(count)) + 1) |k| {
        const p = shaft.round(cyborg_ink.mix(a, b, float(k) / (count + 1)));
        pen.put(p[0], p[1], .snow);
        if (count == 3 and k == 2) pen.put(p[0], p[1] + 1, .purple);
    }
}

pub fn draw(on: anytype, scratch: *Scratch, bow: Bow, look: shaft.Look) void {
    const pen = cyborg_ink.in_light(on, shaft.burns(look));
    const long = 3 * shaft.piece;
    // the shade first, whole, so that no step of the curve cuts into the light
    for ([_]Color{ .blue, .sky }) |tone| for (0..long * 2 + 1) |i| {
        const p = shaft.round(bow.point(float(i) / 2));
        const low: f64 = if (tone == .blue) 1 else 0;
        scratch.put(p[0] + low, p[1], tone);
        scratch.put(p[0], p[1] + low, tone);
    };
    shaft.leaf(scratch, bow.point(long), bow.heading(long), look, look.sum > 3);
    for (0..4) |i| {
        const far = float(i * shaft.piece);
        shaft.collar(scratch, bow.point(far), bow.heading(far), look);
    }
    scratch.lay(pen, .ink, look.floor);
    if (look.sum == 0) return;
    const accent = shaft.accents[look.level];
    for (0..@min(3, look.sum)) |k| for (0..shaft.piece * 2 - 8) |i| {
        const p = shaft.round(bow.point(float(k * shaft.piece) + 2 + float(i) / 2));
        scratch.put(p[0], p[1], accent.lit[0]);
        scratch.put(p[0] + 1, p[1], accent.lit[1]);
    };
    scratch.lay(on, accent.lit_edge, look.floor);
}
