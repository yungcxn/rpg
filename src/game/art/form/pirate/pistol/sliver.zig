//! a flash: thin tail, thick shoulder, sharp head, torn open from its tail

const palette = @import("palette");
const number = @import("../../../base/number.zig");
const Slanted = @import("Slanted.zig");

pub const Flash = struct {
    /// the way it points, a unit vector on the screen
    way: [2]f64,
    long: f64,
    half: f64,
    /// its heart, its body, its tail
    tones: [3]palette.Color,
    /// 0 to 1: how much of it is eaten
    torn: f64 = 0,
    seed: i32 = 1,
};

/// from 0, 0 of `pen` on; `mirror` -1: turned to the left
pub fn draw(pen: anytype, how: Flash, mirror: f64) void {
    const per_px = 1 / how.long;
    const lies: Slanted = .{
        .along = how.way,
        .ends = .{ 0, how.long },
        .sides = .{ -how.half, how.half },
    };
    // px it reaches to any side of its root
    const reach = @ceil(how.long + how.half);
    var y = -reach;
    while (y <= reach) : (y += 1) {
        const span = lies.row(y, .{ .from = -reach, .to = reach });
        var x = span.from;
        while (x <= span.to) : (x += 1) {
            const along = x * how.way[0] + y * how.way[1];
            const across = y * how.way[0] - x * how.way[1];
            if (along < 0 or along > how.long) continue;
            const k = along * per_px;
            const shoulder = if (k * 1.5 < 1) number.power(0.8, k * 1.5) else 1;
            const half = how.half * shoulder * @min(1, (1 - k) * 4 + 0.12);
            const off = @abs(across);
            if (off > half) continue;
            // the noise eats a quarter of it further at most
            if (k - 0.25 < how.torn) {
                const u: i32 = @intFromFloat(along * 1.7);
                const v: i32 = @intFromFloat(across * 2);
                const ragged = number.soft_noise(u + how.seed, v + 9, @bitCast(how.seed));
                if (k + (ragged - 0.5) * 0.5 < how.torn) continue;
            }
            const body = how.tones[if (k > 0.18) 1 else 2];
            pen.put(x * mirror, y, if (off < half * 0.5 and k > 0.25) how.tones[0] else body);
        }
    }
}
