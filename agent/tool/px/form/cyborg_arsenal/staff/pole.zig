//! the staff: three steel pieces, collars, a leaf of light at each end; what a level adds to it

const std = @import("std");
const shaft_fit = @import("shaft_fit.zig");
const kit = @import("../kit.zig");
const art = @import("art");
const Canvas = @import("../../Canvas.zig");
const Color = shaft_fit.Color;
const float = shaft_fit.float;

pub const piece = 9;
pub const half = piece * 1.5;
pub const leaf_long = 10;
pub const reach = half + leaf_long;

/// what a level adds to the steel: its light, the light's rim, what it sheds
pub const Accent = struct {
    // a smear from its edge in, the same once it dies, a blow's rays
    bands: []const Color,
    dying: []const Color,
    rays: []const Color,
    // from the leaf's rim in
    leaf: []const Color,
    collar: [2]Color,
    // a piece full of light and the edge it wears then
    lit: [2]Color,
    lit_edge: Color,
    // a leaf of light out of the ground
    rim: Color,
    // round a blow's rays
    halo: Color,
    ghosts: [2]Color,
    // from its first frame to its last
    shed: []const Color,
};

pub const accents = [3]Accent{
    .{
        .bands = &.{ .snow, .snow, .sky, .sky, .blue, .navy },
        .dying = &.{ .sky, .blue, .navy },
        .rays = &.{ .snow, .sky, .sky, .blue },
        .leaf = &.{ .sky, .snow },
        .collar = .{ .snow, .purple },
        .lit = .{ .snow, .snow },
        .lit_edge = .snow,
        .rim = .sky,
        .halo = .blue,
        .ghosts = .{ .blue, .navy },
        .shed = &.{ .snow, .sky, .sky, .blue },
    },
    .{
        .bands = &.{ .snow, .sand, .sand, .orange, .blue, .navy },
        .dying = &.{ .sand, .orange, .rust },
        .rays = &.{ .snow, .sand, .orange, .rust },
        .leaf = &.{ .sand, .snow },
        .collar = .{ .sand, .rust },
        .lit = .{ .snow, .sand },
        .lit_edge = .orange,
        .rim = .orange,
        .halo = .rust,
        .ghosts = .{ .orange, .rust },
        .shed = &.{ .snow, .sand, .sand, .orange, .rust },
    },
    .{
        .bands = &.{ .snow, .pink, .red, .red, .purple, .navy },
        .dying = &.{ .red, .purple, .navy },
        .rays = &.{ .snow, .pink, .red, .purple },
        .leaf = &.{ .red, .pink, .snow },
        .collar = .{ .pink, .red },
        .lit = .{ .snow, .pink },
        .lit_edge = .red,
        .rim = .red,
        .halo = .red,
        .ghosts = .{ .red, .purple },
        .shed = &.{ .snow, .pink, .red, .purple },
    },
};

pub const Look = struct {
    level: usize = 0,
    // leaps summed in it: a piece a leap from the foot up, then the leaf at its top, then the other
    sum: usize = 0,
    hot: bool = false,
    floor: f64 = 63,
    // nothing of the trailing leaf: it is in the ground
    stuck: bool = false,
};

pub const leaves = [3][]const f64{
    &.{ 0.8, 2.4, 2.2, 1.4, 0.5 },
    &.{ 0.6, 3.4, 1.2, 2.5, 1.6, 0.5 },
    &.{ 4.4, 2.6, 1, 3.3, 2.3, 1.4, 0.5 },
};
const white = [_]Color{.snow};

const slopes = [_]f64{ 0, 14.036, 26.565, 45, 63.435, 75.964, 90 };

/// the nearest of the 24 angles whose px steps are even
pub fn snap(deg: f64) f64 {
    const turn = @floor(deg / 90);
    const rest = deg - turn * 90;
    var best: f64 = 0;
    for (slopes) |slope| if (@abs(slope - rest) < @abs(best - rest)) {
        best = slope;
    };
    return turn * 90 + best;
}

fn round(p: [2]f64) [2]f64 {
    return .{ @round(p[0]), @round(p[1]) };
}

