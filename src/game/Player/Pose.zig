//! one body pose per combat motion: strips, frames and the blade's arc

const std = @import("std");
const art = @import("../art.zig");
const combat = @import("../combat.zig");

const Pose = @This();

body: art.Strips,
frames: [combat.phases]u8 = lunge,
arc: art.Arc = .swing,
held: bool = false,

pub const lunge = [combat.phases]u8{ 0, 1, 1, 2, 3 };
pub const still: [combat.phases]u8 = @splat(0);

const arcs = art.player.arcs;
pub const poses = std.enums.EnumArray(combat.Motion, Pose).init(.{
    .swing = .{ .body = arcs.get(.swing) },
    .back = .{ .body = arcs.get(.back), .arc = .back },
    .chop = .{ .body = arcs.get(.chop), .arc = .chop },
    .thrust = .{ .body = arcs.get(.thrust), .arc = .thrust },
    .sweep = .{ .body = arcs.get(.sweep), .arc = .sweep },
    .stab = .{ .body = arcs.get(.stab), .arc = .stab },
    .guard = .{ .body = arcs.get(.swing), .frames = still, .held = true },
    .cast = .{ .body = arcs.get(.thrust), .frames = still, .arc = .thrust, .held = true },
    .claw = .{ .body = art.wolf.level_1.look.swing },
    .pounce = .{ .body = art.wolf.level_1.pounce, .frames = .{ 0, 1, 1, 2, 2 } },
    .howl = .{ .body = art.wolf.level_1.howl, .frames = .{ 0, 1, 1, 1, 1 }, .held = true },
});
