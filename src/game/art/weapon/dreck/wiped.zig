//! what the knife was wiped off on a foe: a broad streak over its own px, near foot to far shoulder

// ported from agent/workfiles/art/weapons/dreck.py smeared: mud, rust that runs, black rot
const std = @import("std");
const Color = @import("palette").Color;
const Filth = @import("Filth.zig");
const grain = @import("../../base/grain.zig");

/// the box its body has ink in, px from between its feet, the last ones in it
pub const Body = struct { left: f64, right: f64, top: f64, bottom: f64 };

pub const Seen = struct {
    level: u2,
    /// it goes up to the right
    rightward: bool,
    /// 0 to 1: how far the knife has come over him
    drawn: f64,
    /// film frames since: rust runs down
    age: f64 = 0,
    /// 0 to 1: it falls to holes
    gone: f64 = 0,
};

/// film frames the rust runs until it sets
pub const runs_for = 26;

const steep = [3]f64{ 0.1, 0.12, 0.14 };
const widest = 4.6;
const from_edge = 4;

/// what covers the px `x`, `y` of the body, null: its own is seen
pub fn color(body: Body, seen: Seen, x: f64, y: f64) ?Color {
    const across = (x - body.left) / @max(1, body.right - body.left);
    const along = if (seen.rightward) across else 1 - across;
    if (along > seen.drawn * 1.02) return null;
    const half = @min(widest, (body.bottom - body.top) * steep[seen.level] + 1);
    const middle = std.math.lerp(body.bottom - from_edge, body.top + from_edge, along);
    const off = y - middle;
    const under = half + run_down(seen, x) - grain.soft(x, 8, 2) * 1.5;
    if (off <= grain.soft(x, 5, 1) * 1.5 - half or off >= under) return null;
    if (seen.gone > 0 and grain.soft(x * 1.5, y * 1.5, 7) < seen.gone) return null;

    const own = &Filth.matter[seen.level];
    if (off < 1.8 - half and grain.soft(x, 3, 3) > 0.5) return own.glint;
    if (off < 0 and grain.soft(x, y, 5) > 0.6) return own.patch;
    return if (off > half - 1 and seen.level < 2) own.dark else own.body;
}

/// `wet` as it is seen over a px of `under`: mud on a dark coat would not be, there it is lighter
pub fn over(wet: Color, under: Color) Color {
    const dark = under == .wine or under == .navy;
    return if (dark and wet == .wine) .rust else wet;
}

// tears: every second pair of columns, each as long as its grain
fn run_down(seen: Seen, x: f64) f64 {
    const pair: i32 = @intFromFloat(@floor(x / 2));
    if (seen.level == 0 or pair & 1 == 0) return 0;
    const wet = grain.at(pair, 1, 4);
    return (0.25 + wet * wet) * @min(1, seen.age / runs_for) * 9;
}

test "wiped: it grows with the knife, runs down, covers nothing once it is gone" {
    const t = std.testing;
    const body: Body = .{ .left = -10, .right = 10, .top = -28, .bottom = 0 };
    for (0..3) |level| for ([_]bool{ false, true }) |rightward| {
        var seen: Seen = .{ .level = @intCast(level), .rightward = rightward, .drawn = 0.5 };
        const half_way = covered(body, seen);
        seen.drawn = 1;
        const whole = covered(body, seen);
        try t.expect(half_way > 30 and whole > half_way + 30);
        seen.age = runs_for;
        const ran = covered(body, seen);
        try t.expect(if (level == 0) ran == whole else ran > whole);
        seen.gone = 1;
        try t.expectEqual(0, covered(body, seen));
    };
}

fn covered(body: Body, seen: Seen) usize {
    var n: usize = 0;
    var y = body.top;
    while (y <= body.bottom) : (y += 1) {
        var x = body.left;
        while (x <= body.right) : (x += 1) n += @intFromBool(color(body, seen, x, y) != null);
    }
    return n;
}
