//! what an eye of the Lure tears off itself as it flies: licks of water, of fire, of the dark

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const AlienShape = @import("../Shape.zig");

const Comet = @This();
const Color = palette.Color;

/// where the eye was, half a px a step, itself first at 0, 0
way: []const [2]f64,
level: u2,
/// frames of two ticks
clock: i32,
/// another one is in flight beside it
thin: bool = false,
/// it goes where the stick says, slowly
led: bool = false,

/// the longest way one is drawn along, in half px
pub const most = 84;
/// under so many places none is seen
pub const least = 20;

// a piece of the smear: the share of the way it takes, how far beside it, how thick
const Lick = struct {
    from: f64,
    to: f64,
    beside: [2]f64,
    thick: f64,
    side: f64,
    // it hangs on nothing, pointed at both ends
    loose: bool = false,
};

fn licks(comet: *const Comet, sways: f64) [4]Lick {
    const s = sways;
    if (comet.led and comet.level == 1) return .{
        .{ .from = 0.10, .to = 0.80 + s, .beside = .{ 4, 0.2 }, .thick = 1.4, .side = -1 },
        .{ .from = 0.14, .to = 0.44 - s, .beside = .{ 4, 3 }, .thick = 1.1, .side = 1 },
        .{
            .from = 0.60 + s,
            .to = 1,
            .beside = .{ 3, 0.6 },
            .thick = 0.95,
            .side = 1,
            .loose = true,
        },
        none,
    };
    var out: [4]Lick = if (comet.level < 3) .{
        .{ .from = 0.10, .to = 0.62 + s, .beside = .{ 4.2, 1.6 }, .thick = 1.35, .side = -1 },
        .{ .from = 0.14, .to = 0.48 - s, .beside = .{ 4, 2.6 }, .thick = 1.15, .side = 1 },
        .{ .from = 0.38 + s, .to = 0.78, .beside = .{ -0.3, 0.5 }, .thick = 1.3, .side = 1 },
        .{ .from = 0.74, .to = 1, .beside = .{ 1.1, 0.1 }, .thick = 0.9, .side = -1 },
    } else .{
        .{ .from = 0.08, .to = 0.76 + s, .beside = .{ 4.2, 3.4 }, .thick = 1.7, .side = -1 },
        .{ .from = 0.12, .to = 0.54 - s, .beside = .{ 4, 3.2 }, .thick = 1.4, .side = 1 },
        .{ .from = 0.40, .to = 0.72 + s, .beside = .{ 0.2, 0.6 }, .thick = 1.3, .side = 1 },
        .{ .from = 0.82, .to = 1, .beside = .{ 2.6, 0.8 }, .thick = 1, .side = -1 },
    };
    out[2].loose = true;
    out[3].loose = true;
    if (!comet.led) return out;
    // slow: one long lick, one short, the end hangs on nothing
    out[1].to = 0.36;
    out[2] = out[3];
    out[2].from = 0.78;
    out[3] = none;
    return out;
}
const none: Lick = .{ .from = 0, .to = 0, .beside = .{ 0, 0 }, .thick = 0, .side = 1 };

pub fn draw(comet: *const Comet, shape: *AlienShape) void {
    const way = comet.way;
    std.debug.assert(way.len > 1 and way.len <= most);
    const up: f64 = if (way[way.len - 1][0] < 0) -1 else 1;
    // up and down the field its licks close to one point behind it, else they stand like ears
    const far = way[@min(way.len - 1, 24)];
    const steep = 1.5 * @abs(far[1]) / @max(1e-9, trig.hypot(far[0], far[1])) - 0.4;
    const least_fold: f64 = if (comet.thin) 0.5 else 0;
    const folds = @max(least_fold, @min(1, steep));
    const flames = comet.level == 2 and !comet.thin;
    if (flames) for ([_]usize{ 2, 1, 0 }) |at| comet.flame(at, shape);
    const all = comet.licks(0.05 * trig.sin(@as(f64, @floatFromInt(comet.clock)) * 2.3));
    const shown: usize = if (comet.thin or way.len < 44) 2 else 4;
    var tips: Tips = undefined;
    tips.n = 0;
    for (all[0..shown]) |*one| {
        const end = if (one.loose) one.beside[1] else number.mix(one.beside[1], 0, folds);
        comet.lick(one, .{ up * one.side * one.beside[0], up * one.side * end }, &tips, shape);
    }
    shape.edge(comet.rim());
    // a tip runs out thin: the edge ends no piece in a knob
    for (tips.px[0..tips.n]) |px| if (shape.is_free(px[0], px[1])) {
        shape.put(px[0], px[1], comet.rim());
    };
}

