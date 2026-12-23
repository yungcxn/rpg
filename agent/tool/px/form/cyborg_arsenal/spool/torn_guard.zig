//! what the wheel tears off the big foe's front

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");

const float = kit.float;

/// the plate off its breast: up and away over it, then it lies there
pub fn plate(c: Canvas, x: f64, age: usize) void {
    const shapes = [_][]const []const u8{
        &.{ ".kkkk.", "kooouk", "kouuwk", ".kkkk." },
        &.{ ".kk.", "kouk", "kouk", "kouk", "kuwk", ".kk." },
    };
    const up = 1.4;
    const fall = 0.42;
    const start = 13;
    const span = (up + @sqrt(up * up + 2 * fall * @as(f64, start))) / fall;
    const now = @min(float(age), span);
    const flies = float(age) < span;
    const shape = shapes[if (flies) age / 2 % 2 else 0];
    const low = kit.ground + 1 - @max(0, start + up * now - fall * now * now / 2);
    const at = x + 4 + now * 1.6;
    for (shape, 0..) |row, j| for (row, 0..) |tone, i| {
        if (tone == '.') continue;
        c.put(at + float(i), low - float(shape.len - 1 - j), switch (tone) {
            'k' => .ink,
            'o' => .orange,
            'u' => .rust,
            else => .wine,
        });
    };
}
