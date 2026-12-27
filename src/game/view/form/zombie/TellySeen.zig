//! the old screen in one frame: who has it, where he is drawn, the view

player: *const Player,
run: *const Telly,
mobs: *const Mobs,
feet: [2]f32,
key: f32,
cam: [2]f32,
tick: u64,

const TellySeen = @This();

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const Player = @import("../../../Player.zig");
const Mobs = @import("../../../entity/Mobs.zig");
const Telly = @import("../../../system/weapon/Telly.zig");

/// what lies on the ground as the pen draws it: before all that stands
pub const on_ground = -1e5;

pub fn frame(self: *const TellySeen) u32 {
    return @truncate(self.tick / 2);
}

/// from the run's place to the drawn one
pub fn shift(self: *const TellySeen) [2]f32 {
    const own = fixed.to_float(self.player.feet_middle());
    return .{ self.feet[0] - own[0], self.feet[1] - own[1] };
}

/// tests: how many sprites a part comes to, and that it is near what it has room for
pub fn runs_of(comptime part: anytype, args: anytype, room: anytype) usize {
    var sorted = room.sorted();
    @call(.auto, part, .{&sorted} ++ args);
    return sorted.n;
}

pub fn expect_most(what: []const u8, count: usize, most: usize) !void {
    if (count <= most and count * 5 >= most * 3) return;
    std.debug.print("{s}: {d} runs, room for {d}\n", .{ what, count, most });
    return error.RunsMeasured;
}