fn steel(layer: Canvas, at: [2]f64, along: [2]f64, lanes: [2]Color) void {
    const p = round(at);
    const flat = @abs(along[0]) >= @abs(along[1]);
    layer.put(p[0], p[1], lanes[0]);
    layer.put(p[0] + @as(f64, if (flat) 0 else 1), p[1] + @as(f64, if (flat) 1 else 0), lanes[1]);
}

fn collar(layer: Canvas, at: [2]f64, deg: f64, look: Look) void {
    const light, const dark = accents[look.level].collar;
    const cos = @cos(deg * shaft_fit.rad);
    const sin = @sin(deg * shaft_fit.rad);
    const p = round(at);
    for (0..2) |k| {
        const u = float(k) - 0.5;
        for ([_]f64{ -1, 0, 1, 2 }, 0..) |v, lane| {
            const cool = ([4]Color{ light, light, dark, dark })[lane];
            const tone: Color = if (look.hot) .snow else cool;
            const flat = @abs(cos) >= @abs(sin);
            if (flat) {
                const x = p[0] + @round(u);
                layer.put(x, p[1] + @round((x - p[0]) * sin / cos) + v, tone);
            } else {
                const y = p[1] + @round(u);
                layer.put(p[0] + @round((y - p[1]) * cos / sin) + v, y, tone);
            }
        }
    }
}

fn leaf(layer: Canvas, at: [2]f64, deg: f64, look: Look, full: bool) void {
    shaft_fit.blade(layer, round(at), deg, .{
        .len = if (full) leaf_long + 5 else leaf_long,
        .half = leaves[look.level],
        .ramp = if (look.hot) &white else accents[look.level].leaf,
    });
}

/// the pieces that hold a leap's light, their edge light too; from the foot up
fn filled(
    c: Canvas,
    cast: shaft_fit.Cast,
    bow: Bow,
    straight: ?[2][2]f64,
    look: Look,
) !void {
    if (look.sum == 0) return;
    const accent = accents[look.level];
    const layer = try kit.fresh(cast);
    for (0..@min(3, look.sum)) |k| {
        const from = float(k * piece) + 2;
        const to = float((k + 1) * piece) - 2;
        if (straight) |ends| {
            const long = 3 * piece;
            const a = kit.mix(ends[0], ends[1], from / long);
            const b = kit.mix(ends[0], ends[1], to / long);
            const dx = ends[1][0] - ends[0][0];
            const dy = ends[1][1] - ends[0][1];
            const steps = @max(1, @round(@max(@abs(b[0] - a[0]), @abs(b[1] - a[1]))));
            var i: f64 = 0;
            while (i <= steps) : (i += 1) {
                steel(layer, kit.mix(a, b, i / steps), .{ dx, dy }, accent.lit);
            }
        } else for (0..piece * 2 - 8) |i| {
            const p = round(bow.point(from + float(i) / 2));
            layer.put(p[0], p[1], accent.lit[0]);
            layer.put(p[0] + 1, p[1], accent.lit[1]);
        }
    }
    kit.lay(c, layer, accent.lit_edge, look.floor);
}

/// straight between two points, their angle kept as it is
fn rod(layer: Canvas, a: [2]f64, b: [2]f64) void {
    const dx = b[0] - a[0];
    const dy = b[1] - a[1];
    const steps = @max(1, @round(@max(@abs(dx), @abs(dy))));
    var i: f64 = 0;
    while (i <= steps) : (i += 1) {
        steel(layer, kit.mix(a, b, i / steps), .{ dx, dy }, .{ .sky, .blue });
    }
}

/// locked: his hand on it `slide` px from its middle; its two leaf roots, the leading one last
pub fn locked(
    c: Canvas,
    cast: shaft_fit.Cast,
    grip: [2]f64,
    deg: f64,
    slide: f64,
    look: Look,
) ![2][2]f64 {
    const layer = try kit.fresh(cast);
    const at = snap(deg);
    const hand = round(grip);
    const a = shaft_fit.tip(hand, at, -half - slide);
    const b = shaft_fit.tip(hand, at, half - slide);
    if (!look.stuck) leaf(layer, a, at + 180, look, look.sum > 4);
    leaf(layer, b, at, look, look.sum > 3);
    rod(layer, a, b);
    for ([_]f64{ -half, -piece * 0.5, piece * 0.5, half }) |u| {
        collar(layer, shaft_fit.tip(hand, at, u - slide), at, look);
    }
    kit.lay(c, layer, .ink, look.floor);
    try filled(c, cast, undefined, .{ a, b }, look);
    return .{ a, b };
}

