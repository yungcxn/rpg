//! what moves on her side: gun ports, lanterns on their hooks, ropes left hanging

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const ship_hull = @import("ship_hull.zig");
const Color = palette.Color;

/// a gun port: 0 shut to 1 open, 0 to 1 its gun run out, frames since its last shot
pub const Port = struct { open: f64 = 0, out: f64 = 0, shot: u32 = 99 };

/// its lid goes up, the gun runs out toward us; a shot lights it
pub fn port(canvas: anytype, level: u2, index: usize, own: Port) void {
    const at = ship_hull.port(level, index);
    const red = level > 1;
    const lid: Color = if (red) .red else .blue;
    const opens = own.open > 0.1;
    var r: i32 = -1;
    while (r < 5) : (r += 1) {
        var q: i32 = -1;
        while (q < 6) : (q += 1) {
            const frame = opens or q == -1 or q == 5 or r == -1 or r == 4;
            const plank: Color = if (@mod(r, 2) == 1) .navy else .blue;
            canvas.put(at[0] + q, at[1] + r, if (frame) .ink else plank);
        }
    }
    if (opens) {
        // what the lid still covers
        const covers: i32 = @intFromFloat(number.half_even(4 * (1 - own.open)));
        var q: i32 = 0;
        while (q < 5) : (q += 1) {
            r = 0;
            while (r < covers) : (r += 1) canvas.put(at[0] + q, at[1] + r, lid);
            if (covers < 4 and red) canvas.put(at[0] + q, at[1] + 3, .red);
        }
        q = -1;
        while (q < 6) : (q += 1) {
            canvas.put(at[0] + q, at[1] - 2, .sky);
            canvas.put(at[0] + q, at[1] - 3, lid);
        }
        if (own.shot < 6) {
            r = 0;
            while (r < 4) : (r += 1) {
                q = 0;
                while (q < 5) : (q += 1)
                    canvas.put(at[0] + q, at[1] + r, if (own.shot < 3) .snow else .sand);
            }
        }
    }
    if (own.out <= 0.05) return;
    const gold = level == 3;
    const brass: [3]Color = if (gold) .{ .sand, .orange, .orange } else .{ .sky, .blue, .navy };
    const long = 1 + @as(i32, @intFromFloat(number.half_even(4 * own.out)));
    r = 0;
    while (r <= long) : (r += 1) {
        var q: i32 = 0;
        while (q < 5) : (q += 1) {
            const rim = q == 0 or q == 4 or r == long;
            const mouth: Color = if (q == 2) .ink else brass[0];
            const side = if (rim or r == long - 1) mouth else brass[@intCast(q - 1)];
            canvas.put(at[0] + q, at[1] + 1 + r, if (rim) .ink else side);
        }
    }
}

/// level 2 and 3, swinging; `luff` as a shot shakes her
pub fn lanterns(canvas: anytype, level: u2, time: u32, luff: f64) void {
    if (level == 1) return;
    const every: i32 = if (level == 2) 26 else 20;
    var x: i32 = 8;
    var i: u32 = 0;
    while (x < ship_hull.lengths[level - 1] - 14) : (x += every) {
        defer i += 1;
        const beat = cyborg_ink.float(time) * 0.11 + cyborg_ink.float(i) * 1.7;
        const swing: i32 = @intFromFloat(number.half_even(trig.sin(beat) * (1 + luff)));
        const flares = level == 2 or (time / 4 + i * 3) % 9 == 0;
        const glow: Color = if (flares) .sand else .orange;
        canvas.put(x + 1, -23, .ink);
        canvas.put(x + 1 + @max(-1, @min(1, swing)), -22, .ink);
        var b: i32 = -1;
        while (b < 4) : (b += 1) {
            var a: i32 = -1;
            while (a < 4) : (a += 1) {
                const side = a == -1 or a == 3;
                const end = b == -1 or b == 3;
                if (side and end) continue;
                const heart: Color = if (a == 1 and b == 1) .snow else glow;
                canvas.put(x + swing + a, b - 21, if (side or end) .ink else heart);
            }
        }
    }
}

pub fn ropes(canvas: anytype, level: u2, t: f64) void {
    const long: f64 = @floatFromInt(ship_hull.lengths[level - 1]);
    for ([3]f64{ 0.3, 0.62, 0.84 }, [3]i32{ 9, 7, 8 }, 0..) |share, length, i| {
        const x = number.half_even(long * share);
        var b: i32 = 0;
        while (b < length) : (b += 1) {
            const down = cyborg_ink.float(b);
            const swing = trig.sin(t * 0.1 + cyborg_ink.float(i) * 2 - down * 0.25) * down * 0.22;
            const color: Color = if (@mod(b, 2) == 1) .sand else .rust;
            canvas.put(@intFromFloat(x + number.half_even(swing)), b - 15, color);
        }
    }
}
