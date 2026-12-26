//! the ground broken: a sod on edge, one that flies, the grass laid down by a blow

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const Color = palette.Color;

/// strip frames: the trail's slabs 13, the hole's 22, others 30; it is there one more
pub const Slab = struct { way: f64, high: f64 = 8, life: u32 = 30 };

/// grass on top, earth on its side: it stands up, then sinks. `way` 1 or -1: it leans that way
pub fn slab(pen: anytype, at: [2]f64, how: Slab, age: u32, seed: u32) void {
    if (age > how.life or !cyborg_ink.has_earth(pen, at)) return;
    var rolls: number.Rolls = .init(seed);
    const wide = rolls.whole(3, 4);
    const lean = how.way * rolls.between(0.35, 0.75);
    var gaps: [20]f64 = undefined;
    for (&gaps) |*gap| gap.* = rolls.unit();
    const now = cyborg_ink.float(age);
    const sunk = (now - cyborg_ink.float(how.life) + 12) * (1.0 / 12.0);
    const jump: f64 = if (age > 1 and age < 5) 0.25 else 0;
    const up = how.high * (@min(1, (now + 1) * (1.0 / 3.0)) + jump) *
        (1 - number.power(1.5, sunk));
    const place: [2]f64 = .{ number.half_even(at[0]), number.half_even(at[1] + 1) };
    var weave: Weave = undefined;
    const reach = 7 + up;
    weave.begin(.{ place[0] - reach, place[1] - up - 2 }, .{ place[0] + reach, place[1] + 1 });
    const per_high = 0.3 / how.high;
    for (0..number.count_of(up) + 1) |j| {
        const row = cyborg_ink.float(j);
        const half = cyborg_ink.float(wide) * (1 - row * per_high) + (gaps[j * 3 % 20] - 0.5) * 2;
        var i = -wide;
        while (i <= wide) : (i += 1) {
            const across = cyborg_ink.float(i);
            if (@abs(across) > half) continue;
            const out = across * how.way;
            const roll = gaps[@intCast(@mod(i + 6, 20))];
            const chip = gaps[@intCast(@mod(i + @as(i32, @intCast(j)), 20))];
            var color: Color = if (out < half * 0.4) .rust else .wine;
            if (out < -half * 0.3 and chip < 0.7) color = .orange;
            const grass = row > up - @as(f64, if (out < 0) 2 else 3);
            if (grass) color = if (roll < 0.4) .lime else .green;
            const x = place[0] + number.half_even(across + lean * row);
            weave.put(x, place[1] - row, color, false);
        }
    }
    const light = cyborg_ink.in_light(pen, &.{});
    weave.lay(light, light, .ink, Weave.no_floor);
}

/// how a piece is thrown, px a frame; `lies`: strip frames it is there once it is down
pub const Flight = struct {
    up: f64,
    // on the field, and up
    speed: [2]f64,
    rise: f64,
    lies: u32 = 25,
};

/// a torn sod in the air, grass above, earth below: it turns, lies, is eaten from its rim
/// `half`: 2 to 5 px to each side. `steps`: frames since it was thrown, 1 on the frame it is thrown
/// in. false: it is gone
pub fn sod(pen: anytype, at: [2]f64, half: u8, how: Flight, steps: u32, seed: u32) bool {
    var rolls: number.Rolls = .init(seed);
    const torn = rolls.between(0, 9);
    const spin: f64 = if (rolls.unit() < 0.5) -0.09 else 0.09;
    const h = cyborg_ink.float(half);
    const shape_seed: u32 = @intFromFloat(number.half_even(torn * 7));
    const earth_seed: u32 = @intFromFloat(number.half_even(torn * 9));
    const per: [2]f64 = .{ 1 / (h + 0.6), 1 / (h * 0.62) };
    var piece: Piece = .{};
    for (&piece.px, 0..) |*line, row| for (line, 0..) |*color, column| {
        const p = @as(i32, @intCast(column)) - Piece.middle;
        const q = @as(i32, @intCast(row)) - Piece.middle;
        if (@abs(q) > half) continue;
        const x = cyborg_ink.float(p) * per[0];
        const y = cyborg_ink.float(q) * per[1];
        if (x * x + y * y + (number.noise(p, q, shape_seed) - 0.5) * 0.9 >= 1) continue;
        const light = number.noise(p + 9, q + 9, earth_seed) > 0.4;
        const earth: Color = if (light) .rust else .wine;
        color.* = if (cyborg_ink.float(q) < -h * 0.2) .lime else earth;
    };
    piece.edge();
    return piece.draw(pen, at, how, .{ .gravity = sod_gravity, .spin = spin }, steps);
}

