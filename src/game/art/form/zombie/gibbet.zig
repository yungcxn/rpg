//! the post of the zombie's gallows in space: its foot, its beam, its hooks, which picture shows it

// the rule: agent/workfiles/art/zombie/game/hanged.py Gibbet; its cases: test_gibbet.txt
const std = @import("std");
const trig = @import("engine:trig.zig");
const number = @import("../../base/number.zig");
const form_pack = @import("form_pack");
const zombie_pack = @import("pack.zig");
const zombie_gibbet_places = @import("gibbet_places.zig");

const levels = zombie_pack.levels;
const deg = std.math.pi / 180.0;
const Pictures = zombie_pack.Tables.Of(.post);
pub const Stands = zombie_gibbet_places.Stands;

/// a px down the view is so much less of the ground
const slant = 0.6;

/// px: the post, its arm, where along the arm the dead one hangs; degrees it stands at rest
pub const Build = struct { post: f64, arm: f64, hangs_at: f64, rests: f64 };
pub const builds = [levels]Build{
    .{ .post = 48, .arm = 18, .hangs_at = 16, .rests = 66 },
    .{ .post = 56, .arm = 22, .hangs_at = 19, .rests = 68 },
    .{ .post = 62, .arm = 32, .hangs_at = 19, .rests = 70 },
};
/// px under the top of the post its arm is
const arm_under = 3;

/// px round his feet: x, y on the ground as it is, up
pub fn foot(own: Stands) @Vector(3, f64) {
    const out = trig.cos(own.upright * deg) * own.hold;
    return .{
        own.at[0] - trig.cos(own.points * deg) * out,
        own.at[1] - trig.sin(own.points * deg) * out,
        own.at[2] - trig.sin(own.upright * deg) * own.hold,
    };
}

/// `up` px up the post and `along` px out from it, the way its arm points
pub fn place(own: Stands, up: f64, along: f64) @Vector(3, f64) {
    const cosine = trig.cos(own.upright * deg);
    const sine = trig.sin(own.upright * deg);
    const out = up * cosine + along * sine;
    return foot(own) + @Vector(3, f64){
        trig.cos(own.points * deg) * out,
        trig.sin(own.points * deg) * out,
        up * sine - along * cosine,
    };
}

/// where a rope is tied `along` px out on its arm
pub fn hook(level: u2, own: Stands, along: f64) @Vector(3, f64) {
    return place(own, builds[level - 1].post - arm_under, along);
}

pub const Picture = struct {
    /// a frame of the post's sheet
    strip: form_pack.Strip,
    nth: u8,
    /// px round his feet as seen, where its foot is laid
    at: [2]f64,
};

pub fn picture(level: u2, own: Stands) Picture {
    const way: usize = @intFromFloat(number.past(
        number.half_even(own.points / degrees_a_way),
        zombie_gibbet_places.ways,
    ));
    const strip = Pictures.strip(moves[way], level, .right);
    const rests = builds[level - 1].rests;
    const first: f64 = @floatFromInt(zombie_gibbet_places.first_step(level, way));
    const last = first + @as(f64, @floatFromInt(@max(1, strip.count) - 1));
    const step = number.half_even((own.upright - rests) / degrees_a_step);
    const kept = std.math.clamp(step, first, last);
    // laid by its hold, so that it stays in his hands whatever the picture is off
    var shown = own;
    shown.upright = rests + kept * degrees_a_step;
    shown.points = @floatFromInt(way * degrees_a_way);
    const stands_at = foot(shown);
    return .{
        .strip = strip,
        .nth = @intFromFloat(kept - first),
        .at = .{
            number.half_even(stands_at[0]),
            number.half_even(stands_at[1] * slant - stands_at[2]),
        },
    };
}

const degrees_a_way = 360 / zombie_gibbet_places.ways;
/// from one picture of a way to the next
const degrees_a_step = 4;

const moves = blk: {
    @setEvalBranchQuota(100_000);
    var out: [zombie_gibbet_places.ways]Pictures.Move = undefined;
    for (&out, 0..) |*move, way| {
        move.* = @field(Pictures.Move, std.fmt.comptimePrint("p{d}", .{way}));
    }
    break :blk out;
};

test {
    _ = @import("test_gibbet.zig");
}
