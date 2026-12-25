//! the chain between two iron balls as it whirls, the shadows of both

const trig = @import("engine:trig.zig");
const number = @import("../../../../base/number.zig");
const cyborg_ink = @import("../../../cyborg/ink.zig");
const iron_px = @import("../piece/iron_px.zig");
const Shade = @import("Shade.zig");

const sides = [4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } };

/// `turned`: how far it whirled, .8 rad each; `long`: links to each side of its middle
pub fn chain(on: anytype, at: [2]f64, turned: f64, long: i32) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const x = number.half_even(at[0]);
    const y = number.half_even(at[1]);
    const aim = turned * 0.8;
    const along: [2]f64 = .{ trig.cos(aim), trig.sin(aim) };
    const end: f64 = @floatFromInt(long);
    const last: [2]f64 = .{ number.half_even(along[0] * end), number.half_even(along[1] * end) };
    // the ink first: the links lie over their own
    for ([2]bool{ true, false }) |inks| {
        var i = -long;
        while (i <= long) : (i += 1) {
            const far: f64 = @floatFromInt(i);
            const px = number.half_even(along[0] * far);
            const py = number.half_even(along[1] * far);
            // under a ball it throws no line of its own
            if (@abs(@abs(px) - @abs(last[0])) + @abs(@abs(py) - @abs(last[1])) <= 3) continue;
            if (inks) for (sides) |side| pen.put(x + px + side[0], y + py + side[1], .ink);
            if (!inks) pen.put(x + px, y + py, if (i & 1 != 0) .sky else .blue);
        }
    }
    for ([2]f64{ -1, 1 }) |side| {
        iron_px.ball(pen, .{ x + last[0] * side, y + last[1] * side }, &iron_px.small);
    }
}

/// their shadows on the ground at `at`
pub fn chain_shadow(pen: anytype, at: [2]f64, turned: f64, long: i32) void {
    var shade: Shade = .{};
    chain(&shade, .{ 0, 0 }, turned, long);
    shade.lay(pen, at);
}

pub fn ball_shadow(pen: anytype, at: [2]f64, round: *const iron_px.Ball) void {
    var shade: Shade = .{};
    iron_px.ball(&shade, .{ 0, 0 }, round);
    shade.lay(pen, at);
}