/// a weed torn out with it, green for itself; `which` of them: 1, 3, 5 out of a hole
pub fn weed(pen: anytype, at: [2]f64, which: u32, how: Flight, steps: u32) bool {
    var piece: Piece = .{};
    for (0..5 + which % 3) |j| {
        const bow = trig.sin(cyborg_ink.float(j) * 0.9 + cyborg_ink.float(which)) * 1.3;
        const row: usize = @intCast(Piece.middle + Weave.px_of(bow));
        piece.px[row][Piece.middle + j] = .green;
        piece.px[row + 1][Piece.middle + j] = .navy;
    }
    return piece.draw(pen, at, how, .{ .gravity = 0.24, .spin = 0.1 }, steps);
}

/// the three sods a column of earth tears out with it, or the grass under them while they fly
pub fn torn_out(
    pen: anytype,
    at: [2]f64,
    what: enum { sods, shades },
    age: u32,
    seed: u32,
) void {
    if (!cyborg_ink.has_earth(pen, at)) return;
    for ([_]f64{ -1.3, 0.6, 1.2 }, 0..) |side, i| {
        const half: u8 = if (side > 0) 3 else 2;
        const from: [2]f64 = .{ at[0] + side * 6, at[1] + 1 };
        const how: Flight = .{
            .up = 6,
            .speed = .{ side * 1.9, 0.3 },
            .rise = 3.6 + 0.8 * @mod(side, 2),
        };
        switch (what) {
            .sods => _ = sod(pen, from, half, how, age + 1, crumbs.part_seed(seed, @intCast(i))),
            .shades => shade(pen, from, half, how, age + 1),
        }
    }
}

const sod_gravity = 0.3;

// the grass under a sod while it is in the air
fn shade(on: anytype, at: [2]f64, half: u8, how: Flight, steps: u32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const flown: Flown = .after(at, how, .{ .gravity = sod_gravity, .spin = 0 }, steps);
    if (flown.down or flown.up >= 40) return;
    const x = number.half_even(flown.at[0]);
    const y = number.half_even(flown.at[1]);
    for ([_]i32{ 1, 0, 1, 3 }, 0..) |inset, row| {
        const reach = @as(i32, half) + 1 - inset;
        var i = -reach;
        while (i <= reach) : (i += 1)
            pen.put(x + cyborg_ink.float(i), y + cyborg_ink.float(row) - 1, .green);
    }
}

const Turns = struct { gravity: f64, spin: f64 };

// where it is so many frames after it was thrown
const Flown = struct {
    at: [2]f64,
    up: f64,
    spin: f64,
    steps: u32 = 0,
    down: bool = false,

    fn after(at: [2]f64, how: Flight, turns: Turns, steps: u32) Flown {
        var flown: Flown = .{ .at = at, .up = how.up, .spin = turns.spin };
        var speed = how.speed;
        var rise = how.rise;
        while (flown.steps < steps) {
            flown.steps += 1;
            for (&flown.at, speed) |*to, go| to.* += go;
            flown.up += rise;
            rise -= turns.gravity;
            if (flown.up > 0 or rise >= 0) continue;
            flown.up = 0;
            flown.down = rise >= -1.4;
            if (flown.down) break;
            rise *= -0.3;
            for (&speed) |*go| go.* *= 0.5;
            flown.spin *= 0.5;
        }
        return flown;
    }
};

