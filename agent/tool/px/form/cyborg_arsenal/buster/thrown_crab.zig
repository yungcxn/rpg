//! a small foe thrown by a blow: up, once over, down on its feet, a hop, dust where it lands

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const art = @import("art");
const palette = @import("palette");
const kit = @import("../kit.zig");

const float = form_fx.float;
const ground = form_fx.ground;

const fall = 0.4;
const hop = 6;
// the body's middle over its feet
const middle = 7;

pub fn air(up: f64) usize {
    return @intFromFloat(@ceil(2 * up / fall));
}

pub const State = struct { lift: f64, turn: f64, stands: bool };

/// `age` frames after a throw as strong as `up`: once over before it stands again
pub fn state(age: usize, up: f64) State {
    const long = air(up);
    if (age < long) return .{
        .lift = kit.toss(float(age), up, fall),
        .turn = turned(float(age + 1) / float(long + 1), up),
        .stands = false,
    };
    const u = @min(1, float(age - long) / hop);
    return .{ .lift = 12 * u * (1 - u), .turn = 0, .stands = u == 1 };
}

// a sixteenth of a turn is the smallest step the drawn px carry
const step = std.math.tau / 16.0;

// too weak a blow to turn it over
const turns_over = 2;

/// a weak blow rears it up and lets it fall back; a strong one sends it once over, slower and feet
/// first at the end
fn turned(u: f64, up: f64) f64 {
    const go = if (up < turns_over) 0.19 * @sin(std.math.pi * u) else 1.2 * u - 0.2 * u * u;
    return @round(go * std.math.tau / step) * step;
}

pub const Look = struct { lift: f64 = 0, turn: f64 = 0, flash: bool = false };

pub fn draw(c: Canvas, cast: cyborg_ideas.Cast, x: f64, how: Look) void {
    form_fx.shade(c, x, ground + 1, @max(3, 7 - how.lift * 0.14));
    const rig = cast.crab_hurt;
    const rows = rig.frames[@min(1, rig.frames.len - 1)];
    const across = [2]f64{ @cos(how.turn), @sin(how.turn) };
    const ink = @backingInt(palette.Color.ink);
    const snow = @backingInt(palette.Color.snow);
    var dy: f64 = -reach;
    while (dy <= reach) : (dy += 1) {
        const y = @round(ground - middle - how.lift) + dy;
        if (y > ground + 1) break;
        var dx: f64 = -reach;
        while (dx <= reach) : (dx += 1) {
            const px = rig.spec.center - (dx * across[0] + dy * across[1]);
            const py = rig.spec.ground - middle + (dy * across[0] - dx * across[1]);
            const index = sharp(rows, px, py);
            if (index == 0) continue;
            c.put_raw(@round(x) + dx, y, if (how.flash and index != ink) snow else index);
        }
    }
}

const reach = 20;

fn drawn(rows: anytype, x: f64, y: f64) u8 {
    if (x < 0 or y < 0 or y >= float(rows.len) or x >= float(rows[0].len)) return 0;
    const index = rows[@intFromFloat(y)][@intFromFloat(x)];
    return if (index == art.Grid.hole) 0 else index;
}

/// the px of a turned drawing: a corner between two like neighbours takes their colour, so that
/// slanted edges stay whole
pub fn sharp(rows: anytype, x: f64, y: f64) u8 {
    const col = @round(x);
    const row = @round(y);
    const side: f64 = if (x < col) -1 else 1;
    const over: f64 = if (y < row) -1 else 1;
    const here = drawn(rows, col, row);
    if (@abs(x - col) + @abs(y - row) < 0.5) return here;
    const beside = drawn(rows, col + side, row);
    const above = drawn(rows, col, row + over);
    const against = drawn(rows, col - side, row) == beside or drawn(rows, col, row - over) == above;
    return if (beside == above and !against) beside else here;
}

pub fn dust(c: Canvas, x: f64, age: usize, up: f64) void {
    if (age < air(up)) return;
    const lain = age - air(up);
    if (lain > 14) return;
    for (0..2) |k| {
        const side: f64 = if (k == 0) -1 else 1;
        const out = 7 + float(lain) * 0.5;
        kit.puff(c, x + side * out, ground - 1, 1.6 + up * 0.25, lain, 14, k + 3);
    }
}
