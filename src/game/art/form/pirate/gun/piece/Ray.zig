//! the px of a flame however it is turned, each with where on the flame it lies

const Ray = @This();

way: [2]f64,
from: f64,
to: f64,
half: f64,
left: f64,
right: f64,
bottom: f64,
x: f64,
y: f64,

/// a px round the flame's root, how far `along` the flame and `across` it that is
pub const Px = struct { x: f64, y: f64, along: f64, across: f64 };

/// from `from` to `to` px along `way`, `half` px to both sides of it
pub fn init(way: [2]f64, from: f64, to: f64, half: f64) Ray {
    const side = [2]f64{ half * @abs(way[1]), half * @abs(way[0]) };
    const left = @floor(@min(from * way[0], to * way[0]) - side[0]);
    return .{
        .way = way,
        .from = from,
        .to = to,
        .half = half,
        .left = left,
        .right = @ceil(@max(from * way[0], to * way[0]) + side[0]),
        .bottom = @ceil(@max(from * way[1], to * way[1]) + side[1]),
        .x = left,
        .y = @floor(@min(from * way[1], to * way[1]) - side[1]),
    };
}

pub fn next(ray: *Ray) ?Px {
    while (ray.y <= ray.bottom) {
        const x = ray.x;
        const y = ray.y;
        if (x < ray.right) {
            ray.x += 1;
        } else {
            ray.x = ray.left;
            ray.y += 1;
        }
        const along = x * ray.way[0] + y * ray.way[1];
        const across = y * ray.way[0] - x * ray.way[1];
        if (along < ray.from or along > ray.to or @abs(across) > ray.half) continue;
        return .{ .x = x, .y = y, .along = along, .across = across };
    }
    return null;
}

/// `way` turned on by the angle whose cosine and sine `by` is
pub fn turned(way: [2]f64, by: [2]f64) [2]f64 {
    return .{ way[0] * by[0] - way[1] * by[1], way[1] * by[0] + way[0] * by[1] };
}

test "ray: the px along a way and beside it, a slant one too, a quarter turned as they were" {
    const t = @import("std").testing;
    const slant = 0.7071067811865476;
    for ([_][2]f64{ .{ 1, 0 }, .{ 0, -1 }, .{ -1, 0 }, .{ slant, slant } }) |way| {
        var ray: Ray = .init(way, 0, 9, 1.5);
        var count: usize = 0;
        while (ray.next()) |px| : (count += 1) {
            const x = px.along * way[0] - px.across * way[1];
            const y = px.along * way[1] + px.across * way[0];
            try t.expectApproxEqAbs(px.x, x, 1e-9);
            try t.expectApproxEqAbs(px.y, y, 1e-9);
        }
        if (way[0] == slant) try t.expect(count > 24 and count < 34);
        if (way[0] != slant) try t.expectEqual(30, count);
    }
}
