//! the form systems: each form's file (the roster) holds its hooks, run in roster order

const std = @import("std");
const Scene = @import("Scene.zig");
const Player = @import("../Player.zig");
const fight_form = @import("../fight/form.zig");

// the system file of each form: its hooks step, hold and own_change, each one
// optional (q and a 2026-12-15: a misspelled hook is a pub fn nothing names, the dead gate
// fails it)
pub const files = std.EnumArray(fight_form.Id, type).init(.{
    .human = struct {},
    .wolf = @import("form/wolf.zig"),
    .cyborg = @import("form/cyborg.zig"),
    .vampire = @import("form/vampire.zig"),
    .pirate = @import("form/pirate.zig"),
    .alien = @import("form/alien.zig"),
    .zombie = @import("form/zombie.zig"),
    .dragon = @import("form/dragon.zig"),
});

const forms = std.enums.values(fight_form.Id);

fn has(comptime form: fight_form.Id, comptime hook: []const u8) bool {
    return @hasDecl(files.get(form), hook);
}

/// after the player's update (`was_rolling` the mode before it)
pub fn step(scene: Scene, was_rolling: bool) void {
    inline for (forms) |form| {
        if (comptime has(form, "step")) files.get(form).step(scene, was_rolling);
    }
}

/// each tick of the weapons, after the charge's own sounds
pub fn hold(scene: Scene) void {
    inline for (forms) |form| if (comptime has(form, "hold")) files.get(form).hold(scene);
}

/// true while a form plays its change itself: the game's change sound and tufts stay out
pub fn own_change(player: *const Player) bool {
    inline for (forms) |form| {
        if (comptime !has(form, "own_change")) continue;
        if (files.get(form).own_change(player)) return true;
    }
    return false;
}
