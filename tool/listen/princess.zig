//! the princess's startle and step back as clips for zig build listen (the review page's panes)

const std = @import("std");
const sim = @import("sim");
const Clip = @import("Clip.zig");

const visit = "hold left\nstep 24\nrelease\nstep 60\nhold right\nstep 30\nrelease\nstep 50";
const hers: std.EnumSet(sim.recipe.Id) = .initMany(&.{
    .princess_gasp, .princess_swish, .princess_step,
});
pub const clips = [_]Clip{
    .{ .name = "leopard", .form = .leopard, .at = .princess, .script = visit },
    .{ .name = "wolf_silent", .at = .princess, .script = visit, .mute = hers },
    .{ .name = "wolf", .at = .princess, .script = visit },
};

pub const prefix = "princess";
