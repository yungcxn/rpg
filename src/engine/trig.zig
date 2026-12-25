//! sin, cos, atan2 and hypot for the drawn fx as the toolchain computes them, with no call

// a port of zig 0.17's compiler_rt sin_f64, cos_f64 (musl: __sin, __cos, __rem_pio2) and
// std.math's f64 atan2, atan and hypot (finite inputs: the fx have no other), so every value is
// bit for bit the routine's (the hot gate counts no math call on the frame path); past
// 2^20 * pi/2 (never in a strip, only a long run's frame count) the angle is folded into a turn

const std = @import("std");

const toint = 1.5 / std.math.floatEps(f64);
const pio4 = 0x1.921fb54442d18p-1;
const invpio2 = 6.36619772367581382433e-01;
const pio2_1 = 1.57079632673412561417e+00;
const pio2_1t = 6.07710050650619224932e-11;
const pio2_2 = 6.07710050630396597660e-11;
const pio2_2t = 2.02226624879595063154e-21;
const pio2_3 = 2.02226624871116645580e-21;
const pio2_3t = 8.47842766036889956997e-32;

fn kernel_cos(x: f64, y: f64) f64 {
    const C1 = 4.16666666666666019037e-02;
    const C2 = -1.38888888888741095749e-03;
    const C3 = 2.48015872894767294178e-05;
    const C4 = -2.75573143513906633035e-07;
    const C5 = 2.08757232129817482790e-09;
    const C6 = -1.13596475577881948265e-11;
    const z = x * x;
    const zs = z * z;
    const r = z * (C1 + z * (C2 + z * C3)) + zs * zs * (C4 + z * (C5 + z * C6));
    const hz = 0.5 * z;
    const w = 1.0 - hz;
    return w + (((1.0 - w) - hz) + (z * r - x * y));
}

fn kernel_sin(x: f64, y: f64, tail: bool) f64 {
    const S1 = -1.66666666666666324348e-01;
    const S2 = 8.33333333332248946124e-03;
    const S3 = -1.98412698298579493134e-04;
    const S4 = 2.75573137070700676789e-06;
    const S5 = -2.50507602534068634195e-08;
    const S6 = 1.58969099521155010221e-10;
    const z = x * x;
    const w = z * z;
    const r = S2 + z * (S3 + z * S4) + z * w * (S5 + z * S6);
    const v = z * x;
    if (!tail) return x + v * (S1 + z * r);
    return x - ((z * (0.5 * y - v * r) - y) - v * S1);
}

fn medium(ix: u32, x: f64, y: *[2]f64) i32 {
    var whole = x * invpio2 + toint - toint;
    var n: i32 = @intFromFloat(whole);
    var r = x - whole * pio2_1;
    var w = whole * pio2_1t;
    if (r - w < -pio4) {
        n -= 1;
        whole -= 1;
        r = x - whole * pio2_1;
        w = whole * pio2_1t;
    } else if (r - w > pio4) {
        n += 1;
        whole += 1;
        r = x - whole * pio2_1;
        w = whole * pio2_1t;
    }
    y[0] = r - w;
    var ey: i32 = @intCast((@as(u64, @bitCast(y[0])) >> 52) & 0x7ff);
    const ex: i32 = @intCast(ix >> 20);
    if (ex - ey > 16) {
        var t = r;
        w = whole * pio2_2;
        r = t - w;
        w = whole * pio2_2t - ((t - r) - w);
        y[0] = r - w;
        ey = @intCast((@as(u64, @bitCast(y[0])) >> 52) & 0x7ff);
        if (ex - ey > 49) {
            t = r;
            w = whole * pio2_3;
            r = t - w;
            w = whole * pio2_3t - ((t - r) - w);
            y[0] = r - w;
        }
    }
    y[1] = (r - y[0]) - w;
    return n;
}

// x less the nearest multiples of pi/2 in y[0] + y[1], their count back (`steps` the small ones'
// multiple: 1 to 4)
fn near(x: f64, y: *[2]f64, steps: f64, sign: bool) i32 {
    const n: i32 = @intFromFloat(steps);
    if (!sign) {
        const z = x - steps * pio2_1;
        y[0] = z - steps * pio2_1t;
        y[1] = (z - y[0]) - steps * pio2_1t;
        return n;
    }
    const z = x + steps * pio2_1;
    y[0] = z + steps * pio2_1t;
    y[1] = (z - y[0]) + steps * pio2_1t;
    return -n;
}

