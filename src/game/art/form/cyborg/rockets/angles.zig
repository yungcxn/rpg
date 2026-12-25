//! the angle and the length of several px at once, a hair off engine:trig.zig's

const std = @import("std");

pub const lanes = 4;

pub fn all(value: f64) @Vector(lanes, f64) {
    return @splat(value);
}

pub fn length(x: @Vector(lanes, f64), y: @Vector(lanes, f64)) @Vector(lanes, f64) {
    return @sqrt(x * x + y * y);
}

// tan of an eighth of half a turn: past it the share is turned back by a quarter of it
const eighth = 0.41421356237309503;
// atan's series below it (musl, as engine:trig.zig)
const odd = [_]f64{
    1.62858201153657823623e-02, 4.97687799461593236017e-02, 6.66107313738753120669e-02,
    9.09088713343650656196e-02, 1.42857142725034663711e-01, 3.33333333333329318027e-01,
};
const even = [_]f64{
    -3.65315727442169155270e-02, -5.83357013379057348645e-02, -7.69187620504482999495e-02,
    -1.11111104054623557880e-01, -1.99999999998764832476e-01,
};

fn series(comptime terms: []const f64, w: @Vector(lanes, f64)) @Vector(lanes, f64) {
    var sum = all(terms[0]);
    inline for (terms[1..]) |term| sum = all(term) + w * sum;
    return sum;
}

/// 0, 0 is 0
pub fn angle(y: @Vector(lanes, f64), x: @Vector(lanes, f64)) @Vector(lanes, f64) {
    const across = @abs(x);
    const down = @abs(y);
    const most = @max(across, down);
    const least = @min(across, down);
    // one divide for both: least / most, or past an eighth (least - most) / (least + most)
    const past = least > most * all(eighth);
    const under = @select(f64, past, least + most, most);
    const over = @select(f64, past, least - most, least);
    const t = over / @select(f64, under == all(0), all(1), under);
    const z = t * t;
    const w = z * z;
    const near = t - t * (z * series(&odd, w) + w * series(&even, w));
    const flat = near + @select(f64, past, all(std.math.pi / 4.0), all(0));
    const steep = @select(f64, down > across, all(std.math.pi / 2.0) - flat, flat);
    const back = @select(f64, x < all(0), all(std.math.pi) - steep, steep);
    return @select(f64, y < all(0), -back, back);
}

test "angles: all round and at every length a hair off the plain ones" {
    const t = std.testing;
    const trig = @import("engine:trig.zig");
    var y: f64 = -41.3;
    while (y < 42) : (y += 0.7) {
        var x: f64 = -40.9;
        while (x < 42) : (x += 0.6 * lanes) {
            const xs = [lanes]f64{ x, x + 0.6, x + 1.2, x + 1.8 };
            const turned: [lanes]f64 = angle(all(y), xs);
            const long: [lanes]f64 = length(xs, all(y));
            for (xs, turned, long) |own, a, d| {
                try t.expectApproxEqAbs(trig.atan2(y, own), a, 1e-14);
                try t.expectApproxEqAbs(trig.hypot(y, own), d, 1e-13);
            }
        }
    }
    try t.expectEqual(all(0), angle(all(0), all(0)));
}
