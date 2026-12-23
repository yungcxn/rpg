//! the nine bits alone, a row a set and a column a level, first at rest speed, then boring

const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const bit = @import("bit.zig");
const lance_skins = @import("lance_skins.zig");

const bores_from = 66;

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| for ([_]lance_skins.Skin{ .shell, .matter, .heads }, 0..) |skin, row| {
        for (0..3) |level| bit.draw(c, layer, .{
            20 + kit.float(level) * 54,
            12 + kit.float(row) * 20,
        }, .{
            .skin = skin,
            .level = level,
            .turn = kit.float(t) * (if (t < bores_from) @as(f64, 0.4) else 0.95),
            .heat = if (t < bores_from) 0 else 1,
        });
    };
}
