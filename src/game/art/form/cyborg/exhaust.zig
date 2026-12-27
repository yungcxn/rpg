//! his exhausts breathe: motes drawn in on bowed ways, mouths that light up, a long breath of soot

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// frames a slice of the plume hangs there
pub const slice_life = 17;

/// what runs in to the mouths, `frame` frames after the breath began and before it goes out
pub const Drawn = struct {
    frame: usize,
    seed: usize,
    motes: usize,
    /// frames it draws in
    in: usize,
    /// body 3's trail longer
    long: bool,
};

pub fn draw_in(pen: anytype, mouths: []const [2]f64, how: Drawn) void {
    for (0..how.motes) |nth| {
        const roll = Roll{ .seed = how.seed, .nth = nth };
        const begins = @round(float(nth) * float(how.in - 5) / 8 * roll.between(0, 0.7, 1.2));
        const life = @floor(roll.between(1, 6, 10));
        const age = float(how.frame) - begins;
        if (age < 0 or age >= life) continue;
        const side: f64 = if (roll.between(2, 0, 1) < 0.5) -1 else 1;
        const way: Way = .{
            .mouth = mouths[nth % mouths.len],
            // from above and both sides, never out of the ground
            .aim = roll.between(3, -0.98, -0.1) * std.math.pi,
            .far = roll.between(4, 11, 19),
            .bow = side * roll.between(5, 3, 6),
        };
        const share = age / life;
        const head = way.at(share);
        const next = way.at(@min(1, share + 0.02));
        const step = [2]f64{ next[0] - head[0], next[1] - head[1] };
        const long = @max(1e-6, trig.hypot(step[0], step[1]));
        const burns: usize = if (how.long) 3 else 2;
        const tip: Color = if (share > 0.5) .snow else .sand;
        const trail: usize = @intFromFloat(@round(1.5 + 3.5 * share));
        for (0..trail) |back| {
            const tail: Color = if (back < burns) .orange else .rust;
            const color = if (back == 0) tip else tail;
            const off = float(back) / long;
            pen.put(near(head[0] - step[0] * off), near(head[1] - step[1] * off), color);
        }
    }
}

const Way = struct {
    mouth: [2]f64,
    aim: f64,
    far: f64,
    bow: f64,

    // slow far out, fast into the mouth
    fn at(way: Way, share: f64) [2]f64 {
        const gone = share * share;
        const left = way.far * (1 - gone);
        const aside = trig.sin(gone * std.math.pi) * way.bow;
        const cos = trig.cos(way.aim);
        const sin = trig.sin(way.aim);
        return .{
            way.mouth[0] + cos * left - sin * aside,
            way.mouth[1] - 1 + sin * left * 0.8 + cos * aside,
        };
    }
};

const Roll = struct {
    seed: usize,
    nth: usize,

    fn between(roll: Roll, what: usize, low: f64, high: f64) f64 {
        return low + (high - low) * noise(roll.nth * 7 + what, roll.seed * 13 + 5);
    }
};

/// full: the mouth lights up
pub fn glow(pen: anytype, mouth: [2]f64) void {
    const px = [_]struct { f64, f64, Color }{
        .{ 0, 0, .snow },    .{ 1, 0, .sand },    .{ 0, -1, .sand },
        .{ -1, 0, .orange }, .{ 1, -1, .orange },
    };
    for (px) |dot| pen.put(mouth[0] + dot[0], mouth[1] - 1 + dot[1], dot[2]);
}

/// a slice of the breath: a ball that rises, slows and widens
pub const Ball = struct { at: [2]f64, r: f64 };

/// where the slice let go at `from` is `age` frames later, `nth` of `count`
pub fn ball(from: [2]f64, drift: f64, age: usize, nth: usize, count: usize, big: f64) Ball {
    const t = float(age);
    const old = t / slice_life;
    // the breath swells and thins out again
    const full = @sqrt(trig.sin(float(nth + 1) / float(count + 1) * std.math.pi));
    const sway = trig.sin(float(nth) * 3.5 + t * 0.25) * old * 2.2;
    return .{
        .at = .{
            from[0] + drift * slowed(0.85, age) + wind * t * 0.7 + sway,
            from[1] - 1 - 1.9 * slowed(0.88, age),
        },
        .r = (1.5 + 3.3 * widened[@min(age, slice_life)]) * (0.55 + 0.45 * full) * big,
    };
}

pub fn between_balls(a: Ball, b: Ball, share: f64) Ball {
    return .{
        .at = .{ between(a.at[0], b.at[0], share), between(a.at[1], b.at[1], share) },
        .r = between(a.r, b.r, share),
    };
}

const wind = -0.16;

// how far a slice has spread by its age
const widened = blk: {
    @setEvalBranchQuota(20_000);
    var out: [slice_life + 1]f64 = undefined;
    for (&out, 0..) |*to, age| to.* = std.math.pow(f64, float(age) / slice_life, 0.8);
    break :blk out;
};

