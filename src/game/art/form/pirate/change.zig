//! his change, Goes Under: what the picked strip shows at each of its frames, in and back

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const water_crown = @import("water/crown.zig");
const at_him = @import("water/at_him.zig");
const Pool = @import("water/Pool.zig");
const Color = palette.Color;

/// strip frames he is held for, and till the last of it is gone
pub const into_frames = 36;
pub const back_frames = 26;
pub const into_gone = 57;
pub const back_gone = 36;

/// the water's own clock starts so many frames before him: its sheen as picked
const into_clock = 9;
const back_clock = 65;

pub const Man = union(enum) { lift: u1, hurt, roll: u4 };
pub const Body = union(enum) {
    man: Man,
    /// a frame of his own rising or drowning
    pirate: u8,
    under,
};

/// who is seen, how deep in the water he stands, how high over it he is, px
pub const Shown = struct { body: Body, depth: u8 = 0, up: u8 = 0 };

const into_man = [_]Shown{
    .{ .body = .{ .man = .{ .lift = 0 } } },
    .{ .body = .{ .man = .{ .lift = 0 } } },
    .{ .body = .{ .man = .{ .lift = 0 } } },
    .{ .body = .{ .man = .{ .lift = 0 } } },
    .{ .body = .{ .man = .{ .lift = 0 } } },
    .{ .body = .{ .man = .{ .lift = 0 } } },
    .{ .body = .{ .man = .{ .lift = 1 } }, .depth = 1 },
    .{ .body = .{ .man = .hurt }, .depth = 4 },
    .{ .body = .{ .man = .hurt }, .depth = 11 },
    .{ .body = .{ .man = .hurt }, .depth = 19 },
    .{ .body = .{ .man = .hurt }, .depth = 27 },
};
const rises_at = 22;
const rise_depths = [_]u8{ 21, 14, 17, 16, 16, 15, 11, 8, 4, 3, 2, 1, 0, 0 };
const drown_depths = [_]u8{ 0, 0, 0, 0, 2, 4, 7, 10, 13, 15, 16, 17, 15, 16, 20, 27 };
const back_man = [_]Shown{
    .{ .body = .{ .man = .{ .roll = 2 } }, .up = 9 },
    .{ .body = .{ .man = .{ .roll = 3 } }, .up = 14 },
    .{ .body = .{ .man = .{ .roll = 4 } }, .up = 9 },
    .{ .body = .{ .man = .{ .roll = 5 } } },
    .{ .body = .{ .man = .{ .roll = 5 } } },
    .{ .body = .{ .man = .{ .roll = 6 } } },
    .{ .body = .{ .man = .{ .roll = 5 } } },
    .{ .body = .{ .man = .{ .roll = 6 } } },
    .{ .body = .{ .man = .{ .roll = 7 } } },
    .{ .body = .{ .man = .{ .roll = 8 } } },
};

comptime {
    std.debug.assert(rises_at + rise_depths.len == into_frames);
    std.debug.assert(drown_depths.len + back_man.len == back_frames);
}

pub fn shown(way: Way, frame: usize) Shown {
    switch (way) {
        .into => {
            if (frame < into_man.len) return into_man[frame];
            if (frame < rises_at) return .{ .body = .under };
            const at = @min(frame, into_frames - 1) - rises_at;
            return .{ .body = .{ .pirate = @intCast(at) }, .depth = rise_depths[at] };
        },
        .back => {
            if (frame < drown_depths.len) return .{
                .body = .{ .pirate = @intCast(frame) },
                .depth = drown_depths[frame],
            };
            return back_man[@min(frame - drown_depths.len, back_man.len - 1)];
        },
    }
}

pub const Way = enum {
    into,
    back,

    pub fn gone(way: Way) u16 {
        return switch (way) {
            .into => into_gone,
            .back => back_gone,
        };
    }

    fn clock(way: Way) u32 {
        return switch (way) {
            .into => into_clock,
            .back => back_clock,
        };
    }
};

const deep = [2]f64{ 18, 6.4 };

