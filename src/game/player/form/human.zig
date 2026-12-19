//! the human: the body the player starts in, its speeds and gauge, its footfalls

const std = @import("std");
const recipe = @import("recipe");
const Form = @import("../Form.zig");
const health = @import("../health.zig");
const player_pace = @import("../pace.zig");
const Kit = @import("../../audio/Kit.zig");
const art_player = @import("../../art/player.zig");

pub const row: Form = .{
    .weapon = null,
    .look = art_player.look,
    .levels = &levels,
    .tiles_wide = 1,
    .walk = player_pace.walk_speed,
    .run = player_pace.run_speed,
    .dash = player_pace.roll_speed,
    .dash_cost = 5,
    .idle_ticks = player_pace.idle_frame_ticks,
    .drain = health.parts(-1.0 / 3.0),
    .can_parry = true,
    .lantern = true,
    .digs = false,
    .kit = &kit,
};

const levels = [1]Form.Cells{.{ .look = art_player.look }};

// the human changes nothing: every sound plays as recorded
pub const kit: Kit = .{};

// by ground, the two feet
pub const steps = std.enums.EnumArray(Kit.Ground, [2]recipe.Id).init(.{
    .grass = .{ .step, .step_b },
    .path = .{ .step_path, .step_path_b },
    .sand = .{ .step_sand, .step_sand_b },
    .wood = .{ .step_wood, .step_wood_b },
    .wet = .{ .step_wet, .step_wet_b },
    .shallow = .{ .splash, .splash },
});

test "the human's kit changes nothing" {
    for (kit.step.values) |cue| try std.testing.expectEqual(Kit.Cue{}, cue);
    for (kit.strike.values) |cue| try std.testing.expectEqual(Kit.Cue{}, cue);
    for (kit.hit.values) |cue| try std.testing.expectEqual(Kit.Cue{}, cue);
    try std.testing.expect(!kit.step_on_land);
    try std.testing.expect(!kit.pants_after_run);
    try std.testing.expect(kit.growl == null);
    try std.testing.expect(kit.torn == null);
}
