//! the loaded part of a world: the view plus a padding all round, nothing outside runs

const std = @import("std");

const Band = @This();

lo: [2]f32,
hi: [2]f32,

pub const everywhere: Band = .{
    .lo = .{ -std.math.inf(f32), -std.math.inf(f32) },
    .hi = .{ std.math.inf(f32), std.math.inf(f32) },
};

pub fn of_view(cam: [2]f32, view: [2]f32, padding_px: f32) Band {
    return .{
        .lo = .{ cam[0] - padding_px, cam[1] - padding_px },
        .hi = .{ cam[0] + view[0] + padding_px, cam[1] + view[1] + padding_px },
    };
}

pub fn holds(self: Band, point: [2]f32) bool {
    const within_x = point[0] >= self.lo[0] and point[0] <= self.hi[0];
    const within_y = point[1] >= self.lo[1] and point[1] <= self.hi[1];
    return within_x and within_y;
}

test "anything outside the band is farther than the padding from every point of the view" {
    const view = 40;
    const cam = 7;
    const padding_px: f32 = 9;
    const band = of_view(.{ cam, 0 }, .{ view, 1 }, padding_px);
    const pad: i32 = @intFromFloat(padding_px);
    var px: i32 = cam;
    while (px <= cam + view) : (px += 1) {
        var ax: i32 = cam - 3 * pad;
        while (ax <= cam + view + 3 * pad) : (ax += 1) {
            const held = band.holds(.{ @floatFromInt(ax), 0 });
            if (!held) try std.testing.expect(@abs(ax - px) > pad);
        }
    }
}
