//! an arm round a big one's shins: band on band winds on, the tip curls up beside them

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const PxSum = @import("../../gun/piece/PxSum.zig");
const canvas = @import("../canvas.zig");
const pens = @import("../pens.zig");
const Color = palette.Color;

const bands = 3;
/// strip frames it takes to go back into the ground once it lets go
pub const falls = 13;

pub const Hold = struct {
    /// the feet of whom it holds
    at: [2]f64,
    /// the arm bends to the left
    left: bool,
    /// strip frames since it closed; since it let go, null: it holds
    held: u32,
    freed: ?u32 = null,
};

/// over the one it holds; `t` any count of strip frames
pub fn draw(on: anytype, shackle: Hold, t: u32) void {
    const freed = shackle.freed orelse 0;
    if (freed >= falls) return;
    const at: [2]f64 = .{ number.half_even(shackle.at[0]), number.half_even(shackle.at[1] + 1) };
    const pen = pens.mirrored(on, at[0], shackle.left).in_light(&.{});
    const last = falls - 1;
    const most = comptime std.math.pow(f64, last, 1.4);
    const sunk = 0.7 * most * number.power(1.4, cyborg_ink.float(freed) * (1.0 / 12.0));
    const wound = @min(bands + 1, 0.32 * cyborg_ink.float(shackle.held + 1));
    // its last whole row on the ground
    const floor = at[1] + number.half_even(@floor(2 - sunk) + sunk);
    var own: Coil = undefined;
    for (0..bands + 1) |j| {
        const share = @min(1, wound - cyborg_ink.float(j));
        if (share <= 0) break;
        own.begin(.{ -32, -33 });
        const into: Into = .{ .pen = own.pen(.{ 0, 0 }), .sunk = sunk };
        if (j < bands) band(into, j, share, t) else tip(into, share, t);
        own.lay(pen, .{ .at = at, .ink = true, .floor = floor });
    }
}

const Coil = canvas.Of(64, 64);

const Into = struct {
    pen: Coil.Pen,
    sunk: f64,

    fn put(into: Into, x: f64, y: f64, color: Color) void {
        into.pen.put(x, into.sunk + y, color);
    }
};

// from the far side over the front, a little lower in the middle; it squeezes
fn band(into: Into, index: usize, share: f64, t: u32) void {
    const j = cyborg_ink.float(index);
    const way: f64 = if (index % 2 == 0) 1 else -1;
    const beat = cyborg_ink.float(t) * 0.22 + j * 2;
    for (0..number.count_of(44 * share) + 1) |i| {
        const u = (cyborg_ink.float(i) * (1.0 / 22.0) - 1) * way;
        const thick = 2.7 - j * 0.25 + 0.3 * trig.sin(beat + u);
        const x = number.half_even(u * (12 - j * 0.9));
        const sag = 2.2 * @sqrt(@max(0, 1 - u * u)) - 1.2 * u;
        const y = number.half_even(-2 - j * 5 + sag);
        const per_px = 1 / thick;
        var g: f64 = -3;
        while (g <= 3) : (g += 1) {
            var e: f64 = -3;
            while (e <= 3) : (e += 1) {
                if (e * e + g * g > thick * thick) continue;
                into.put(x + e, y + g, tone(i, @abs(u), g * per_px));
            }
        }
    }
}

fn tone(i: usize, out: f64, low: f64) Color {
    if (out > 0.78 and low > 0.1) return if (i % 6 < 3) .snow else .peach;
    if (low < -0.55 and i % 9 < 7) return .sky;
    return if (low < 0.15) .blue else .navy;
}

// out at the side and up in a hook
fn tip(into: Into, share: f64, t: u32) void {
    var x: f64 = 9;
    var y: f64 = -13;
    var degrees: f64 = -10;
    const feels = 2 * trig.sin(cyborg_ink.float(t) * 0.15);
    for (0..number.count_of(26 * share)) |i| {
        degrees -= 5 + 10 * cyborg_ink.float(i) * (1.0 / 26.0) + feels;
        const aim = std.math.degreesToRadians(degrees);
        const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
        x += along[0] * 0.95;
        y += along[1] * 0.95;
        const thick = 2 * (1 - cyborg_ink.float(i) * (1.0 / 30.0)) + 0.3;
        const cup = i % 4 < 2 and i > 6;
        var g: f64 = -2;
        while (g <= 2) : (g += 1) {
            var e: f64 = -2;
            while (e <= 2) : (e += 1) {
                if (e * e + g * g > thick * thick) continue;
                const bare = cup and e * along[1] - g * along[0] > 0.3;
                const back: Color = if (g < 1) .blue else .navy;
                const px: [2]f64 = .{ number.half_even(x) + e, number.half_even(y) + g };
                into.put(px[0], px[1], if (bare) .peach else back);
            }
        }
    }
}

test "shackle: it winds on, holds, goes down as in the picked strips" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..40) |i| {
        const now: u32 = @intCast(i);
        draw(pen, .{
            .at = .{ 70.2, 60 },
            .left = i % 2 == 1,
            .held = now,
            .freed = if (i > 24) now - 25 else null,
        }, now);
    }
    try t.expectEqual(@as(u64, 14594958109951956317), sum);
}