fn pool_of(way: Way, frame: u32) Pool {
    const wide, const high = switch (way) {
        .into => switch (frame) {
            0 => .{ 0, 0 },
            1...6 => grows(.{ 0, 0 }, .{ 13, 4.6 }, both(float(frame) / 6)),
            7...9 => grows(.{ 13, 4.6 }, deep, out(float(frame - 6) / 3)),
            10...37 => deep,
            else => grows(deep, .{ 0, 0 }, both(@min(1, float(frame - 38) / 12))),
        },
        .back => switch (frame) {
            0 => .{ 0, 0 },
            1...5 => grows(.{ 0, 0 }, .{ 17, 6 }, out(float(frame) / 5)),
            6...16 => .{ 17, 6 },
            else => shuts: {
                const share = @min(1, float(frame - 16) / 4);
                break :shuts grows(.{ 17, 6 }, .{ 0, 0 }, share * share * share);
            },
        },
    };
    return .{ .wide = wide, .high = high };
}

fn grows(from: [2]f64, to: [2]f64, share: f64) [2]f64 {
    return .{ from[0] + (to[0] - from[0]) * share, from[1] + (to[1] - from[1]) * share };
}

const Ring = struct { frame: u8, at: f64 = 0, reach: f64 = 16 };
const into_rings = [_]Ring{
    .{ .frame = 8 },
    .{ .frame = 10 },
    .{ .frame = 17, .at = 2, .reach = 12 },
    .{ .frame = 22, .reach = 18 },
    .{ .frame = 32, .at = 4, .reach = 18 },
};
const back_rings = [_]Ring{
    .{ .frame = 3 }, .{ .frame = 7 }, .{ .frame = 11 }, .{ .frame = 14, .reach = 12 },
};

/// the water in the turf; `pen` lit by the hour, its green what the ground is in the shade
pub fn ground(way: Way, pen: anytype, feet: [2]f64, frame: u32) void {
    const rings: []const Ring = switch (way) {
        .into => &into_rings,
        .back => &back_rings,
    };
    var ripples: [into_rings.len]Pool.Ripple = undefined;
    var count: usize = 0;
    for (rings) |ring| {
        if (frame < ring.frame or frame - ring.frame >= Pool.Ripple.life) continue;
        const age = frame - ring.frame;
        ripples[count] = .{ .age = age, .at = ring.at, .reach = ring.reach };
        count += 1;
    }
    const at = [2]f64{ feet[0], feet[1] + 1 };
    pool_of(way, frame).draw(pen, at, way.clock() + frame, ripples[0..count]);
}

const Throw = struct { frame: u8, crown: water_crown.Splash };
const into_throws = [_]Throw{
    .{ .frame = 8, .crown = .{ .size = 0.5, .throw = .falls, .life = 8 } },
    .{ .frame = 27, .crown = .{ .size = 0.36, .throw = .rises, .life = 8 } },
};
const back_throws = [_]Throw{
    .{ .frame = 16, .crown = .{ .size = 0.62, .throw = .spits, .life = 6 } },
};

/// the wall of water thrown up round him: the half behind him, the half before
pub fn thrown(way: Way, pen: anytype, feet: [2]f64, frame: u32, side: water_crown.Side) void {
    const all: []const Throw = switch (way) {
        .into => &into_throws,
        .back => &back_throws,
    };
    for (all) |one| if (frame >= one.frame)
        water_crown.draw(pen, feet, one.crown, side, frame - one.frame);
}

/// places on him the water runs off
pub const brim = [_][2]i8{ .{ -12, -19 }, .{ 9, -18 }, .{ -5, -16 }, .{ 4, -15 } };
pub const coat = [_][2]i8{ .{ -9, -6 }, .{ -6, -3 }, .{ 7, -5 }, .{ 2, -3 } };
const back_of_man = [_][2]i8{ .{ -7, -7 }, .{ -3, -5 }, .{ 3, -6 } };

