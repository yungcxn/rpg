//! where the buster's things are drawn: upright, and turned the way they fly about their middle

/// `floor` the ground for `pen`, `under` for `way`: nothing is drawn below it
pub fn Of(comptime Pen: type, comptime Way: type) type {
    return struct {
        pen: Pen,
        way: Way,
        floor: f64,
        under: f64,
        /// which way ahead lies for `pen`
        ahead: [2]f64 = .{ 1, 0 },
        /// degrees at which sparks fly back from a touch, and on past it
        back: f64 = 235,
        fore: f64 = 340,

        const Self = @This();

        /// a point of `way`, about `at`, for `pen`
        pub fn upright(to: Self, at: [2]f64, p: [2]f64) [2]f64 {
            if (to.ahead[1] == 0) return p;
            const far = p[0] - at[0];
            const across = p[1] - at[1];
            return .{ at[0] - to.ahead[1] * across, at[1] + to.ahead[1] * far };
        }

        /// a point of `pen`, about `at`, for `way`
        pub fn along(to: Self, at: [2]f64, p: [2]f64) [2]f64 {
            if (to.ahead[1] == 0) return p;
            const x = p[0] - at[0];
            const y = p[1] - at[1];
            return .{ at[0] + to.ahead[1] * y, at[1] - to.ahead[1] * x };
        }
    };
}

test "both ways: a point turned and turned back is itself; from the side nothing turns" {
    const t = @import("std").testing;
    const at = [2]f64{ 50, 40 };
    const To = Of(void, void);
    for ([3][2]f64{ .{ 1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |ahead| {
        const to: To = .{ .pen = {}, .way = {}, .floor = 0, .under = 0, .ahead = ahead };
        const p = [2]f64{ 57, 37 };
        try t.expectEqual(p, to.along(at, to.upright(at, p)));
        const on = to.upright(at, .{ 60, 40 });
        try t.expectEqual([2]f64{ 50 + 10 * ahead[0], 40 + 10 * ahead[1] }, on);
    }
}
