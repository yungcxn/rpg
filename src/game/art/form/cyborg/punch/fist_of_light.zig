//! the charge of the punch: light in the shape of a fist round his fist, one size a stage

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

/// a stage's colours from its edge to its core: brass, blue, orange, violet, red
pub const ramps = [5][]const Color{
    &.{ .rust, .sand, .snow, .snow },
    &.{ .navy, .blue, .sky, .snow },
    &.{ .wine, .red, .orange, .sand },
    &.{ .purple, .purple, .sky, .snow },
    &.{ .wine, .red, .pink, .snow },
};

// raised, four fingers curled over the thumb; 0 to 3 a step of the ramp, his own fist lies inside
const hands = [5][]const []const u8{
    &.{
        ".0.0.0.0.",
        "030303020",
        "031313120",
        "021212110",
        "011111220",
        "033322220",
        "011112210",
        ".0122210.",
        "..00000..",
    },
    &.{
        ".00.0.0.0.",
        "0330303020",
        "0331313120",
        "0331313120",
        "0221212110",
        "0011111220",
        "0333322220",
        "0111112210",
        ".01222210.",
        "..000000..",
    },
    &.{
        ".00.00.0.0.",
        "03303303020",
        "03313313120",
        "03313313120",
        "02212212110",
        "00111111220",
        "03333322220",
        "01222222210",
        ".011111210.",
        ".012222210.",
        "..0000000..",
    },
    &.{
        ".00.00.00.0.",
        "033033033020",
        "033133133120",
        "033133133120",
        "022122122110",
        "001111111220",
        "033333322220",
        "013333222210",
        "001111112210",
        ".0122222210.",
        ".0111111110.",
        "..00000000..",
    },
    &.{
        ".00.00.00.00.",
        "0330330330220",
        "0331331331220",
        "0331331331220",
        "0331331331220",
        "0221221221110",
        "0011111111220",
        "0333333322220",
        "0133333222210",
        "0011111112210",
        ".01222222210.",
        ".01111111110.",
        "..000000000..",
    },
};

pub const Look = struct {
    // 1 to 5
    stage: usize,
    // where the knuckles point, in degrees: -90 up, 0 ahead
    aim: f64 = -90,
    // the frame a stage arrives: its rim in this tone, the hand white, its fingers and thumb stay
    solid: ?Color = null,
    // its rim in another tone, so that it stands off foe and cape: the frames it strikes
    edge: ?Color = null,
    // 0 whole, 1 torn to nothing
    torn: f64 = 0,
    // px four torn caps of its knuckles have flown when a stage has arrived; no hand is drawn
    shell: ?f64 = null,
    // the ground it never sinks under
    floor: f64 = std.math.inf(f64),
};

pub fn radius(stage: usize) f64 {
    return float(hands[stage - 1].len) / 2;
}

/// round `at`, the middle of his fist; turned freely, its px drawn as they are at a right angle
pub fn draw(pen: anytype, at: [2]f64, how: Look) void {
    const ramp = ramps[how.stage - 1];
    if (how.shell) |off| return caps(pen, at, how, off);
    const square = @round((how.aim + 90) / 90) * 90;
    const turn = if (@abs(how.aim + 90 - square) < 33) square else how.aim + 90;
    const angle = std.math.degreesToRadians(turn);
    const reach = @ceil(radius(how.stage) * 1.5);
    var dy = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const side = dx * trig.cos(angle) + dy * trig.sin(angle);
            const down = dy * trig.cos(angle) - dx * trig.sin(angle);
            const x = @round(at[0]) + dx;
            const y = @round(at[1]) + dy;
            if (y > how.floor + 3) continue;
            const tone = tone_of(how.stage, side, down) orelse continue;
            if (how.torn > 0 and cyborg_ink.noise(
                @intFromFloat((side + 40) / 2),
                @as(usize, @intFromFloat((down + 40) / 2)) * 7,
            ) < how.torn) continue;
            const outer = tone == 0 and rim(how.stage, side, down);
            if (how.solid) |bright| {
                pen.put(x, y, if (outer) bright else ramp[([_]usize{ 0, 1, 3, 3 })[tone]]);
            } else pen.put(x, y, if (outer) how.edge orelse ramp[0] else ramp[tone]);
        }
    }
}

fn tone_of(stage: usize, side: f64, down: f64) ?usize {
    const rows = hands[stage - 1];
    const x = @round(side + float(rows[0].len - 1) / 2);
    const y = @round(down + float(rows.len - 1) / 2);
    if (x < 0 or y < 0 or x >= float(rows[0].len) or y >= float(rows.len)) return null;
    const tone = rows[@intFromFloat(y)][@intFromFloat(x)];
    return if (tone == '.') null else tone - '0';
}

fn rim(stage: usize, side: f64, down: f64) bool {
    for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |step| {
        if (tone_of(stage, side + step[0], down + step[1]) == null) return true;
    }
    return false;
}

// small bent caps, each off its own knuckle, the outer ones wider apart
fn caps(pen: anytype, at: [2]f64, how: Look, off: f64) void {
    const ramp = ramps[how.stage - 1];
    for ([_]f64{ -74, -27, 24, 68 }, 0..) |fan, k| {
        const aim = how.aim + fan;
        const tip = cyborg_ink.polar(at, aim, radius(how.stage) + off + float(k % 2));
        const half = 2.5 - off * 0.25;
        var e = -half;
        while (e <= half) : (e += 0.5) {
            const p = cyborg_ink.polar(tip, aim + 90, e);
            const under = cyborg_ink.polar(p, aim + 180, 1 + 0.4 * e * e);
            const over = cyborg_ink.polar(p, aim + 180, 0.4 * e * e);
            pen.put(under[0], under[1], ramp[1]);
            pen.put(over[0], over[1], how.solid orelse ramp[3]);
        }
    }
}