const into_streams = at_him.pour(&brim, 23, 6, false) ++ at_him.pour(&brim, 28, 14, true) ++
    at_him.pour(&coat, 30, 12, true);
const back_streams = at_him.pour(&back_of_man, 19, 9, false);

const Swell = struct { frame: u8, bubble: at_him.Bubble };
const swells = [_]Swell{
    .{ .frame = 17, .bubble = .{ .at = .{ -1, 1 }, .big = 2, .holds = 2 } },
    .{ .frame = 20, .bubble = .{ .at = .{ 7, 2 }, .big = 1, .holds = 2 } },
};
const hand_from = 11;
const hand_frames = [_]struct { at_him.Hand, f64 }{
    .{ .spread, 5 }, .{ .spread, 0 }, .{ .spread, 1 },
    .{ .spread, 0 }, .{ .shut, 1 },   .{ .shut, 6 },
};

/// what of the water is before him
pub fn over(way: Way, pen: anytype, feet: [2]f64, frame: u32) void {
    const t = way.clock() + frame;
    const depth = shown(way, frame).depth;
    if (way == .into) {
        for (swells) |swell| if (frame >= swell.frame) {
            var bubble = swell.bubble;
            for (&bubble.at, feet) |*at, foot| at.* += foot;
            at_him.bubble_up(pen, bubble, frame - swell.frame);
        };
        if (frame >= hand_from and frame < hand_from + hand_frames.len) {
            const hand, const gone = hand_frames[frame - hand_from];
            at_him.hand_up(pen, .{ feet[0] + 2, feet[1] + 1 }, hand, gone, t);
        }
        weed(pen, feet, frame);
    }
    const streams: []const at_him.Stream = switch (way) {
        .into => &into_streams,
        .back => &back_streams,
    };
    at_him.run_off(pen, feet, streams, .{ .depth = depth, .frame = frame, .clock = t });
}

const weed_from = 36;
const weed_hangs = 5;

// a strand off the sea's floor hangs at his brim, slides, falls; the grass takes it
fn weed(pen: anytype, feet: [2]f64, frame: u32) void {
    if (frame < weed_from) return;
    const age = frame - weed_from;
    const falls = age -| weed_hangs;
    const down = @min(18, @round(0.55 * float(falls * falls)));
    const lies = down >= 18;
    if (falls > 6 + 9) return;
    var strand: [16]struct { at: [2]f64, color: Color } = undefined;
    var count: usize = 0;
    if (!lies) {
        for (0..@max(2, 8 - @min(8, falls / 2))) |i| {
            const sways = trig.sin(float(i) * 0.9 + float(age) * 0.5) * (0.4 + float(i) * 0.12);
            const x = -13 + @round(sways);
            strand[count] = .{ .at = .{ x, -17 + down + float(i) }, .color = lit(i, .lime) };
            count += 1;
            if (i % 2 == 0) continue;
            const aside: f64 = if (i % 4 == 1) 1 else -1;
            strand[count] = .{ .at = .{ x + aside, -17 + down + float(i) }, .color = .green };
            count += 1;
        }
    } else {
        const left: i32 = 8 - @as(i32, @intCast(falls -| 6));
        for ([7]i8{ 0, 0, -1, -1, 0, 0, 1 }, 0..) |y, i| {
            if (@abs(@as(i32, @intCast(i)) - 3) >= left) continue;
            strand[count] = .{ .at = .{ -17 + float(i), float(y) + 1 }, .color = lit(i, .wine) };
            count += 1;
        }
    }
    for (strand[0..count]) |px| for ([_][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |by|
        pen.put(feet[0] + px.at[0] + by[0], feet[1] + px.at[1] + by[1], .ink);
    for (strand[0..count]) |px| pen.put(feet[0] + px.at[0], feet[1] + px.at[1], px.color);
}

fn lit(i: usize, third: Color) Color {
    return if (i % 3 != 0) .green else third;
}

fn both(share: f64) f64 {
    return share * share * (3 - 2 * share);
}

fn out(share: f64) f64 {
    const left = 1 - share;
    return 1 - left * left * left;
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}
