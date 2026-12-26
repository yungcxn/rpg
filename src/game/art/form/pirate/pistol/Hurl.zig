//! a thing thrown once: where it is any frame after, bounce by bounce, till it lies

const crumbs = @import("../gun/piece/crumbs.zig");

const Hurl = @This();

/// its throw: on the ground, over it, px a frame
at: [2]f64,
up: f64,
drift: [2]f64,
rise: f64,
falls: f64,
bounce: Bounce,

/// down slower than `from` it stays there; what it keeps of its fall and of its drift
pub const Bounce = struct { from: f64, back: f64, on: f64 };

/// `lain`: frames since it came down for good, null in the air
pub const Place = struct {
    at: [2]f64,
    up: f64,
    lain: ?u32 = null,
    bounced: u32 = 0,

    /// `behind` and `before`: what flies is over what stands `bits.nearer` px down the field of it
    pub fn shown(place: *const Place, which: crumbs.Which) bool {
        const flies = place.lain == null;
        return switch (which) {
            .lying => !flies,
            .flying => flies,
            .behind => |line| flies and place.at[1] + crumbs.nearer < line,
            .before => |line| flies and place.at[1] + crumbs.nearer >= line,
        };
    }
};

/// `steps`: frames since the throw, 1 on the frame it is thrown in
pub fn after(thrown: *const Hurl, steps: u32) Place {
    var place: Place = .{ .at = thrown.at, .up = thrown.up };
    var drift = thrown.drift;
    var rise = thrown.rise;
    for (0..steps) |step| {
        for (&place.at, drift) |*at, speed| at.* += speed;
        place.up += rise;
        rise -= thrown.falls;
        if (place.up > 0 or rise >= 0) continue;
        place.up = 0;
        const back = -rise * thrown.bounce.back;
        // a bounce that falls again at once would tremble on for ever
        if (rise >= -thrown.bounce.from or back < thrown.falls) {
            place.lain = steps - @as(u32, @intCast(step)) - 1;
            return place;
        }
        rise = back;
        for (&drift) |*speed| speed.* *= thrown.bounce.on;
        place.bounced += 1;
    }
    return place;
}

test "flight: it bounces while it comes down fast, then lies where it is" {
    const t = @import("std").testing;
    const thrown: Hurl = .{
        .at = .{ 10, 20 },
        .up = 0,
        .drift = .{ 1, 0 },
        .rise = 3,
        .falls = 0.5,
        .bounce = .{ .from = 1.2, .back = 0.3, .on = 0.5 },
    };
    const high = thrown.after(6);
    try t.expectEqual(null, high.lain);
    try t.expectApproxEqAbs(6 * 3 - 0.5 * 15, high.up, 1e-9);
    // down on step 13, half as fast on
    const again = thrown.after(14);
    try t.expectEqual(1, again.bounced);
    try t.expectApproxEqAbs(10 + 13 + 0.5, again.at[0], 1e-9);
    const down = thrown.after(60);
    try t.expectEqual(0, down.up);
    try t.expectEqual(down.lain.? + 5, thrown.after(65).lain.?);
    try t.expectEqual(down.at, thrown.after(65).at);
}

test "flight: what is heavy for its bounce comes to lie too" {
    const pistol: Hurl = .{
        .at = .{ 0, 0 },
        .up = 13,
        .drift = .{ 0, 0 },
        .rise = 3.3,
        .falls = 0.92,
        .bounce = .{ .from = 1.4, .back = 0.25, .on = 0.5 },
    };
    try @import("std").testing.expect(pistol.after(30).lain != null);
}
