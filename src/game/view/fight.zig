//! the weapon classes drawn: each roster file adds its world sprites, may claim the player's hand

const std = @import("std");
const Game = @import("../Game.zig");
const EngineSorted = @import("engine:Sorted.zig");
const FightSeen = @import("fight/Seen.zig");
const fight_plain = @import("fight/plain.zig");
const fight_combat = @import("../fight/combat.zig");
const engine_shader_layout = @import("engine:shader/layout.zig");

// the drawing file of each class: add (its world sprites, every class each frame) and hand (asked
// of the held class only: true when it drew the hand itself or left it bare)
const files = std.EnumArray(fight_combat.Weapon, type).init(.{
    .hedgecutter = @import("fight/hedgecutter.zig"),
    .bridgebreaker = fight_plain,
    .glowy = @import("fight/glowy.zig"),
    .moon = fight_plain,
    .fallow = fight_plain,
    .dreck = fight_plain,
    .reach = fight_plain,
    .shears = fight_plain,
    .boulderhead = @import("fight/boulderhead.zig"),
    .wellchain = @import("fight/wellchain.zig"),
    .kittygun = @import("fight/kittygun.zig"),
    .ebur = fight_plain,
    .thunder = @import("fight/thunder.zig"),
    .fire = @import("fight/fire.zig"),
    .glove = @import("fight/glove.zig"),
    .claws = fight_plain,
    .strikes = fight_plain,
    .beam_blue = fight_plain,
    .beam_red = fight_plain,
    .beam_green = fight_plain,
    .cannon = fight_plain,
    .punch = fight_plain,
});

/// what the class files read this frame
pub fn seen(game: *const Game, cam: [2]f32, view: [2]f32) FightSeen {
    return .{
        .runs = &game.runs,
        .player = &game.player,
        .shots = &game.shots,
        .mobs = &game.mobs,
        .statuses = &game.statuses,
        .skilltree = &game.skilltree,
        .carry = &game.carry,
        .blade_look = game.blade_look(),
        // FIXME perf: Game.weather (171 instructions) also runs 3 times a frame (here,
        //   view/scene.zig twice) besides the tick's 8 (the Game.zig make_scene FIXME): read the
        //   value stored once a tick
        .weather = game.weather(),
        .tick = game.tick,
        .cam = cam,
        .view = view,
    };
}

/// every class's world sprites, in roster order
pub fn add(sorted: *EngineSorted, fight_seen: FightSeen) void {
    inline for (comptime std.enums.values(fight_combat.Weapon)) |weapon| {
        files.get(weapon).add(sorted, fight_seen);
    }
}

/// the held class draws the hand at `key` or leaves it bare (true), or leaves the blade (false)
pub fn hand(
    sorted: *EngineSorted,
    fight_seen: FightSeen,
    figure: engine_shader_layout.Sprite,
    key: f32,
) bool {
    return switch (fight_seen.player.fighter()) {
        inline else => |held| files.get(held).hand(sorted, fight_seen, figure, key),
    };
}

test {
    inline for (comptime std.enums.values(fight_combat.Weapon)) |weapon| _ = files.get(weapon);
}
