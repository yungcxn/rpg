//! the jaw or the bone he let go: it falls where he stood, tears, and the grass takes it

strip: Strip = .left_jaw,
level: u2 = 1,
facing: wolf_pack.Facing = .right,
flip: bool = false,
/// where he stood, px
at: [2]f32 = .{ 0, 0 },
age: u16 = std.math.maxInt(u16),

const std = @import("std");
const fixed = @import("engine:fixed.zig");
const wolf_pack = @import("../../../art/form/wolf/pack.zig");
const player_form_wolf = @import("../../../player/form/wolf.zig");
const Player = @import("../../../Player.zig");

const Left = @This();
const Strips = wolf_pack.Of(.swap);
pub const Strip = Strips.Move;
/// it is down and whole: so it lies open before he puts his snout in
pub const opened_at = 6;

pub fn of(player: *const Player, strip: Strip, age: u16) Left {
    return .{
        .strip = strip,
        .level = player_form_wolf.level(player),
        .facing = switch (player.dir) {
            .down => .down,
            .up => .up,
            .left, .right => .right,
        },
        .flip = player.dir == .left,
        .at = fixed.px_float(player.feet_middle()),
        .age = age,
    };
}

/// null: the grass has it
pub fn frame(self: *const Left) ?*const wolf_pack.Frame {
    if (self.age >= Strips.ticks(self.strip, self.level, self.facing)) return null;
    const strip = Strips.strip(self.strip, self.level, self.facing);
    return &wolf_pack.frames[strip.first + wolf_pack.frame_at(strip, self.age)];
}

/// px his feet are drawn before it: from the front it lies before him
pub fn behind(self: *const Left) f32 {
    return if (self.facing == .down) -1 else 3;
}
