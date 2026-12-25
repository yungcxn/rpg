//! the thrower's jointed arm from his shoulder to its hand, and his legs as his heels go round

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const Rows = []const []const u8;
const float = cyborg_ink.float;

const cuff: Rows = &.{
    ".kkkk.",
    "kiiipk",
    "ksiwpk",
    "ksiwpk",
    "kiiwpk",
    "kpppwk",
    ".kkkk.",
};
/// shut on a foe
pub const fist: Rows = &.{
    "..kkkkk..",
    ".kpppppk.",
    "kkssssipk",
    "kssssiipk",
    "ksWskkkkk",
    "kisiikipk",
    "kkiiikipk",
    ".kkkkkkk.",
};
/// open, for the next one or under a tower
pub const palm: Rows = &.{
    "....kkkk.",
    "..kkksWsk",
    ".kpikkssk",
    "kippskkkk",
    "ksiipssWk",
    "ksiipkkkk",
    "kiippssik",
    ".kpikkkkk",
    "..kkpiik.",
    "....kkk..",
};

pub const Turn = struct { angle: f64 = 0, flip: bool = false, ramp: ?[]const Color = null };

/// lettered px turned about their middle; `ramp`: their own colors by how light they are
pub fn turned(pen: anytype, rows: Rows, at: [2]f64, how: Turn) void {
    const w = float(rows[0].len);
    const h = float(rows.len);
    const reach = @ceil(trig.hypot(w, h));
    const cos = trig.cos(how.angle);
    const sin = trig.sin(how.angle);
    const middle: [2]f64 = .{ @round(at[0]), @round(at[1]) };
    var dy = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const across = dx * cos + dy * sin;
            const u = @round((if (how.flip) -across else across) + (w / 2 - 0.5));
            const v = @round(-dx * sin + dy * cos + (h / 2 - 0.5));
            if (u < 0 or v < 0 or u >= w or v >= h) continue;
            const own = color_of(rows[@intFromFloat(v)][@intFromFloat(u)]) orelse continue;
            const ramp = how.ramp orelse &.{};
            const plain = own == .ink or ramp.len == 0;
            const shown = if (plain) own else ramp[@min(ramp.len - 1, rank(own))];
            pen.put(middle[0] + dx, middle[1] + dy, shown);
        }
    }
}

fn color_of(letter: u8) ?Color {
    return switch (letter) {
        'k' => .ink,
        'w' => .wine,
        'u' => .rust,
        'o' => .orange,
        's' => .sand,
        'p' => .purple,
        'i' => .pink,
        'W' => .snow,
        else => null,
    };
}

fn rank(color: Color) usize {
    return switch (color) {
        .ink => 0,
        .wine, .navy, .purple => 1,
        .rust, .red, .blue, .green => 2,
        .pink, .orange, .sky, .lime => 3,
        .clear, .sand, .peach, .snow => 4,
    };
}

/// past its own length the piston shows
pub fn arm(pen: anytype, shoulder: [2]f64, hand: [2]f64, rows: Rows) void {
    const off = [2]f64{ hand[0] - shoulder[0], hand[1] - shoulder[1] };
    const angle = trig.atan2(off[1], off[0]);
    const step = std.math.pi / 12.0;
    const snapped = @round(angle / step) * step;
    const long = trig.hypot(off[0], off[1]);
    if (long > 5) {
        const along = [2]f64{ trig.cos(angle), trig.sin(angle) };
        const from = [2]f64{ shoulder[0] + along[0] * 2, shoulder[1] + along[1] * 2 };
        const piston = [_]Color{ .ink, .blue, .snow, .navy, .ink };
        cyborg_ink.line(pen, from[0], from[1], hand[0], hand[1], &piston);
        var d: f64 = 7;
        while (d < long - 5) : (d += 4) {
            const x = shoulder[0] + along[0] * d;
            const y = shoulder[1] + along[1] * d;
            const ring = [4]f64{ x + along[1], y - along[0], x - along[1], y + along[0] };
            cyborg_ink.line(pen, ring[0], ring[1], ring[2], ring[3], &.{.navy});
        }
    }
    const flip = trig.cos(snapped) < -0.1;
    const turn: Turn = .{ .angle = if (flip) snapped - std.math.pi else snapped, .flip = flip };
    turned(pen, cuff, shoulder, turn);
    turned(pen, rows, hand, turn);
}

/// his heels' round about the hand that holds the grass, px along and up the screen
pub const heel_round = [2]f64{ 25, 9 };

/// both straight out from the hip, the hind one a little behind
pub fn legs(pen: anytype, hip: [2]f64, about: [2]f64, reach: [2]f64, turn: f64) void {
    for ([2]f64{ 0.3, 0 }, [2]f64{ 0.72, 1 }) |late, far| {
        const boot: [2]f64 = .{
            about[0] + trig.cos(turn - late) * reach[0] * far,
            about[1] + trig.sin(turn - late) * reach[1] * far,
        };
        const leg = [_]Color{ .ink, .rust, .wine, .ink };
        cyborg_ink.line(pen, hip[0], hip[1], boot[0], boot[1], &leg);
        cyborg_ink.disc(pen, boot[0], boot[1], 2.6, .ink, 1);
        cyborg_ink.disc(pen, boot[0], boot[1], 1.6, .rust, 1);
    }
}
