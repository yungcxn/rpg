//! the Shard's loose scales, px by px: one stroke, and the smear, motes, schools and shapes of it

// the rules: agent/workfiles/art/alien/game/shardpen_moves.py; their cases: test_scales.txt;
// degrees, y down, a frame is two ticks; all is drawn into a AlienShape and inked once
const std = @import("std");
const tau = std.math.tau;
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const palette = @import("palette");
const form_pack = @import("form_pack");
const stored = @import("../../base/stored.zig");
const Mask = @import("Mask.zig");
const AlienShape = @import("Shape.zig");

const deg = std.math.pi / 180.0;

fn around(angle: f64) [2]f64 {
    return .{ trig.cos(angle * deg), trig.sin(angle * deg) };
}

fn angle_of(x: f64, y: f64) f64 {
    return trig.atan2(y, x) / deg;
}

fn nearest(value: f64) i32 {
    return @intFromFloat(@floor(value + 0.5));
}

fn even(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

fn float(value: anytype) f64 {
    return @floatFromInt(value);
}

pub fn eased(share: f64) f64 {
    return share * share * (3 - 2 * share);
}

/// one scale: a sickle with its point ahead; `turn`, radians, how far it has turned over
const Scale = struct { at: [2]f64, angle: f64, long: f64, turn: f64, wide: f64 };

pub fn scale(shape: *AlienShape, own: Scale) void {
    const u, const v = around(own.angle);
    const shown = trig.cos(own.turn);
    const half = own.wide * @abs(shown);
    const steps = number.count_of(own.long * 2);
    const share_a_step = 1 / float(steps);
    for (0..steps + 1) |i| {
        const k = float(i) * share_a_step;
        const along = (k - 0.5) * own.long;
        const fat = trig.sin(std.math.pi * @min(1, 0.22 + k * 0.85));
        const edge = half * number.power(0.8, fat);
        const bow: f64 = if (own.long > 4) -1.1 * trig.sin(std.math.pi * k) else 0;
        var q = -edge;
        while (q <= edge + 0.01) : (q += 0.5) {
            const front: palette.Color = if (q <= 0 and k > 0.3) .sky else .blue;
            const back: palette.Color = if (q <= 0) .blue else .navy;
            const side = if (shown > 0) front else back;
            const glints = half < 0.5 or k > 0.84 and shown > 0;
            const color = if (glints) .snow else side;
            shape.put(
                nearest(own.at[0] + u * along - v * (q + bow)),
                nearest(own.at[1] + v * along + u * (q + bow)),
                color,
            );
        }
    }
}

/// a place of the blade in a frame: its root round his feet, its angle and length, does it strike
pub const Blade = struct { root: [2]f64, angle: f64, long: f64, strikes: bool };
/// places of the blade the smear is made of
pub const smear_places = 7;
const smear_age = 5;
const smear_most = 400;
const row_px = 4.2;

/// what its blow leaves in the air, `from` the world's px his feet stand on, `way` oldest first;
/// both pictures clean before it, `over` gets its bright head
pub fn smear(
    shape: *AlienShape,
    over: *AlienShape,
    way: []const Blade,
    level: u2,
    from: f64,
    clock: f64,
    past_his_feet: bool,
) void {
    var was: ?i32 = null;
    // the scenes drew it from the front a whole scene higher: its rows are picked there
    const scene: f64 = if (past_his_feet) -84 * 0.5 else 0;
    for (way[0..way.len -| 1], way[@min(1, way.len)..], 1..) |*before, *now, nth| {
        if (!now.strikes) continue;
        const turned = now.angle - before.angle;
        const moved = [2]f64{ now.root[0] - before.root[0], now.root[1] - before.root[1] };
        const arc = @abs(turned) * deg * now.long;
        const steps = @min(smear_most, @max(2, number.half_even(@max(
            arc / 0.8,
            trig.hypot(moved[0], moved[1]) / 1.5,
        ))));
        const share_a_step = 1 / steps;
        var step: f64 = 1;
        while (step <= steps) : (step += 1) {
            const q = step * share_a_step;
            const age = (float(way.len - nth) - q) * (1.0 / @as(comptime_float, smear_age));
            if (age >= 1) continue;
            const long = number.mix(before.long, now.long, q);
            const angle = number.mix(before.angle, now.angle, q);
            const root = [2]f64{
                number.mix(before.root[0], now.root[0], q),
                number.mix(before.root[1], now.root[1], q),
            };
            const u, const v = around(angle);
            if (age < 0.13 and @abs(turned) > 4) crescent(over, root, .{ u, v }, long, age);
            const row: i32 = @intFromFloat(@floor(
                (angle * deg * long + from + root[0] + root[1] * 0.5 + scene) * (1.0 / row_px),
            ));
            if (row == was) continue;
            was = row;
            const goes = [2]f64{
                -v * long * turned * deg + moved[0],
                u * long * turned * deg + moved[1],
            };
            const along = if (@abs(goes[0]) + @abs(goes[1]) > 0.5)
                angle_of(goes[0], goes[1])
            else
                angle;
            const lean: f64 = if (turned >= 0) -8 else 8;
            for (2..8) |j| {
                const k = float(j) * (1.0 / 7.5);
                const e = number.noise(row, @intCast(j), 3);
                const out = long * (k + 0.12);
                if (out < 7 or e < age * 1.15 - 0.05 + (1 - k) * 0.42) continue;
                scale(shape, .{
                    .at = .{
                        root[0] + u * out - goes[0] * 0.1 * age,
                        root[1] + v * out - goes[1] * 0.1 * age,
                    },
                    .angle = along + (e - 0.5) * 34 + lean,
                    .long = (6.4 - 3 * age) * @as(f64, if (level > 1) 1 else 0.9),
                    .turn = e * 9 + if (age > 0.3) clock * 0.3 else 0,
                    .wide = 1.6 - 0.5 * age,
                });
            }
        }
    }
    shape.outline(.ink);
    over.outline(.ink);
    shape.lay(over);
    if (past_his_feet) return;
    // the grass stands before it
    shape.keep(nearest(from), struct {
        fn above(at: i32, x: i32, y: i32) bool {
            return float(y) <= 1 + 5 * number.soft_noise(at + x, 0, 4);
        }
    }.above);
}

fn crescent(over: *AlienShape, root: [2]f64, way: [2]f64, long: f64, age: f64) void {
    var r = long * 0.66;
    while (r <= long * 1.03) : (r += 0.5) {
        const k = (r / long - 0.66) * (1.0 / 0.37);
        const thick = 0.35 + 0.65 * trig.sin(std.math.pi * @min(1, k * 1.05));
        if (age >= 0.13 * thick) continue;
        const color: palette.Color = if (k > 0.3) .snow else .sky;
        over.put_at(root[0] + way[0] * r, root[1] + way[1] * r, color);
    }
}

/// a scale that flew off: `turns` grows as it goes, `lies`: on the ground
pub fn mote(shape: *AlienShape, level: u2, angle: f64, age: f64, seed: f64, lies: bool) void {
    if (lies) {
        const glints = number.past(age + seed, 9) < 2;
        shape.put(0, 0, .blue);
        shape.put(1, 0, if (glints) .snow else .sky);
        shape.put(2, 0, .blue);
        shape.put(1, 1, .navy);
    } else scale(shape, .{
        .at = .{ 0, 0 },
        .angle = angle,
        .long = if (level > 1) 4.4 else 3.6,
        .turn = age * 0.42 + seed,
        .wide = 1.2,
    });
    shape.outline(.ink);
}

const darts = [_][2]f64{
    .{ 5, 0 }, .{ 0.4, -3.2 }, .{ 0.4, 3.2 }, .{ -4.4, 0 }, .{ -6.6, -4.4 }, .{ -6.6, 4.4 },
};
/// ticks a school needs round him, halved: its clock goes in frames
const school_round = 120;

/// where a school swims: its angle round him, where the ring lies, out of his hand 0 to 1
pub const School = struct {
    place: f64,
    clock: f64,
    level: u2,
    middle: f64 = -8,
    hand: [2]f64 = .{ 0, 0 },
    out: f64 = 1,

    fn ring(own: School, w: f64) [2]f64 {
        // a px nearer than him as it passes before him, a px farther behind him
        const nearer: f64 = if (own.before()) 1 else -1;
        return .{ own.middle + 24 * trig.cos(w), nearer - 12 + 8.5 * trig.sin(w) };
    }

    fn angle(own: School) f64 {
        return tau * own.clock / school_round + own.place;
    }

    /// where it is round his feet once it swims
    pub fn spot(own: School) [2]f64 {
        return own.ring(own.angle());
    }

    /// it passes before him
    pub fn before(own: School) bool {
        return trig.sin(own.angle()) > 0 or own.out < 0.97;
    }
};

/// a shape he holds in reserve, swimming round him
pub fn school(shape: *AlienShape, own: School) void {
    const w = own.angle();
    const at = own.ring(w);
    const next = own.ring(w + 0.12);
    const out = eased(std.math.clamp(own.out, 0, 1));
    const x = number.mix(own.hand[0], at[0], out);
    const y = number.mix(own.hand[1], at[1], out) - 6 * trig.sin(std.math.pi * out);
    const whole = out > 0.97;
    const angle = if (whole)
        angle_of(next[0] - x, next[1] - y)
    else
        angle_of(at[0] - own.hand[0], at[1] - own.hand[1]);
    const near = own.level > 2 and own.before();
    const height = trig.sin(w);
    const u, const v = around(angle);
    for (darts, 0..) |place, i| {
        const lit = near and (height > 0.05 + 0.07 * float(i) or !whole);
        const aside = place[1] + 0.4 * trig.sin(own.clock * 0.3 - place[0] * 0.3);
        const beat: i32 = @intFromFloat(@floor(own.clock / 5));
        const sparks = @rem(beat + @as(i32, @intCast(i)), 9);
        const bright = i == 0 or sparks == 0 or i < 3 and lit;
        dart(shape, .{
            x + place[0] * u - aside * v,
            y + (place[0] * v + aside * u) * 0.9,
        }, angle, if (bright) .snow else .sky, lit);
    }
    if (whole) {
        const late = own.ring(w - 0.8);
        const ahead = own.ring(w - 0.7);
        const sway = 1.5 * trig.sin(3 + own.clock * 0.2);
        const lit = near and height > 0.05;
        const way = angle_of(ahead[0] - late[0], ahead[1] - late[1]);
        dart(shape, .{ late[0], late[1] + sway }, way, if (lit) .sky else .blue, lit);
    }
    shape.outline(.ink);
}

fn dart(shape: *AlienShape, at: [2]f64, angle: f64, tip: palette.Color, lit: bool) void {
    const u, const v = around(angle);
    var i: i32 = -6;
    while (i <= 6) : (i += 1) {
        const k = float(i) / 2;
        const rows: usize = if (i > -4 and i < 4) 2 else 1;
        for (0..rows) |row| {
            const z = float(row);
            const upper = row == @intFromBool(u < 0);
            const bright: palette.Color = if (upper) .sky else .blue;
            const dark: palette.Color = if (k > -1.8) .blue else .navy;
            const side = if (lit) bright else dark;
            const color = if (k > 1.4 or row == 0 and k > 0.4) tip else side;
            shape.put_at(at[0] + u * k - v * z, at[1] + v * k + u * z, color);
        }
    }
}

/// a picture of the store of which the share `there` has come to be, from his hand out; the same
/// backwards as it goes to pieces; `picture` and `loose` clean before it
pub fn closing(
    shape: *AlienShape,
    loose: *AlienShape,
    piece: form_pack.Piece,
    angle: f64,
    there: f64,
    clock: f64,
) void {
    if (there <= 0.04) return;
    var px: stored.Px = undefined;
    px.read(@intCast(piece.body), piece.foot);
    var far: Farthest = .{};
    px.draw(&far, &Mask.as_is, -far_rows, far_rows);
    const reach = @sqrt(@max(1, far.most));
    const closes: Closes = .{ .shape = shape, .reach = reach, .there = there };
    px.draw(closes, &Mask.as_is, -far_rows, far_rows);
    var edge: Edge = .{ .reach = reach, .there = there };
    px.draw(&edge, &Mask.as_is, -far_rows, far_rows);
    const count = @min(edge.n, edge.all.len);
    for (0..@min(9, edge.n / 5)) |i| {
        const nth: usize = @intFromFloat(number.noise(@intCast(i), 7, 2) * float(count));
        const at = edge.all[@min(nth, count - 1)];
        const turn = float(i) * 2.4 + clock * 0.4;
        scale(loose, .{
            .at = .{ float(at[0]), float(at[1]) },
            .angle = angle + 180 + 40 * trig.sin(turn),
            .long = 4.6,
            .turn = float(i) * 1.3 + clock * 0.5,
            .wide = 1.4,
        });
    }
    loose.outline(.ink);
    shape.lay(loose);
    shape.outline(.ink);
}
const far_rows = 100;

const Farthest = struct {
    most: f64 = 0,

    pub fn put(far: *Farthest, x: f64, y: f64, _: palette.Color) void {
        far.most = @max(far.most, x * x + y * y);
    }
};

const Closes = struct {
    shape: *AlienShape,
    reach: f64,
    there: f64,

    pub fn put(own: Closes, x: f64, y: f64, color: palette.Color) void {
        if (color == .ink) return;
        const column = @divFloor(@as(i32, @intFromFloat(x)), 4);
        const row = @divFloor(@as(i32, @intFromFloat(y)), 3);
        const out = trig.hypot(x, y) / own.reach + 0.16 * number.noise(column, row, 5);
        if (out < own.there * 1.16) own.shape.put_at(x, y, color);
    }
};

// shortcut: the first 512 px at its edge, more when a held shape is larger than 512 px there
const Edge = struct {
    all: [512][2]i16 = undefined,
    n: usize = 0,
    reach: f64,
    there: f64,

    pub fn put(own: *Edge, x: f64, y: f64, _: palette.Color) void {
        const out = trig.hypot(x, y) / own.reach;
        if (out <= own.there - 0.06 or out >= own.there + 0.34) return;
        if (own.n < own.all.len) own.all[own.n] = .{ @intFromFloat(x), @intFromFloat(y) };
        own.n += 1;
    }
};

test {
    _ = @import("test_scales.zig");
}