/// planted upright, its top drawn over to one side: one even curve as long as the straight shaft
pub const Bow = struct {
    foot: [2]f64,
    // how far its top is turned from upright
    turn: f64,
    // where his fist is, px from the foot
    grip: f64 = 27,

    pub fn heading(bow: Bow, far: f64) f64 {
        return -90 + bow.turn * far / (3 * piece);
    }

    pub fn point(bow: Bow, far: f64) [2]f64 {
        const bend = bow.turn * shaft_fit.rad / (3 * piece);
        if (@abs(bend) < 0.001) return .{ bow.foot[0], bow.foot[1] - far };
        return .{
            bow.foot[0] + (1 - @cos(bend * far)) / bend,
            bow.foot[1] - @sin(bend * far) / bend,
        };
    }
};

pub fn bent(c: Canvas, cast: shaft_fit.Cast, bow: Bow, look: Look) !void {
    const layer = try kit.fresh(cast);
    const long = 3 * piece;
    // the shade first, whole, so that no step of the curve cuts into the light
    for ([_]Color{ .blue, .sky }) |tone| for (0..long * 2 + 1) |i| {
        const p = round(bow.point(float(i) / 2));
        const low: f64 = if (tone == .blue) 1 else 0;
        layer.put(p[0] + low, p[1], tone);
        layer.put(p[0], p[1] + low, tone);
    };
    leaf(layer, bow.point(long), bow.heading(long), look, look.sum > 3);
    for (0..4) |i| {
        const far = float(i * piece);
        collar(layer, bow.point(far), bow.heading(far), look);
    }
    kit.lay(c, layer, .ink, look.floor);
    try filled(c, cast, bow, null, look);
}

pub fn angle(a: [2]f64, b: [2]f64) f64 {
    return std.math.atan2(b[1] - a[1], b[0] - a[0]) / shaft_fit.rad;
}

/// the point `far` px along a line of points; past its end straight on
pub fn walk(path: []const [2]f64, far: f64) [2]f64 {
    var left = far;
    for (path[0 .. path.len - 1], path[1..]) |a, b| {
        const long = std.math.hypot(b[0] - a[0], b[1] - a[1]);
        if (left <= long and long > 0) return kit.mix(a, b, left / long);
        left -= long;
    }
    const a = path[path.len - 2];
    const b = path[path.len - 1];
    return shaft_fit.tip(b, angle(a, b), left);
}

pub const Open = struct {
    gap: f64 = 4,
};

/// open: the pieces stay straight and long, the line bends only at the links; the far leaf's root
pub fn open(c: Canvas, cast: shaft_fit.Cast, path: []const [2]f64, how: Open, look: Look) ![2]f64 {
    const layer = try kit.fresh(cast);
    var far: f64 = 0;
    var end = path[0];
    for (0..3) |k| {
        const a = walk(path, far);
        const deg = angle(a, walk(path, far + piece));
        const b = shaft_fit.tip(a, deg, piece);
        if (k == 0) leaf(layer, a, deg + 180, look, false);
        if (k > 0) links(layer, end, a);
        rod(layer, a, b);
        collar(layer, a, deg, look);
        collar(layer, b, deg, look);
        if (k == 2) leaf(layer, b, deg, look, false);
        end = b;
        far += piece + how.gap;
    }
    kit.lay(c, layer, .ink, look.floor);
    return end;
}

// beads: their number stays, the space between them grows
fn links(layer: Canvas, a: [2]f64, b: [2]f64) void {
    const count = @max(3, @round(std.math.hypot(b[0] - a[0], b[1] - a[1]) / 3));
    if (count > 3) layer.line(a[0], a[1], b[0], b[1], &.{.purple});
    for (1..@as(usize, @intFromFloat(count)) + 1) |k| {
        const p = round(kit.mix(a, b, float(k) / (count + 1)));
        layer.put(p[0], p[1], .snow);
        if (count == 3 and k == 2) layer.put(p[0], p[1] + 1, .purple);
    }
}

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