fn rim(comet: *const Comet) Color {
    return switch (comet.level) {
        0 => unreachable,
        1 => .navy,
        2 => .wine,
        3 => .ink,
    };
}

const Tips = struct {
    px: [96][2]i32,
    n: usize,

    fn add(tips: *Tips, px: [2]i32) void {
        if (tips.n == tips.px.len) return;
        tips.px[tips.n] = px;
        tips.n += 1;
    }
};

// what one piece has drawn already: its first px stay
const Own = struct {
    rows: [side]u128,
    /// the rows it has come to so far, the last one past them
    used: [2]usize,

    const side = 128;

    fn begin(own: *Own) void {
        own.used = .{ 0, 0 };
    }

    fn opens(own: *Own, y: usize) *u128 {
        if (own.used[0] == own.used[1]) own.used = .{ y, y };
        while (own.used[0] > y) {
            own.used[0] -= 1;
            own.rows[own.used[0]] = 0;
        }
        while (own.used[1] <= y) : (own.used[1] += 1) own.rows[own.used[1]] = 0;
        return &own.rows[y];
    }

    fn takes(own: *Own, at: [2]i32) bool {
        const x = at[0] + side / 2;
        const y = at[1] + side / 2;
        if (x < 0 or x >= side or y < 0 or y >= side) return false;
        const bit = @as(u128, 1) << @intCast(x);
        const row = own.opens(@intCast(y));
        if (row.* & bit != 0) return false;
        row.* |= bit;
        return true;
    }

    fn has(own: *Own, at: [2]i32) bool {
        const x = at[0] + side / 2;
        const y = at[1] + side / 2;
        if (x < 0 or x >= side or y < 0 or y >= side) return true;
        return own.opens(@intCast(y)).* >> @intCast(x) & 1 != 0;
    }
};

// a torn piece along the way, from `off[0]` to `off[1]` px beside it
fn lick(comet: *const Comet, one: *const Lick, off: [2]f64, tips: *Tips, shape: *AlienShape) void {
    const way = comet.way;
    const whole = float(way.len);
    const from = number.count_of(whole * one.from);
    const to = number.count_of(whole * one.to);
    var line: [most][2]f64 = undefined;
    var n: usize = 0;
    for (from..@max(from, @min(way.len, to))) |i| {
        const a = way[i -| 3];
        const b = way[@min(way.len - 1, i + 3)];
        const along = [2]f64{ b[0] - a[0], b[1] - a[1] };
        const long = or_one(trig.hypot(along[0], along[1]));
        const gone = float(i - from) / @max(1, float(to) - float(from));
        const aside = number.mix(off[0], off[1], gone);
        line[n] = .{ way[i][0] + along[1] / long * aside, way[i][1] - along[0] / long * aside };
        n += 1;
    }
    if (n <= 3) return;
    const length = @max(1, float(n) / 2);
    const thick = one.thick * if (comet.thin) @as(f64, 0.7) else 1;
    var own: Own = undefined;
    own.begin();
    for (line[0..n], 0..) |middle, i| {
        const gone = float(i) / 2;
        const share = @min(1, gone / length);
        const half = if (one.loose)
            thick * number.power(1.4, trig.sin(std.math.pi * number.power(0.7, share))) - 0.1
        else
            thick * number.power(0.85, 1 - share) + 0.25;
        if (half <= 0) continue;
        const a = line[i -| 2];
        const b = line[@min(n - 1, i + 2)];
        const long = or_one(trig.hypot(b[0] - a[0], b[1] - a[1]));
        const across = [2]f64{ (b[1] - a[1]) / long, (a[0] - b[0]) / long };
        const runs_out = gone > length - 2.6 and length > 5;
        var j = -@ceil(half * 2);
        while (j <= @ceil(half * 2)) : (j += 1) {
            const v = j / 2;
            if (@abs(v) > half) continue;
            const at = px_of(.{ middle[0] + across[0] * v, middle[1] + across[1] * v });
            if (!own.takes(at)) continue;
            if (runs_out) {
                tips.add(at);
            } else shape.put(at[0], at[1], comet.tone(one, gone / length, v / half));
        }
    }
}

