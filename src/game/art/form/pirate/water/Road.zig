//! the black water his hat runs through in the dash: it closes behind him, two lips at the brim

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const number = @import("../../../base/number.zig");
const grain = @import("../../../base/grain.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const water_crown = @import("crown.zig");
const Color = palette.Color;

/// where it began, and the way it goes: of length 1
from: [2]f64,
way: [2]f64,
/// px it goes if nothing stops him
whole: f64,
/// px of it behind him at the end of each strip frame, `count` of them
gone: [most_frames]f32 = @splat(0),
count: u8 = 0,

const Road = @This();

pub const most_frames = 16;
/// strip frames till a place he went over is grass again, wet before that
const closes = 9;
pub const dries = 15;

// the round it is swept by, half as wide and as high as it lies
const round = [2]f64{ 9, 6.2 };
const beyond = 9;

pub fn length(road: *const Road) f64 {
    return if (road.count == 0) 0 else road.gone[road.count - 1];
}

/// `frame`: strip frames since it began
pub fn draw(road: *const Road, pen: anytype, frame: u32) void {
    const long = road.length();
    const across = [2]f64{ -road.way[1], road.way[0] };
    const lies = std.math.hypot(across[0] * round[0], across[1] * round[1]);
    const to = [2]f64{ road.from[0] + road.way[0] * long, road.from[1] + road.way[1] * long };
    const now = float(frame);

    const top: i32 = @intFromFloat(@floor(@min(road.from[1], to[1])) - beyond);
    const bottom: i32 = @intFromFloat(@ceil(@max(road.from[1], to[1])) + beyond);
    const left: i32 = @intFromFloat(@floor(@min(road.from[0], to[0])) - beyond);
    const right: i32 = @intFromFloat(@ceil(@max(road.from[0], to[0])) + beyond);
    const look: Look = .{ .road = road, .across = across, .lies = lies, .now = now };
    // its sheen lies level, whichever way he goes
    const drifts = if (road.way[0] < 0) -now else now;
    const steep = @abs(road.way[1]);
    const fine = [2]f64{ 0.35 + 0.35 * steep, 3 - 1.9 * steep };
    var y = top;
    while (y <= bottom) : (y += 1) {
        var x = left;
        while (x <= right) : (x += 1) switch (look.at(x, y)) {
            .none => {},
            .wet => pen.put(float(x), float(y), .green),
            .water => {
                const shown: Color = shown: {
                    if (look.at(x, y - 1) != .water) break :shown .ink;
                    if (look.at(x, y + 1) != .water) break :shown .blue;
                    const down = float(y) - road.from[1];
                    const slides = grain.soft(float(x) * fine[0] + drifts, down * fine[1], 5);
                    if (slides > 0.82) break :shown .sky;
                    break :shown if (slides > 0.52) .navy else .ink;
                };
                pen.put(float(x), float(y), shown);
            },
        };
    }
}

const Look = struct {
    road: *const Road,
    across: [2]f64,
    lies: f64,
    now: f64,

    const Is = enum { none, wet, water };

    fn at(look: Look, x: i32, y: i32) Is {
        const road = look.road;
        const off = [2]f64{ float(x) - road.from[0], float(y) - road.from[1] };
        const along = off[0] * road.way[0] + off[1] * road.way[1];
        const straight = off[0] * look.across[0] + off[1] * look.across[1];
        const age = look.now - (road.passed(along) orelse return .none);
        if (age >= dries) return .none;
        const place = along + road.from[0] * road.way[0] + road.from[1] * road.way[1];
        // up and down the field a straight one would stand there as a pole: each side tears by
        // itself, and it closes to puddles
        const steep = @abs(road.way[1]);
        const side: f64 = if (straight > 0) 12 * steep else 0;
        if (age < closes) {
            const share = age * (1.0 / @as(f64, closes));
            const rough = grain.soft(place * (0.6 - 0.3 * steep), 5 + side, 3) - 0.5;
            const torn = rough * 2.6 * (1 + steep);
            const parts = grain.soft(place * 0.3, 23, 9) * 7 * share * steep;
            const half = (6.2 * (1 - share * @sqrt(share)) + torn - parts) * look.lies / round[1];
            if (@abs(straight - 0.5) < half) return .water;
        }
        if (@abs(straight - 0.5) >= 5.5 * look.lies / round[1]) return .none;
        const spot: i32 = @intFromFloat(@floor(place / 2));
        const line: i32 = @intFromFloat(@round(straight));
        const dry = 0.62 - age * 0.04;
        return if (grain.at(spot + line, line, 7) < dry) .wet else .none;
    }
};

/// the frame he came by a place so far along it; null: he has not
pub fn passed(road: *const Road, along: f64) ?f64 {
    if (along < -0.5) return null;
    for (road.gone[0..road.count], 0..) |gone, frame| {
        if (gone + 0.5 >= along) return float(frame);
    }
    return null;
}

/// two lips of water, low at the bow: they rise along the brim, curl outward and tear. `side`: the
/// one behind his hat, the one before it
pub fn lips(way: [2]f64, pen: anytype, at: [2]f64, side: water_crown.Side, t: u32) void {
    var weave: Weave = undefined;
    weave.begin(.{ -22, -20 }, .{ 22, 12 });
    for ([2]f64{ -1, 1 }) |hand| for (0..17) |j| {
        const along = float(j);
        const lies = [2]f64{ (12 - along) / 12, hand * @min(6, 1.2 + along * 0.55) / 6 };
        const place = [2]f64{
            12 * (way[0] * lies[0] - way[1] * lies[1]),
            6 * (way[1] * lies[0] + way[0] * lies[1]) + 1,
        };
        if ((place[1] > 1) != (side == .before)) continue;
        const arch = trig.sin(@min(1, (along + 1.5) / 14) * std.math.pi);
        const rough = grain.soft(along * 0.9 + float(t) * 2.3, hand * 4 + 9, 4);
        const high = 5.2 * number.power(0.9, arch) * (0.7 + 0.6 * rough);
        if (j >= 14 and (j + t) % 2 == 0) continue;
        for (0..@max(1, number.count_of(high))) |up| {
            const v = float(up) / @max(1, high - 1);
            const x = place[0] - way[0] * number.half_even(v * 1.6);
            const y = place[1] + hand * way[0] * v - float(up);
            const crest = float(up) >= high - 1.3 and (j + t) % 4 != 0;
            const wall: Color = if (v > 0.45) .sky else .blue;
            weave.put(x, y, if (crest) .snow else wall, true);
        }
    };
    const shown: water_crown.Shifted(@TypeOf(pen)) = .{ .pen = pen, .at = at };
    const bare = struct {
        pub fn put(_: @This(), _: f64, _: f64, _: Color) void {}
    }{};
    if (side == .before)
        weave.lay(shown, shown, .ink, Weave.no_floor)
    else
        weave.lay(bare, shown, .ink, Weave.no_floor);
}

fn float(n: anytype) f64 {
    return @floatFromInt(n);
}