fn rem_pio2(x: f64, y: *[2]f64) i32 {
    const ui: u64 = @bitCast(x);
    const sign = ui >> 63 != 0;
    const ix: u32 = @truncate((ui >> 32) & 0x7fffffff);
    if (ix <= 0x400f6a7a) {
        if ((ix & 0xfffff) == 0x921fb) return medium(ix, x, y);
        return near(x, y, if (ix <= 0x4002d97c) 1 else 2, sign);
    }
    if (ix <= 0x401c463b) {
        if (ix <= 0x4015fdbc) {
            if (ix == 0x4012d97c) return medium(ix, x, y);
            return near(x, y, 3, sign);
        }
        if (ix == 0x401921fb) return medium(ix, x, y);
        return near(x, y, 4, sign);
    }
    return medium(ix, x, y);
}

// an angle past the medium range folded into one turn (never reached by a strip)
fn folded(x: f64) f64 {
    const ix: u32 = @truncate((@as(u64, @bitCast(x)) >> 32) & 0x7fffffff);
    return if (ix < 0x413921fb) x else one_turn(x);
}

/// the same angle in 0 to tau
pub fn one_turn(angle: f64) f64 {
    return angle - @floor(angle / std.math.tau) * std.math.tau;
}

pub fn sin(angle: f64) f64 {
    const x = folded(angle);
    const ix: u32 = @truncate((@as(u64, @bitCast(x)) >> 32) & 0x7fffffff);
    if (ix <= 0x3fe921fb) {
        if (ix < 0x3e500000) return x;
        return kernel_sin(x, 0.0, false);
    }
    if (ix >= 0x7ff00000) return x - x;
    var y: [2]f64 = undefined;
    const n = rem_pio2(x, &y);
    return switch (n & 3) {
        0 => kernel_sin(y[0], y[1], true),
        1 => kernel_cos(y[0], y[1]),
        2 => -kernel_sin(y[0], y[1], true),
        else => -kernel_cos(y[0], y[1]),
    };
}

pub fn cos(angle: f64) f64 {
    const x = folded(angle);
    const ix: u32 = @truncate((@as(u64, @bitCast(x)) >> 32) & 0x7fffffff);
    if (ix <= 0x3fe921fb) {
        if (ix < 0x3e46a09e) return 1.0;
        return kernel_cos(x, 0);
    }
    if (ix >= 0x7ff00000) return x - x;
    var y: [2]f64 = undefined;
    const n = rem_pio2(x, &y);
    return switch (n & 3) {
        0 => kernel_cos(y[0], y[1]),
        1 => -kernel_sin(y[0], y[1], true),
        2 => -kernel_cos(y[0], y[1]),
        else => kernel_sin(y[0], y[1], true),
    };
}

fn atan(x: f64) f64 {
    const atanhi = [4]f64{
        4.63647609000806093515e-01,
        7.85398163397448278999e-01,
        9.82793723247329054082e-01,
        1.57079632679489655800e+00,
    };
    const atanlo = [4]f64{
        2.26987774529616870924e-17,
        3.06161699786838301793e-17,
        1.39033110312309984516e-17,
        6.12323399573676603587e-17,
    };
    const aT = [11]f64{
        3.33333333333329318027e-01,  -1.99999999998764832476e-01, 1.42857142725034663711e-01,
        -1.11111104054623557880e-01, 9.09088713343650656196e-02,  -7.69187620504482999495e-02,
        6.66107313738753120669e-02,  -5.83357013379057348645e-02, 4.97687799461593236017e-02,
        -3.65315727442169155270e-02, 1.62858201153657823623e-02,
    };
    const hx: u64 = @bitCast(x);
    const ix: u32 = @truncate((hx >> 32) & 0x7fffffff);
    const sign = (hx >> 63) != 0;
    if (ix >= 0x44100000) {
        const z = atanhi[3] + 0x1p-120;
        return if (sign) -z else z;
    }
    var reduced = x;
    var id: ?usize = null;
    if (ix < 0x3fdc_0000) {
        if (ix < 0x3e40_0000) return x;
    } else {
        const a = @abs(x);
        if (ix < 0x3fe6_0000) {
            reduced = (2.0 * a - 1.0) / (2.0 + a);
            id = 0;
        } else if (ix < 0x3ff3_0000) {
            reduced = (a - 1.0) / (a + 1.0);
            id = 1;
        } else if (ix < 0x4003_8000) {
            reduced = (a - 1.5) / (1.0 + 1.5 * a);
            id = 2;
        } else {
            reduced = -1.0 / a;
            id = 3;
        }
    }
    const z = reduced * reduced;
    const w = z * z;
    const s1 = z * (aT[0] + w * (aT[2] + w * (aT[4] + w * (aT[6] + w * (aT[8] + w * aT[10])))));
    const s2 = w * (aT[1] + w * (aT[3] + w * (aT[5] + w * (aT[7] + w * aT[9]))));
    const k = id orelse return reduced - reduced * (s1 + s2);
    const out = atanhi[k] - (reduced * (s1 + s2) - atanlo[k] - reduced);
    return if (sign) -out else out;
}