fn tone(comet: *const Comet, one: *const Lick, gone: f64, v: f64) Color {
    const along = number.mix(one.from, one.to, gone);
    const h = v * one.side;
    switch (comet.level) {
        0 => unreachable,
        1 => return if (along < 0.8 and h < 0.5) .sky else .blue,
        2 => {
            if (along < 0.45 and @abs(v) < 0.5) return .sand;
            return if (along < 0.7) .orange else .red;
        },
        3 => return if ((h < -0.35 and gone > 0.06) or gone > 0.84) .sand else .ink,
    }
}

// a tongue of fire that stands off its back
fn flame(comet: *const Comet, nth: usize, shape: *AlienShape) void {
    const share = ([_]f64{ 0.34, 0.52, 0.72 })[nth];
    const way = comet.way;
    const at = number.count_of(float(way.len) * share);
    const root = way[@min(way.len - 1, at)];
    const a = way[@min(way.len - 1, at + 6)];
    const b = way[@max(at, 1) - 1];
    const goes = trig.atan2(b[1] - a[1], b[0] - a[0]);
    const turned: f64 = if (trig.cos(goes) < 0) 152 else -152;
    const heading = goes + std.math.degreesToRadians(turned);
    const long = ([_]f64{ 6, 5.5, 4 })[nth] *
        (0.7 + 0.6 * number.noise(comet.clock, @intCast(nth), 7));
    const from = [2]f64{ root[0], root[1] - 3 + 3 * share };
    const turn = [2]f64{ trig.cos(heading), trig.sin(heading) };
    var own: Own = undefined;
    own.begin();
    for (0..number.count_of(long * 2)) |i| {
        const m = float(i) / @max(1, long * 2);
        const half = 1.7 * number.power(0.8, 1 - m);
        const x = from[0] + turn[0] * float(i) / 2;
        const y = from[1] + turn[1] * float(i) / 2 - 2.5 * m * m;
        for (0..7) |k| {
            const d = float(k) - 3;
            const wide = @abs(d) <= half and !own.has(px_of(.{ x, y + d }));
            if (!wide and d != 0) continue;
            const to = px_of(.{ x + d * @abs(turn[1]), y + d * @abs(turn[0]) });
            _ = own.takes(to);
            const hot = m < 0.4 and @abs(d) < 2;
            const cooler: Color = if (m < 0.75) .orange else .red;
            shape.put(to[0], to[1], if (hot) .sand else cooler);
        }
    }
}

fn px_of(at: [2]f64) [2]i32 {
    return .{ @intFromFloat(number.half_even(at[0])), @intFromFloat(number.half_even(at[1])) };
}

fn or_one(length: f64) f64 {
    return if (length == 0) 1 else length;
}

fn float(value: usize) f64 {
    return @floatFromInt(value);
}

/// `places` newest first into a way for `draw`, up to `long` px of it
pub fn resampled(places: []const [2]f64, long: f64, room: *[most][2]f64) [][2]f64 {
    room[0] = .{ 0, 0 };
    var n: usize = 1;
    var last = places[0];
    var gone: f64 = 0;
    for (places[1..]) |next| {
        var far = trig.hypot(next[0] - last[0], next[1] - last[1]);
        while (far >= 0.5 and gone < long and n < most) {
            for (&last, next) |*own, to| own.* += (to - own.*) * 0.5 / far;
            room[n] = .{ last[0] - places[0][0], last[1] - places[0][1] };
            n += 1;
            gone += 0.5;
            far = trig.hypot(next[0] - last[0], next[1] - last[1]);
        }
    }
    return room[0..n];
}
