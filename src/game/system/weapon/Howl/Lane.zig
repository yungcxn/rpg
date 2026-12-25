//! a howl on its way: its front runs over the land out of him and takes each foe once

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const trig = @import("engine:trig.zig");
const SheetStrip = @import("engine:sheet/Strip.zig");
const fight_form_wolf_howl = @import("../../../fight/form/wolf/howl.zig");
const Mobs = @import("../../../entity/Mobs.zig");

const Lane = @This();

off: fight_form_wolf_howl.Off = .{ .kind = .growl },
shape: fight_form_wolf_howl.Lane = .{ .far = 1, .wide = 0, .foot = 0, .pace = 1, .ahead = 0 },
/// px in the world it sets off at, and the way it runs: one long on the ground
at: [2]f32 = .{ 0, 0 },
way: [2]f32 = .{ 1, 0 },
/// how much shorter the field is seen up and down
squash: f32 = 0.5,
/// px it is broader to each side by the px along it
slope: f32 = 0,
age: u16 = 0,
live: bool = false,
met: Mobs.Set = .empty,

/// the field up and down for what is drawn to the sides, and for what is drawn up and down
const squashes = [2]f32{ 0.5, 0.75 };
/// px from its start on that his jaws are over it: there it is as broad as his blows are high
const near_until = 44;
const near_side = 28;
/// px a foe reaches to the side of its middle
const body_side = 9;
// its front slows down over this many of its lengths and comes a little past its end
const slows = 1.5;
const past = 1.12;
const starts = 8;

/// from `feet`, `lean` steps to the right (`dir` left: to the left) of the way `dir`
pub fn from(
    off: fight_form_wolf_howl.Off,
    gain: usize,
    feet: @Vector(2, i32),
    dir: SheetStrip.Dir,
    lean: i3,
) Lane {
    const shape = fight_form_wolf_howl.lane_of(off.kind, off.breaths, gain);
    const own: f32 = @floatFromInt(if (dir == .left) -@as(i32, lean) else lean);
    const angle = std.math.degreesToRadians(own * fight_form_wolf_howl.lean_degrees);
    const cos: f32 = @floatCast(trig.cos(angle));
    const sin: f32 = @floatCast(trig.sin(angle));
    const half = std.math.degreesToRadians(shape.wide / 2);
    const ahead: [2]f32 = dir.ahead();
    const way = [2]f32{
        ahead[0] * cos - ahead[1] * sin,
        ahead[0] * sin + ahead[1] * cos,
    };
    const squash = squashes[@intFromBool(ahead[0] == 0)];
    const x, const y = fixed.to_float(feet);
    return .{
        .off = off,
        .shape = shape,
        .at = .{ x + way[0] * shape.ahead, y + way[1] * shape.ahead * squash },
        .way = way,
        .squash = squash,
        .slope = @floatCast(trig.sin(half) / trig.cos(half)),
        .live = true,
    };
}

/// px its front has come
pub fn front(self: *const Lane) f32 {
    const share = @as(f32, @floatFromInt(self.age)) * self.shape.pace / self.shape.far / slows;
    const left = 1 - @min(1, share);
    return self.shape.far * past * (1 - left * @sqrt(left)) + starts;
}

pub fn step(self: *Lane) void {
    self.age += 1;
    const run: f32 = @as(f32, @floatFromInt(self.age)) * self.shape.pace;
    if (run > self.shape.far * slows) self.live = false;
}

/// px `spot` lies along it and across
pub fn along(self: *const Lane, spot: [2]f32) [2]f32 {
    const x = spot[0] - self.at[0];
    const y = (spot[1] - self.at[1]) / self.squash;
    return .{ x * self.way[0] + y * self.way[1], y * self.way[0] - x * self.way[1] };
}

/// its front is over `spot`
pub fn over(self: *const Lane, spot: [2]f32) bool {
    const far, const across = self.along(spot);
    // who stands under his muzzle is not past it, his ribs reach only who is behind him
    const behind: f32 = if (self.off.kind == .ribs) -4 else -16;
    if (far <= behind or far > @min(self.front(), self.shape.far) + 3) return false;
    const side = self.shape.foot + far * self.slope;
    return @abs(across) < body_side + if (far < near_until) @max(side, near_side) else side;
}

/// the way it carries who it meets, subpixels one long, `aside` of it to its right
pub fn carries(self: *const Lane, aside: f32) @Vector(2, i32) {
    const x = self.way[0] - self.way[1] * aside;
    const y = self.way[1] + self.way[0] * aside;
    return fixed.unit_or(fixed.from_floats(.{ x * 64, y * 64 }), .{ fixed.one, 0 });
}

const t = std.testing;

test "its front comes to its end and no further, and takes who stands in it, not beside it" {
    for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| {
        var lane = from(.{ .kind = .blast, .breaths = 3 }, 2, .{ 0, 0 }, dir, 0);
        const ahead: [2]f32 = dir.ahead();
        const near = [2]f32{ ahead[0] * 30, ahead[1] * 30 * lane.squash };
        const beside = [2]f32{ near[0] + ahead[1] * 60, near[1] + ahead[0] * 60 };
        const past_it = [2]f32{ ahead[0] * 150, ahead[1] * 150 };
        const behind = [2]f32{ -near[0], -near[1] };
        try t.expect(!lane.over(near));
        var before: f32 = 0;
        while (lane.live) : (lane.step()) {
            try t.expect(lane.front() >= before);
            before = lane.front();
        }
        try t.expect(lane.over(near));
        for ([_][2]f32{ beside, past_it, behind }) |spot| try t.expect(!lane.over(spot));
    }
}

test "leaned to his right it runs to the right of the way he looks, on his left side mirrored" {
    for ([_]SheetStrip.Dir{ .right, .left, .down, .up }) |dir| {
        const lane = from(.{ .kind = .howl }, 1, .{ 0, 0 }, dir, 2);
        const ahead: [2]f32 = dir.ahead();
        const right = [2]f32{ -ahead[1], ahead[0] };
        const across = lane.way[0] * right[0] + lane.way[1] * right[1];
        const own: f32 = if (dir == .left) -1 else 1;
        try t.expectApproxEqAbs(own * @sin(std.math.degreesToRadians(20.0)), across, 0.001);
    }
}

test "close to him it is as broad as his jaws are high, and takes who stands under his muzzle" {
    for ([_]fight_form_wolf_howl.Kind{ .blast, .ribs }) |kind| {
        var lane = from(.{ .kind = kind, .breaths = 1 }, 0, .{ 0, 0 }, .right, 0);
        while (lane.live) lane.step();
        const start = lane.at;
        const jaws = [2]f32{ start[0] + 30, start[1] + 30 * lane.squash };
        const muzzle = [2]f32{ start[0] - 10, start[1] };
        const later = [2]f32{ start[0] + near_until + 4, jaws[1] + 8 };
        try t.expect(lane.over(jaws));
        try t.expectEqual(kind == .blast, lane.over(muzzle));
        try t.expect(!lane.over(later));
    }
}
