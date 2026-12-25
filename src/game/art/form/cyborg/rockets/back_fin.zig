//! a fin of the row on his back: out with a snap past its length, still, shivering as it is full

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const hull = @import("hull.zig");

const Color = palette.Color;

/// frames after its row is full until it shivers
pub const whole = 3;
const clack_frames = 4;
const snap_frames = 2;

pub const Fin = struct {
    // its tail, in his back, and the way it points
    foot: [2]f64,
    deg: f64,
    // frames since it came out
    age: usize,
    // its row is full
    full: bool,
    // how many make its row
    count: usize,
    // the frame, moved on by its seat: each shivers and glows at its own beat
    beat: usize,
    glow: usize,
    // the share of its length seen, less of one that points at the viewer
    seen: f64 = 1,

    /// as another that is drawn alike
    pub fn plain(fin: Fin) Fin {
        var out = fin;
        out.age = @min(fin.age, clack_frames);
        out.beat = if (fin.full) fin.beat % 2 else 0;
        out.glow = if (fin.full) fin.glow % 2 else 0;
        return out;
    }
};

pub fn draw(pen: anytype, own: hull.Look, fin: Fin) void {
    const grown: f64 = switch (fin.age) {
        0 => 0.45,
        1, 2 => 1.3,
        3 => 0.85,
        else => 1,
    };
    const shiver: f64 = if (fin.beat % 2 == 0) 0.6 else -0.6;
    // its tail sits in the back
    const long = (own.long + 2) * grown * fin.seen;
    const a = std.math.degreesToRadians(fin.deg);
    const way = [2]f64{ trig.cos(a), trig.sin(a) };
    const at = [2]f64{
        fin.foot[0] + way[0] * long / 2 + if (fin.full) shiver else 0,
        fin.foot[1] + way[1] * long / 2,
    };
    const snaps = fin.age < snap_frames;
    const awake = fin.full and fin.glow % 2 == 0;
    var look = own;
    look.long = long;
    look.fin = 0;
    look.nose = 2.6;
    // five side by side are thin, or they are one lump
    if (fin.count > 3) {
        look.half = 0.9;
        look.band = null;
    }
    if (snaps) {
        look.hull = .{ .snow, .snow };
        look.band = null;
    }
    const calm: Color = if (fin.full and fin.count < 4) .orange else .sand;
    look.tip = if (snaps or awake) .snow else calm;
    const burning: []const Color = if (snaps) &.{.snow} else &.{ .snow, .orange };
    hull.shape(cyborg_ink.in_light(pen, burning), look, at, a);
    if (fin.age >= clack_frames) return;
    clack(pen, .{
        fin.foot[0] + way[0] * (long + 1),
        fin.foot[1] + way[1] * (long + 1),
    }, a, cyborg_ink.float(fin.age));
}

// three short lines off the end of a fin that snapped home
fn clack(pen: anytype, at: [2]f64, a: f64, k: f64) void {
    for ([3]f64{ -0.9, 0, 0.9 }, [3]f64{ 2.2, 3.4, 2.2 }) |turn, long| {
        const from = 1.2 + k * 1.3;
        const to = from + long - k * 0.6;
        if (to <= from) continue;
        const way = [2]f64{ trig.cos(a + turn), trig.sin(a + turn) };
        cyborg_ink.line(
            pen,
            at[0] + way[0] * from,
            at[1] + way[1] * from,
            at[0] + way[0] * to,
            at[1] + way[1] * to,
            &.{if (k < 2) .snow else .sand},
        );
    }
}

const falls = 0.3;
const leap = 5;
const lies = 22;
// one after the other they sink into the grass, frames
const sinks_apart = 6;
const sinks = 9;
const sunk_px = 7.0;

// each lies its own way: px down the screen, degrees off flat
const strewn = [_]struct { down: f64, deg: f64 }{
    .{ .down = 3, .deg = 24 },
    .{ .down = -4, .deg = -48 },
    .{ .down = 1, .deg = 70 },
    .{ .down = 5, .deg = -20 },
    .{ .down = -2, .deg = 48 },
};

// what of it is still over the grass
fn Over(comptime Pen: type) type {
    return struct {
        pen: Pen,
        grass: f64,

        pub fn put(over: @This(), x: f64, y: f64, color: Color) void {
            if (y <= over.grass) over.pen.put(x, y, color);
        }
    };
}

/// it springs out of his back over the grass at his `feet`, turns over, bounces, lies,
/// cools as it sinks; `back`: the side his back is on, 0: they go to both sides
pub fn fallen(pen: anytype, own: hull.Look, feet: [2]f64, back: f64, i: usize, age: f64) void {
    const roll = cyborg_ink.noise(i, 41);
    const apart: f64 = if (i % 2 == 0) 1 else -1;
    const side = if (back == 0) apart else back;
    const out = side * (0.55 + 0.5 * cyborg_ink.float(if (back == 0) i / 2 else i));
    const up = 2 + 0.9 * roll;
    const from = 11.0;
    const floor = strewn[i].down;
    const land = (up + @sqrt(up * up + 2 * falls * (from + floor))) / falls;
    const flown = @min(age, land);
    const hop = std.math.clamp(age - land, 0, leap);
    const lain = age - land - leap;
    const sunk = (lain - lies - sinks_apart * cyborg_ink.float(i)) / sinks;
    if (sunk > 1) return;
    const x = feet[0] + side * 5 + out * (flown + 0.4 * hop);
    const high = if (age < land)
        from + up * flown - falls * flown * flown / 2
    else
        0.4 * hop * (leap - hop) - floor;
    const y = feet[1] - high;
    var look = own;
    look.fin = 0;
    const rest = 90 * side + 90 + strewn[i].deg;
    const deg = rest + side * (land + leap - @min(age, land + leap)) * 24;
    const lit = cyborg_ink.in_light(pen, &.{});
    if (sunk <= 0) return hull.rocket(lit, look, .{ x, y }, deg);
    look.hull = .{ .purple, .wine };
    look.tip = .rust;
    look.band = null;
    const over: Over(@TypeOf(pen)) = .{ .pen = lit, .grass = @round(y) + 2 };
    hull.rocket(over, look, .{ x, y + sunk * sunk_px }, deg);
}