/// the angle of (x, y) from the x axis, as std.math.atan2's f64 path computes it
pub fn atan2(y: f64, x: f64) f64 {
    const pi: f64 = 3.1415926535897931160E+00;
    const pi_lo: f64 = 1.2246467991473531772E-16;
    const ux: u64 = @bitCast(x);
    var ix: u32 = @intCast(ux >> 32);
    const lx: u32 = @intCast(ux & 0xFFFFFFFF);
    const uy: u64 = @bitCast(y);
    var iy: u32 = @intCast(uy >> 32);
    const ly: u32 = @intCast(uy & 0xFFFFFFFF);
    if ((ix -% 0x3FF00000) | lx == 0) return atan(y);
    const m = ((iy >> 31) & 1) | ((ix >> 30) & 2);
    ix &= 0x7FFFFFFF;
    iy &= 0x7FFFFFFF;
    if (iy | ly == 0) return switch (m) {
        0, 1 => y,
        2 => pi,
        else => -pi,
    };
    if (ix | lx == 0) return if (m & 1 != 0) -pi / 2 else pi / 2;
    if (ix +% (64 << 20) < iy) return if (m & 1 != 0) -pi / 2 else pi / 2;
    const z = if ((m & 2) != 0 and iy +% (64 << 20) < ix) 0.0 else atan(@abs(y / x));
    return switch (m) {
        0 => z,
        1 => -z,
        2 => pi - (z - pi_lo),
        else => (z - pi_lo) - pi,
    };
}

/// the length of (x, y), as std.math.hypot's f64 fused path computes it
pub fn hypot(x: f64, y: f64) f64 {
    var major = @abs(x);
    var minor = @abs(y);
    if (minor > major) std.mem.swap(f64, &major, &minor);
    if (minor == 0.0) return major;
    if (major - minor == major) return major;
    const r = @sqrt(@mulAdd(f64, major, major, minor * minor));
    const rr = r * r;
    const xx = major * major;
    const z = @mulAdd(f64, -minor, minor, rr - xx) + @mulAdd(f64, r, r, -rr) -
        @mulAdd(f64, major, major, -xx);
    return r - z / (2 * r);
}

test "trig: bit for bit the toolchain's sin, cos, atan2 and hypot over a wide sweep" {
    var k: usize = 0;
    while (k < 200_000) : (k += 1) {
        const a = (@as(f64, @floatFromInt(k)) - 100_000) * 0.000731 + 0.1234567;
        try std.testing.expectEqual(@as(u64, @bitCast(@sin(a))), @as(u64, @bitCast(sin(a))));
        try std.testing.expectEqual(@as(u64, @bitCast(@cos(a))), @as(u64, @bitCast(cos(a))));
        const b = @as(f64, @floatFromInt(k % 977)) * 0.37 - 90;
        const h = std.math.hypot(a, b);
        try std.testing.expectEqual(@as(u64, @bitCast(h)), @as(u64, @bitCast(hypot(a, b))));
        const turn = std.math.atan2(b, a);
        try std.testing.expectEqual(@as(u64, @bitCast(turn)), @as(u64, @bitCast(atan2(b, a))));
        const tan = std.math.atan2(a, 1.0);
        try std.testing.expectEqual(@as(u64, @bitCast(tan)), @as(u64, @bitCast(atan2(a, 1.0))));
    }
}
