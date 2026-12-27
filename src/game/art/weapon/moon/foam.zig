//! heads of foam side by side, no two alike: the lip of the low tide, the crest of the high one

const std = @import("std");
const quick = @import("engine:quick.zig");
const trig = @import("engine:trig.zig");
const Color = @import("palette").Color;
const grain = @import("../../base/grain.zig");
const Water = @import("Water.zig");

pub const Head = struct {
    /// px aside of the middle, its own size
    at: f64,
    wide: f64,
    /// when it falls, 0 first, 1 last
    falls: f64,
    /// px it hangs ahead of the others or behind them, -1 to 1
    hangs: f64,
};

const most = 32;

pub const Row = struct {
    heads: [most]Head,
    n: usize,

    pub fn all(row: *const Row) []const Head {
        return row.heads[0..row.n];
    }
};

/// heads of `least` to `largest` px across `half` px to each side, the outer ones smaller
pub fn across(row: *Row, half: f64, least: f64, largest: f64, seed: i32) void {
    row.n = 0;
    var at = least * 0.6 - half;
    while (at < half - least * 0.4 and row.n < most) : (row.n += 1) {
        const nth: i32 = @intCast(row.n * 4);
        const out = @abs(at / half);
        const wide = std.math.lerp(least, largest, chance(nth, seed)) *
            (1.15 - 0.75 * quick.pow_wide(out, 1.6));
        row.heads[row.n] = .{
            .at = at,
            .wide = wide,
            .falls = chance(nth + 1, seed),
            .hangs = 2 * chance(nth + 2, seed) - 1,
        };
        at += wide * (1 + 0.35 * chance(nth + 3, seed));
    }
}

fn chance(nth: i32, seed: i32) f64 {
    return grain.at(nth, seed, 77);
}

pub const Lump = struct {
    wide: f64,
    /// its height to its width
    flat: f64,
    colors: *const [3]Color,
    seed: i32,
    beat: f64,
};

pub const white = [3]Color{ .snow, .sky, .blue };
pub const veil = [3]Color{ .snow, .sky, .sky };

/// one head, round and torn, lit from above: it boils
pub fn lump(water: *Water, at: Water.Point, before: f64, seen: Lump) void {
    const reach = @ceil(seen.wide) + 1;
    const middle = [2]f64{
        @floatFromInt(Water.whole(at.x)), @floatFromInt(Water.whole(at.y)),
    };
    const seed: f64 = @floatFromInt(seen.seed);
    const ground = at.ground + before;
    var down = reach;
    while (down >= -reach) : (down -= 1) {
        const fall = down / seen.flat;
        var aside = -reach;
        while (aside <= reach) : (aside += 1) {
            const far = trig.hypot(aside, fall) / seen.wide;
            // no noise tears it further out or keeps it nearer in
            if (far > 1.3) continue;
            const spot = water.free(middle[0] + aside, middle[1] + down, ground) orelse continue;
            const torn = grain.soft(aside + seed * 7, down * 1.4 + seen.beat * 0.4, seen.seed);
            if (far + (torn - 0.5) * 0.6 > 1) continue;
            const boils = grain.soft(aside * 0.9 + seed, down * 0.9 + seen.beat * 0.5, 5);
            const shade = (fall * 0.85 + aside * 0.3) / seen.wide + (boils - 0.5) * 0.45;
            const tone = @as(usize, @intFromBool(shade >= 0.1)) + @intFromBool(shade >= 0.55);
            water.put(spot, seen.colors[tone], false);
        }
    }
}

test "the heads lie side by side over its whole width and never run out of room" {
    const t = std.testing;
    for ([_]f64{ 13, 25, 29, 48 }) |half| for (0..40) |seed| {
        var row: Row = undefined;
        across(&row, half, 3.5, 6.5, @intCast(seed));
        try t.expect(row.n > 3 and row.n < most);
        try t.expect(row.all()[0].at < -0.7 * half);
        const last = row.all()[row.n - 1];
        try t.expect(last.at + last.wide > 0.8 * half);
    };
}
