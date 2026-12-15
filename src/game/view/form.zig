//! the forms as drawn: each form's file (the roster) adds its sprites beside the body and a light

const std = @import("std");
const Game = @import("../Game.zig");
const Player = @import("../Player.zig");
const EngineSorted = @import("engine:Sorted.zig");
const fight_form = @import("../fight/form.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");

// the drawing file of each form: add (its sprites beside the drawn body, every form each frame)
// and light (its light on the world, every form each frame; null: none)
const files = std.EnumArray(fight_form.Id, type).init(.{
    .human = @import("forms/plain.zig"),
    .wolf = @import("forms/plain.zig"),
    .cyborg = @import("forms/cyborg.zig"),
    .vampire = @import("forms/vampire.zig"),
    .leopard = @import("forms/leopard.zig"),
});

/// every form's sprites beside the drawn `body` whose feet sort at `feet_key`, in roster order
pub fn add(
    sorted: *EngineSorted,
    game: *const Game,
    draw_t: f32,
    body: engine_shader_layout.Sprite,
    feet_key: f32,
) void {
    inline for (comptime std.enums.values(fight_form.Id)) |form| {
        files.get(form).add(sorted, game, draw_t, body, feet_key);
    }
}

/// the light `form`'s file casts around the player's `figure` (null: none)
pub fn light(
    form: fight_form.Id,
    player: *const Player,
    hour: f32,
    figure: engine_shader_layout.Sprite,
) ?engine_shader_layout.Light {
    return switch (form) {
        inline else => |each| files.get(each).light(player, hour, figure),
    };
}

test {
    inline for (comptime std.enums.values(fight_form.Id)) |form| _ = files.get(form);
}
