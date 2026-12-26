//! a thing that flies turning by quarters, falls, lies on its lowest side and blinks away

const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const Weave = @import("../flag/Cloth/Weave.zig");
const Hurl = @import("Hurl.zig");
const Turns = @import("Turns.zig");

const Tumble = @This();

flight: Hurl,
/// quarters a frame, half as fast after each bounce
spin: f64,
/// strip frames it lies, the last 14 it blinks
rest: u32,

/// what a heavy thing keeps as it comes down
pub const bounce: Hurl.Bounce = .{ .from = 1.4, .back = 0.3, .on = 0.5 };

/// where it is after `steps`, 1 on the frame it is thrown in, and how it is turned; null: not there
pub fn after(how: *const Tumble, which: crumbs.Which, steps: u32) ?Place {
    const place = how.flight.after(steps);
    if (!place.shown(which)) return null;
    const lain = place.lain orelse 0;
    if (lain > how.rest or (lain + 14 > how.rest and lain % 4 < 2)) return null;
    const slows = 1 / cyborg_ink.float(@as(u32, 1) << @intCast(@min(8, place.bounced)));
    const quarters: i32 = @intFromFloat(cyborg_ink.float(steps - lain) * how.spin * slows);
    return .{
        .at = .{
            Weave.px_of(place.at[0]),
            Weave.px_of(place.at[1]) - Weave.px_of(place.up),
        },
        .quarter = @intCast(@mod(quarters, 4)),
        .lies = place.lain != null,
    };
}

const Place = struct {
    at: [2]i32,
    quarter: u2,
    lies: bool,

    /// lying, its lowest px is on the ground
    pub fn lay(place: Place, pen: anytype, thing: *const Turns) void {
        const low = if (place.lies) thing.low(place.quarter) else 0;
        thing.lay(pen, .{ place.at[0], place.at[1] - low }, place.quarter);
    }
};
