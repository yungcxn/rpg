//! the ground torn open, black, water standing in it

const palette = @import("palette");
const number = @import("../../../../base/number.zig");
const scraps_shape = @import("../../flag/Scraps/shape.zig");
const soft = @import("../../gun/piece/soft.zig");
const Color = palette.Color;

const flat = 0.46;

/// green in it is a shade of the ground; `t` any count of strip frames
pub fn draw(on: anytype, at: [2]f64, radius: f64, t: u32) void {
    if (radius < 1.5) return;
    const pen = scraps_shape.spot(on, at).in_light(&.{});
    const per_px = 1 / radius;
    const wide = number.half_even(radius) + 3;
    const high = number.half_even(radius * flat) + 3;
    const shimmer: i32 = @intCast(t / 2 % 13);
    var y = -high;
    while (y <= high) : (y += 1) {
        const down = y * (1.0 / flat);
        var noise: soft.Row = .init(y + 50, 8);
        var x = -wide;
        while (x <= wide) : (x += 1) {
            const ragged = (noise.at(x + 50) - 0.5) * 0.34;
            const far = @sqrt(x * x + down * down) * per_px + ragged;
            if (far >= 1.22) continue;
            pen.put(x, y, color_at(far, @intFromFloat(x), @intFromFloat(y), shimmer));
        }
    }
}

fn color_at(far: f64, x: i32, y: i32, shimmer: i32) Color {
    if (far < 0.62) return .ink;
    if (far < 0.84) return if (@mod(x * 2 + y * 3 + shimmer, 13) < 2) .sky else .navy;
    if (far < 0.93) return .ink;
    if (y > -1 and far < 1.08) return .wine;
    return if (far < 1.1 or number.noise(x, y, 5) < 0.5) .rust else .green;
}
