//! the form systems: each form's file (the roster) holds its hooks, run in roster order

const std = @import("std");
const Scene = @import("Scene.zig");
const Player = @import("../Player.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_form = @import("../fight/form.zig");
const recipe = @import("recipe");

// the system file of each form: its hooks step, hold, release_sound and own_change
// (form/plain.zig: the forms with none)
pub const files = std.EnumArray(fight_form.Id, type).init(.{
    .human = @import("form/plain.zig"),
    .wolf = @import("form/wolf.zig"),
    .cyborg = @import("form/cyborg.zig"),
    .vampire = @import("form/vampire.zig"),
    .leopard = @import("form/leopard.zig"),
});

const forms = std.enums.values(fight_form.Id);

/// after the player's update (`was_rolling` the mode before it)
pub fn step(scene: Scene, was_rolling: bool) void {
    inline for (forms) |form| files.get(form).step(scene, was_rolling);
}

/// each tick of the weapons, after the charge's own sounds
pub fn hold(scene: Scene) void {
    inline for (forms) |form| files.get(form).hold(scene);
}

/// the sound a move plays as it starts in place of its class's swing (null: the swing)
pub fn release_sound(weapon: fight_combat.Weapon, move: fight_combat.Move) ?recipe.Id {
    inline for (forms) |form| if (files.get(form).release_sound(weapon, move)) |sound| return sound;
    return null;
}

/// true while a form plays its change itself: the game's change sound and tufts stay out
pub fn own_change(player: *const Player) bool {
    inline for (forms) |form| if (files.get(form).own_change(player)) return true;
    return false;
}
