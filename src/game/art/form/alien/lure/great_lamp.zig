//! the Lure's great lamp in the air: the torn light behind it; what swims in the dark round a lamp

const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const AlienShape = @import("../Shape.zig");
const lamplight = @import("lamplight.zig");

/// how many of its last places the tail is drawn through
pub const places = 6;
const most = 200;

/// px round the middle of the sun; `flown` its last places, newest last, each across and down the
/// picture; `up` how high it is over the land
pub fn tail(
    level: u2,
    radius: f64,
    flown: *const [places][2]f64,
    up: f64,
    clock: i32,
    shape: *AlienShape,
) void {
    var room: [most][2]f64 = undefined;
    const way = curve(flown, &room);
    const middle = flown[places - 1];
    const ink = lamplight.inks[level - 1];
    // the newest lies on top: drawn first, what is there stays
    var i = way.len;
    while (i > 0) {
        i -= 1;
        const share = float(i + 1) / float(way.len);
        const thick = radius * 0.8 * number.power(1.2, share);
        const x = way[i][0] - middle[0];
        const y = way[i][1] - middle[1];
        const reach: i32 = @intFromFloat(@ceil(thick));
        var a = -reach;
        while (a <= reach) : (a += 1) {
            var b = -reach;
            while (b <= reach) : (b += 1) {
                const at = [2]f64{ x + whole(a), y + whole(b) };
                const px = [2]i32{ round(at[0]), round(at[1]) };
                const out = @sqrt(whole(a * a + b * b));
                if (out > thick or !shape.is_free(px[0], px[1])) continue;
                const torn = number.soft_noise_at(at[0] + 40, at[1] + 40, @intCast(clock));
                if (torn <= (1 - share) * 0.75) continue;
                const v = out / @max(1, thick);
                shape.put(px[0], px[1], if (level == 3) dark: {
                    if (v < 0.35) break :dark .sand;
                    break :dark if (v < 0.55) .blue else .ink;
                } else lit: {
                    if (v < 0.4) break :lit ink[0];
                    if (v < 0.7) break :lit ink[1];
                    if (v < 0.9) break :lit ink[2];
                    break :lit if (level == 1) .blue else .red;
                });
            }
        }
    }
    shape.cut_below(up);
    shape.edge(if (level == 3) .ink else .navy);
}

// a smooth way through the places, a point every half px
fn curve(flown: *const [places][2]f64, room: *[most][2]f64) [][2]f64 {
    var n: usize = 0;
    for (0..places - 1) |i| {
        const a = flown[i -| 1];
        const b = flown[i];
        const c = flown[i + 1];
        const d = flown[@min(places - 1, i + 2)];
        const count = @max(2, number.count_of(trig.hypot(c[0] - b[0], c[1] - b[1]) * 2));
        for (0..count) |k| {
            if (n + 1 == most) break;
            const t = float(k) / float(count);
            for (&room[n], a, b, c, d) |*to, p, q, r, s| {
                to.* = 0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t +
                    (3 * q - p - 3 * r + s) * t * t * t);
            }
            n += 1;
        }
    }
    room[n] = flown[places - 1];
    return room[0 .. n + 1];
}

/// a black young one of the deep; `swum` its last places round it, newest first, `gone` 0 to 1 of
/// its life
pub fn fry(swum: *const [8][2]f64, gone: f64, pen: anytype) void {
    const grown = @min(1, @min((1 - gone) * 2.2, gone * 8));
    const joints: usize = @max(2, number.count_of(8 * grown));
    var line: [21][2]f64 = undefined;
    var n: usize = 0;
    var far: f64 = 0;
    for (swum[0 .. joints - 1], swum[1..joints]) |a, b| for ([_]f64{ 0, 0.34, 0.67 }) |share| {
        const at = [2]f64{ number.mix(a[0], b[0], share), number.mix(a[1], b[1], share) };
        // py: a place counts while the way up to it is under 7 px
        if (n > 0) far += trig.hypot(at[0] - line[n - 1][0], at[1] - line[n - 1][1]);
        if (far >= 7) break;
        line[n] = at;
        n += 1;
    };
    for (line[0..n], 0..) |at, i| {
        const x = number.half_even(at[0]);
        const y = number.half_even(at[1]);
        pen.put(x, y, .ink);
        if (i <= 1 or i >= 8) continue;
        pen.put(x, y + 1, .ink);
        pen.put(x, y - 1, .blue);
    }
    pen.put(0, 0, .sand);
    if (n <= 12) return;
    const end = line[n - 1];
    pen.put(number.half_even(end[0]), number.half_even(end[1]) - 1, .ink);
    pen.put(number.half_even(end[0]), number.half_even(end[1]) + 1, .ink);
}

/// the light a lamp leaves in the water behind it as it swims after him, `speed` px a frame
pub fn flecks(speed: [2]f64, clock: i32, shape: *AlienShape) void {
    const fast = trig.hypot(speed[0], speed[1]);
    const long = @min(15, fast * 2.4);
    const way = [2]f64{ speed[0] / fast, speed[1] / fast };
    for (0..number.count_of(long * 2)) |i| {
        const back = 3 + float(i) / 2;
        const half = 2.3 * number.power(0.7, 1 - float(i) / long / 2);
        const x = -way[0] * back;
        const y = -way[1] * back + 1.1 * trig.sin(back * 0.55 + whole(clock) * 0.9);
        var aside = -half;
        while (aside <= half) : (aside += 0.5) {
            const px = [2]i32{
                @intFromFloat(@floor(x - way[1] * aside + 0.5)),
                @intFromFloat(@floor(y + way[0] * aside + 0.5)),
            };
            const share = 1.25 - float(i) / long / 2;
            if (!number.kept(px[0] + clock, px[1], share)) continue;
            if (!shape.is_free(px[0], px[1])) continue;
            const core = @abs(aside) < half * 0.5 and float(i) < long;
            shape.put(px[0], px[1], if (core) .sky else .blue);
        }
    }
}

fn round(value: f64) i32 {
    return @intFromFloat(number.half_even(value));
}

fn whole(value: i32) f64 {
    return @floatFromInt(value);
}

fn float(value: usize) f64 {
    return @floatFromInt(value);
}