// what turns over as it flies, by quarters
const Piece = struct {
    px: [side][side]Color = @splat(@splat(.clear)),

    const middle = 7;
    const side = 2 * middle + 1;
    // ink round it
    fn edge(piece: *Piece) void {
        const bare = piece.px;
        for (&piece.px, 0..) |*line, y| for (line, 0..) |*color, x| {
            if (color.* != .clear) continue;
            const beside = (x > 0 and bare[y][x - 1] != .clear) or
                (x + 1 < side and bare[y][x + 1] != .clear);
            const upright = (y > 0 and bare[y - 1][x] != .clear) or
                (y + 1 < side and bare[y + 1][x] != .clear);
            if (beside or upright) color.* = .ink;
        };
    }

    fn draw(
        piece: *Piece,
        on: anytype,
        at: [2]f64,
        how: Flight,
        turns: Turns,
        steps: u32,
    ) bool {
        const flown: Flown = .after(at, how, turns, steps);
        const lain = cyborg_ink.float(steps - flown.steps);
        const eaten = (lain - cyborg_ink.float(how.lies) + 12) * (1.0 / 12.0);
        if (eaten >= 1) return false;
        if (eaten > 0) piece.eat(eaten);
        const turned: i32 = @intFromFloat(cyborg_ink.float(flown.steps) * flown.spin);
        const quarter: u2 = @intCast(@mod(turned, 4));
        // down it lies on its lowest px
        const x = number.half_even(flown.at[0]);
        const y = number.half_even(flown.at[1]) - number.half_even(flown.up) -
            cyborg_ink.float(if (flown.down) piece.lowest(quarter) else 0);
        const pen = cyborg_ink.in_light(on, &.{});
        for (&piece.px, 0..) |*line, row| for (line, 0..) |color, column| {
            if (color == .clear) continue;
            const p = @as(i32, @intCast(column)) - middle;
            const q = @as(i32, @intCast(row)) - middle;
            const seen = turn(quarter, p, q);
            pen.put(x + cyborg_ink.float(seen[0]), y + cyborg_ink.float(seen[1]), color);
        };
        return true;
    }

    fn eat(piece: *Piece, share: f64) void {
        for (&piece.px, 0..) |*line, row| for (line, 0..) |*color, column| {
            const p = @as(i32, @intCast(column)) - middle;
            const q = @as(i32, @intCast(row)) - middle;
            if (number.noise(p, q, 3) <= share) color.* = .clear;
        };
    }

    fn turn(quarter: u2, p: i32, q: i32) [2]i32 {
        return switch (quarter) {
            0 => .{ p, q },
            1 => .{ -q, p },
            2 => .{ -p, -q },
            3 => .{ q, -p },
        };
    }

    fn lowest(piece: *const Piece, quarter: u2) i32 {
        var low: i32 = -middle;
        for (&piece.px, 0..) |*line, row| for (line, 0..) |color, column| {
            if (color == .clear) continue;
            const p = @as(i32, @intCast(column)) - middle;
            low = @max(low, turn(quarter, p, @as(i32, @intCast(row)) - middle)[1]);
        };
        return low;
    }
};

/// strip frames
pub const dust_life = 8;

