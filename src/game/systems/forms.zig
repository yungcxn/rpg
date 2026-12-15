//! the form systems: each form's file (the roster) holds its hooks, run in roster order

const std = @import("std");
const Scene = @import("Scene.zig");
const Player = @import("../Player.zig");
const fight_combat = @import("../fight/combat.zig");
const fight_forms = @import("../fight/forms.zig");
const recipes = @import("recipes");

// the system file of each form: its hooks step, hold, release_sound and own_change
// (forms/plain.zig: the forms with none)
pub const files = std.EnumArray(fight_forms.Id, type).init(.{
    .human = @import("forms/plain.zig"),
    .wolf = @import("forms/wolf.zig"),
    .cyborg = @import("forms/cyborg.zig"),
    .vampire = @import("forms/vampire.zig"),
    .leopard = @import("forms/leopard.zig"),
});

const forms = std.enums.values(fight_forms.Id);

/// after the player's update (`was_rolling` the mode before it)
pub fn step(scene: Scene, was_rolling: bool) void {
    inline for (forms) |form| files.get(form).step(scene, was_rolling);
}

/// each tick of the weapons, after the charge's own sounds
pub fn hold(scene: Scene) void {
    inline for (forms) |form| files.get(form).hold(scene);
}

/// the sound a move plays as it starts in place of its class's swing (null: the swing)
pub fn release_sound(weapon: fight_combat.Weapon, move: fight_combat.Move) ?recipes.Id {
    inline for (forms) |form| if (files.get(form).release_sound(weapon, move)) |sound| return sound;
    return null;
}

/// true while a form plays its change itself: the game's change sound and tufts stay out
pub fn own_change(player: *const Player) bool {
    inline for (forms) |form| if (files.get(form).own_change(player)) return true;
    return false;
}