// what a px a frame comes to in `age` frames if each keeps `share` of the last one's
fn slowed(comptime share: f64, age: usize) f64 {
    const sums = comptime blk: {
        var out: [slice_life + 1]f64 = undefined;
        var left: f64 = 1;
        var sum: f64 = 0;
        for (&out) |*to| {
            to.* = sum;
            sum += left;
            left *= share;
        }
        break :blk out;
    };
    return sums[@min(age, slice_life)];
}

/// balls melted into one shape: bitten from the middle of its life on, each roll lit by itself
pub const Soot = struct {
    // how deep a px lies in it, 0: not in it; only what `used` spans holds
    deep: [rows][columns]u16 = undefined,
    corner: [2]i32 = undefined,
    // columns and rows from the corner on, a clear px past the last ball
    used: [2]usize = undefined,

    // a dash up or aside carries him 66 px while he lets go
    pub const columns = 128;
    pub const rows = 112;
    // fewer px than this hang together: none of them is drawn, never a lone px
    const least = 5;
    // beside a px's depth: its crumb or cloud is counted
    const seen: u16 = 256;

    /// `old` 0 to 1: the share of the whole breath's life
    pub fn draw(
        soot: *Soot,
        pen: anytype,
        balls: []const Ball,
        old: f64,
        tick: usize,
        seed: usize,
    ) void {
        if (balls.len == 0) return;
        soot.melt(balls);
        const bites = @max(0, (old - 0.5) * 1.9);
        if (bites > 0) soot.bite(bites, seed);
        soot.drop_crumbs();
        const later = if (old < 0.65) cooler else thin;
        soot.shade(pen, if (old < 0.35) fresh else later, tick, seed);
    }

    // rim and shade, body, light
    const fresh = [3]Color{ .ink, .navy, .purple };
    const cooler = [3]Color{ .navy, .purple, .blue };
    const thin = [3]Color{ .navy, .blue, .sky };
    // it lies flatter than a ball
    const flat = 1.12;

    fn melt(soot: *Soot, balls: []const Ball) void {
        var low: [2]f64 = balls[0].at;
        var high: [2]f64 = balls[0].at;
        for (balls) |own| {
            low = .{ @min(low[0], own.at[0] - own.r), @min(low[1], own.at[1] - own.r) };
            high = .{ @max(high[0], own.at[0] + own.r), @max(high[1], own.at[1] + own.r) };
        }
        soot.corner = .{ to_int(low[0]) - 2, to_int(low[1]) - 2 };
        const across: usize = @intCast(to_int(high[0]) - soot.corner[0] + 4);
        const down: usize = @intCast(to_int(high[1]) - soot.corner[1] + 4);
        soot.used = .{ @min(across, columns), @min(down, rows) };
        // down the columns: along the rows it is a memset each
        for (0..soot.used[0]) |column| {
            for (soot.deep[0..soot.used[1]]) |*line| line[column] = 0;
        }
        for (balls) |own| {
            const x = own.at[0] - @as(f64, @floatFromInt(soot.corner[0]));
            const y = own.at[1] - @as(f64, @floatFromInt(soot.corner[1]));
            const top: usize = @intFromFloat(@max(1, @floor(y - own.r)));
            const left: usize = @intFromFloat(@max(1, @floor(x - own.r)));
            const under: usize = @intFromFloat(@max(0, @ceil(y + own.r) + 1));
            const right: usize = @intFromFloat(@max(0, @ceil(x + own.r) + 1));
            for (top..@max(top, @min(under, rows - 1))) |row| {
                const line = &soot.deep[row];
                const dy = (float(row) - y) * flat;
                for (left..@max(left, @min(right, columns - 1))) |column| {
                    const dx = float(column) - x;
                    const far = @sqrt(dx * dx + dy * dy) / own.r;
                    if (far > 1) continue;
                    line[column] = @max(line[column], 1 + @as(u16, @intFromFloat((1 - far) * 254)));
                }
            }
        }
    }

    fn bite(soot: *Soot, bites: f64, seed: usize) void {
        const wide, const high = soot.used;
        for (soot.deep[0..high], 0..) |*line, row| for (line[0..wide], 0..) |*deep, column| {
            if (deep.* == 0) continue;
            const at = soot.world(column, row);
            const holds = cloudy(at[0], at[1], 2.2, seed) + 0.25 * float(deep.*) / 255;
            if (holds <= bites * 1.15) deep.* = 0;
        };
    }

    fn drop_crumbs(soot: *Soot) void {
        var queue: [rows * columns][2]u8 = undefined;
        for (1..soot.used[1] - 1) |row| for (1..soot.used[0] - 1) |column| {
            if (is_done(soot.deep[row][column])) continue;
            queue[0] = .{ @intCast(column), @intCast(row) };
            soot.deep[row][column] |= seen;
            var last: usize = 1;
            var next: usize = 0;
            while (next < last) : (next += 1) {
                const x, const y = queue[next];
                const beside = [2][2]u8{ .{ x + 1, y }, .{ x - 1, y } };
                const over_and_under = [2][2]u8{ .{ x, y - 1 }, .{ x, y + 1 } };
                for (beside ++ over_and_under) |side| {
                    const deep = &soot.deep[side[1]][side[0]];
                    if (is_done(deep.*)) continue;
                    deep.* |= seen;
                    queue[last] = side;
                    last += 1;
                }
            }
            if (last < least) for (queue[0..last]) |at| {
                soot.deep[at[1]][at[0]] = 0;
            };
        };
    }

    fn is_done(deep: u16) bool {
        return deep == 0 or deep & seen != 0;
    }

    // lit from the upper left, its rolls drift up through it
    fn shade(soot: *const Soot, pen: anytype, tones: [3]Color, tick: usize, seed: usize) void {
        for (1..soot.used[1] - 1) |row| for (1..soot.used[0] - 1) |column| {
            if (soot.deep[row][column] == 0) continue;
            const under = soot.deep[row + 1][column] != 0;
            const lit_rim = soot.deep[row - 1][column] == 0 or soot.deep[row][column - 1] == 0;
            const dark_rim = !under or soot.deep[row][column + 1] == 0;
            const at = soot.world(column, row);
            const roll = cloudy(at[0] * 1.3, at[1] * 0.55 + float(tick) * 0.8, 2.6, seed + 3);
            const inner = if (dark_rim) 0.6 else (roll - 0.5) * 1.3;
            const dark = if (lit_rim) -0.6 else inner;
            const body_or_light = if (dark < -0.3) tones[2] else tones[1];
            pen.put(at[0], at[1], if (dark > 0.34) tones[0] else body_or_light);
        };
    }

    fn world(soot: *const Soot, column: usize, row: usize) [2]f64 {
        return .{
            @floatFromInt(soot.corner[0] + @as(i32, @intCast(column))),
            @floatFromInt(soot.corner[1] + @as(i32, @intCast(row))),
        };
    }
};