/// grass and earth swept off low, torn from its foot; `way` 1: it goes to the left of `at`
pub fn dust(on: anytype, at: [2]f64, size: f64, way: f64, age: u32, seed: u32) void {
    if (age >= dust_life or !cyborg_ink.has_earth(on, at)) return;
    const pen = cyborg_ink.in_light(on, &.{});
    var rolls: number.Rolls = .init(seed);
    const torn = rolls.below(99);
    const gone = cyborg_ink.float(age) * (1.0 / @as(f64, dust_life));
    const long = size * 1.5;
    const per_long = 1 / long;
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]) - number.half_even(gone * 2);
    for (0..number.count_of(long * (0.5 + 0.7 * gone))) |column| {
        const out = cyborg_ink.float(column);
        const share = out * per_long;
        if (share <= gone * 0.9 - 0.1) continue;
        const swell = trig.sin(@min(1, share + 0.12) * std.math.pi);
        const high = size * 0.55 * swell * (1 - gone * 0.5);
        const across = number.half_even(way * (-3 - out - gone * 6));
        for (0..number.count_of(high) + 1) |row| {
            const up = cyborg_ink.float(row);
            const cell: i32 = @intCast(column + torn);
            if (number.soft_noise(cell, @intCast(row * 2), torn) <= gone * 0.85) continue;
            const low: Color = if (up > high * 0.35) .orange else .rust;
            pen.put(x + across, y - up, if (up > high - 1.2) .sand else low);
        }
    }
}

/// strip frames the grass lies for
pub const shock_life = 8;

/// torn short strokes that run out, never a ring; `far` px. `tone` lights them at first
pub fn shock(pen: anytype, at: [2]f64, far: f64, tone: Color, age: u32, seed: u32) void {
    if (age >= shock_life) return;
    const light = cyborg_ink.in_light(pen, &.{});
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    const gone = (cyborg_ink.float(age) + 1) * (1.0 / @as(f64, shock_life));
    const out = 1 - number.power(2.2, 1 - gone);
    var rolls: number.Rolls = .init(seed);
    for (0..20) |_| {
        const aim = rolls.between(0, std.math.tau);
        const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) * 0.45 };
        const head = far * rolls.between(0.6, 1.1) * out;
        const long = cyborg_ink.float(rolls.whole(4, 8));
        for (0..number.count_of(long * (1 - gone * 0.6))) |i| {
            const step = cyborg_ink.float(i);
            const front = gone < 0.5 and step < long * 0.5;
            const old: Color = if (gone < 0.75) .sand else .green;
            const color = if (front) tone else old;
            light.put(
                x + number.half_even(along[0] * (head - step)),
                y + number.half_even(along[1] * (head - step)),
                color,
            );
        }
    }
}

test "clods: what flies has its shade, what lies has none" {
    const t = std.testing;
    var last: u64 = 1;
    for (0..60) |age| {
        var sum: u64 = 0;
        torn_out(PxSum{ .sum = &sum }, .{ 40, 60 }, .shades, @intCast(age), 5);
        try t.expect(sum != last or age > 30);
        if (age == 0) try t.expect(sum != 0);
        if (age > 56) try t.expectEqual(0, sum);
        last = sum;
    }
}

test "clods: they keep the px compared with the picked strips' own drawing, gone at their end" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    for (0..4) |seed| {
        for (0..31) |age| slab(pen, .{ 40, 60 }, .{ .way = -1 }, @intCast(age), @intCast(seed));
        for (0..8) |age| shock(pen, .{ 40, 60 }, 36, .snow, @intCast(age), @intCast(seed));
        for (0..8) |age| dust(pen, .{ 40, 60 }, 7, 1, @intCast(age), @intCast(seed));
        var steps: u32 = 1;
        const thrown: Flight = .{ .up = 6, .speed = .{ 1.1, 0.3 }, .rise = 3.6 };
        while (sod(pen, .{ 40, 60 }, 3, thrown, steps, @intCast(seed))) steps += 1;
        try t.expect(steps > 40 and steps < 80);
        const so_far = sum;
        slab(pen, .{ 40, 60 }, .{ .way = 1 }, 31, 3);
        shock(pen, .{ 40, 60 }, 36, .snow, 8, 3);
        dust(pen, .{ 40, 60 }, 7, 1, dust_life, 3);
        try t.expectEqual(so_far, sum);
    }
    try t.expectEqual(@as(u64, 16578604948965764992), sum);
}
