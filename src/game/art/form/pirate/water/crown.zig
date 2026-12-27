//! water thrown up round what falls through it: a torn wall, open in the middle, its spikes bow out

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const grain = @import("../../../base/grain.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const Color = palette.Color;

pub const Splash = struct {
    size: f64,
    /// which of the picked throws, another one each
    throw: Throw,
    /// to the side it was thrown, -1 to 1
    lean: f64 = 0,
    /// strip frames
    life: u8,
};

const spikes = 9;
// a wall with a spike on it may be higher than its size says
const past_tall = 2;
const past_tall_opens = std.math.pow(f64, past_tall, 1.6);
/// a spike's height, how far off its place it stands, how it bows
const Spikes = struct { tall: [spikes]f64, off: [spikes]f64, bow: [spikes]f64 };
pub const Throw = enum(u8) { falls = 1, dives = 2, rises = 4, surfaces = 5, spits = 6 };

const throws = std.EnumArray(Throw, Spikes).init(.{
    .falls = .{
        .tall = .{ 0.9348, 1.049, 0.5935, 0.6486, 0.4494, 1.0341, 0.9932, 0.5976, 0.6147 },
        .off = .{ -0.1132, 0.0806, -0.0161, 0.0629, -0.1195, -0.0131, 0.0532, -0.0651, 0.1069 },
        .bow = .{ 0.4014, -0.4694, -0.4746, 0.0414, 0.4391, -0.1188, -0.2834, -0.0779, -0.471 },
    },
    .dives = .{
        .tall = .{ 0.7958, 0.5105, 0.9103, 0.8317, 0.6054, 0.7496, 0.4729, 0.9896, 0.9802 },
        .off = .{ 0.0256, 0.0195, -0.082, -0.0166, -0.0256, 0.0535, 0.1188, 0.1079, 0.0106 },
        .bow = .{ -0.0551, -0.2318, -0.4641, -0.4726, -0.0351, -0.1815, -0.12, 0.3918, 0.0258 },
    },
    .rises = .{
        .tall = .{ 0.4144, 0.925, 0.9204, 0.4931, 0.609, 0.4367, 1.1817, 1.0356, 0.5938 },
        .off = .{ -0.0667, 0.0088, -0.0536, -0.0786, -0.0945, -0.0685, 0.1026, 0.0789, 0.0736 },
        .bow = .{ 0.3004, -0.3066, -0.1902, 0.127, 0.2319, 0.3546, 0.3801, -0.4133, 0.1059 },
    },
    .surfaces = .{
        .tall = .{ 0.5703, 0.7508, 0.4899, 1.1894, 1.0184, 0.6197, 0.6011, 0.4454, 1.1897 },
        .off = .{ 0.0358, 0.0962, -0.0928, -0.0074, -0.0608, 0.0105, 0.0177, -0.1169, -0.068 },
        .bow = .{ -0.2205, 0.4163, 0.2657, -0.3404, 0.2971, -0.3612, 0.1175, -0.3733, -0.4982 },
    },
    .spits = .{
        .tall = .{ 1.1424, 1.0418, 0.5475, 0.6499, 0.3826, 1.1013, 0.9415, 0.5929, 0.6734 },
        .off = .{ 0.0648, -0.0546, 0.0725, 0.0552, -0.0206, 0.0092, 0.0437, -0.0737, 0.0129 },
        .bow = .{ 0.3051, -0.2345, 0.3034, 0.1857, 0.3443, -0.1644, -0.4069, 0.3003, 0.3048 },
    },
});

pub const Side = enum { behind, before };

/// the half of its wall behind what fell, or the one before it, in its ink while it is whole
pub fn draw(pen: anytype, at: [2]f64, crown: Splash, side: Side, age: u32) void {
    if (age >= crown.life) return;
    const share = float(age + 1) / float(crown.life);
    const own = throws.getPtrConst(crown.throw);
    const swell = trig.sin(@min(1, share * 0.86 + 0.2) * std.math.pi);
    const up = number.power(0.7, swell);
    const left = 1 - share;
    const round = (7 + 7 * crown.size) * (0.72 + 0.42 * (1 - left * left * left));
    const tall = 17 * crown.size;

    var weave: Weave = undefined;
    weave.begin(.{ -round * 1.3 - 1, -tall * 1.6 - 8 }, .{ round * 1.3 + 1, round * 0.36 + 2 });
    const parts = 150;
    for (0..parts) |i| {
        const turn = float(i) / parts * std.math.tau;
        const across = trig.cos(turn);
        const down = trig.sin(turn);
        if ((down < 0) != (side == .behind)) continue;
        const place = float(i) / parts * spikes;
        const j: usize = @intFromFloat(place);
        const off = @abs(place - float(j) - 0.5 - own.off[j]) * 2;
        const edge = number.power(1.7, off / 0.8);
        const near: f64 = if (down < 0) 0.62 else 1;
        const spike = @max(0, 1 - edge) * 0.75 * own.tall[j] * (0.2 + 0.8 * @abs(down)) * near *
            (1 + crown.lean * across * 0.4);
        const rough = 0.6 + 0.4 * grain.soft(float(i) * 0.5, 3, @backingInt(crown.throw));
        const wall = 0.42 * (1 - share * 0.9) * rough;
        const high = tall * @max(wall * up, (wall + spike) * up);
        const cut = @max(0, share - 0.5) * 1.9;
        if (high < 1.2 and share > 0.4) continue;
        for (0..number.count_of(high) + 1) |v| {
            const step = float(v);
            if (step / @max(1, high) < cut) continue;
            const e = step / @max(1, tall);
            const curls = number.power(1.6, e / past_tall) * past_tall_opens;
            const opens = 1 + curls * (0.45 + share * 0.5);
            const bows = (crown.lean * 7 + own.bow[j] * 9 * e) * e * crown.size;
            const x = std.math.clamp(across * round * opens + bows, -round * 1.3, round * 1.3);
            const tone: Color = switch (side) {
                .behind => far: {
                    if (step > high - 2) break :far .sky;
                    break :far if (step < high * 0.4) .navy else .blue;
                },
                .before => near_one: {
                    if (step > high - 1.5 and spike > 0.3) break :near_one .snow;
                    const lit = step > high - 2 or across < -0.55 or off < 0.2;
                    if (lit) break :near_one .sky;
                    break :near_one if (v > 1) .blue else .navy;
                },
            };
            weave.put(x, down * round * 0.36 - step, tone, true);
        }
    }
    const lower = @as(f64, if (side == .before) 1 else 0);
    const shown: Shifted(@TypeOf(pen)) = .{ .pen = pen, .at = .{ at[0], at[1] + lower } };
    if (side == .before and share < 0.5)
        weave.lay(shown, shown, .ink, Weave.no_floor)
    else
        weave.lay(Nothing{}, shown, .ink, Weave.no_floor);
}

const Nothing = struct {
    pub fn put(_: @This(), _: f64, _: f64, _: Color) void {}
};

/// px round 0, 0 laid round `at`
pub fn Shifted(comptime Pen: type) type {
    return struct {
        pen: Pen,
        at: [2]f64,

        pub fn put(shifted: @This(), x: f64, y: f64, color: Color) void {
            shifted.pen.put(shifted.at[0] + x, shifted.at[1] + y, color);
        }
    };
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}