// 0 to 1, soft from one spot to the next, a spot `wide` px
fn cloudy(x: f64, y: f64, wide: f64, seed: usize) f64 {
    const across = x / wide;
    const down = y / wide;
    const column = @floor(across);
    const row = @floor(down);
    const u = across - column;
    const v = down - row;
    const upper = between(spot(column, row, seed), spot(column + 1, row, seed), u);
    const lower = between(spot(column, row + 1, seed), spot(column + 1, row + 1, seed), u);
    return between(upper, lower, v);
}

fn spot(column: f64, row: f64, seed: usize) f64 {
    const x: u32 = @bitCast(to_int(column));
    const y: u32 = @bitCast(to_int(row));
    return noise(x +% seed * 7919, y);
}

fn between(from: f64, to: f64, share: f64) f64 {
    return from + (to - from) * share;
}

fn to_int(v: f64) i32 {
    return @intFromFloat(@floor(v));
}

fn near(v: f64) f64 {
    return @floor(v + 0.5);
}

const Tally = struct {
    n: usize = 0,
    low: [2]f64 = @splat(std.math.inf(f64)),
    high: [2]f64 = @splat(-std.math.inf(f64)),

    pub fn put(tally: *Tally, x: f64, y: f64, color: Color) void {
        std.debug.assert(color != .clear);
        tally.n += 1;
        tally.low = .{ @min(tally.low[0], x), @min(tally.low[1], y) };
        tally.high = .{ @max(tally.high[0], x), @max(tally.high[1], y) };
    }
};

test "exhaust: motes end at the mouth they run to, none is left as the breath is full" {
    const t = std.testing;
    const mouth = [2]f64{ 100, 60 };
    var most: usize = 0;
    for (0..40) |seed| for (0..17) |frame| {
        var tally: Tally = .{};
        const how: Drawn = .{ .frame = frame, .seed = seed, .motes = 8, .in = 17, .long = true };
        draw_in(&tally, &.{mouth}, how);
        most = @max(most, tally.n);
        if (tally.n == 0) continue;
        try t.expect(tally.low[0] > 78 and tally.high[0] < 122 and tally.high[1] < 68);
    };
    try t.expect(most >= 8);
    const way: Way = .{ .mouth = mouth, .aim = -1, .far = 15, .bow = 4 };
    try t.expectApproxEqAbs(mouth[0], way.at(1)[0], 1e-9);
}

test "exhaust: a breath widens as it climbs, gets holes, and is gone at its end" {
    const t = std.testing;
    var soot: Soot = .{};
    var sizes: [3]usize = undefined;
    for ([_]f64{ 0.2, 0.6, 0.99 }, &sizes, [_]usize{ 4, 10, 16 }) |old, *size, age| {
        var balls: [11]Ball = undefined;
        for (&balls, 0..) |*own, nth| own.* = ball(.{ 100, 60 }, 0, age, nth, 11, 1);
        var tally: Tally = .{};
        soot.draw(&tally, &balls, old, 0, 3);
        size.* = tally.n;
        if (tally.n > 0) try t.expect(tally.high[1] < 60);
    }
    try t.expect(sizes[1] > sizes[0] and sizes[2] < sizes[1] / 2);
}

test "exhaust: a lone small ball is a crumb and stays undrawn" {
    var soot: Soot = .{};
    var tally: Tally = .{};
    soot.draw(&tally, &.{.{ .at = .{ 20, 20 }, .r = 0.9 }}, 0.1, 0, 1);
    try std.testing.expectEqual(0, tally.n);
}
